package app.prayertimes

import android.content.Context
import android.util.Log
import android.net.Uri
import com.google.android.gms.tasks.Tasks
import com.google.android.gms.wearable.ChannelClient
import com.google.android.gms.wearable.Wearable
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Sends a newer watch app to the watch (More › Version … is out › Send to watch): downloads the release's
 * watch APK, checks it is this app at the expected version, and writes it to each connected watch over a
 * Data Layer channel named `/update-apk/<version code>/<version name>`, reporting progress, then waits for the
 * watch to say it has staged it. The watch installs it, or offers
 * "Tap to install", which goes through Android's own installer; Android only accepts an update signed with
 * this app's key, so a wrong file can never replace the app.
 */
object WatchUpdateSender {
    private const val TAG = "PrayerWatchUpdate"
    // The phone APK is about 77 MB and the watch's about 3.5 MB; room to grow, but not unbounded.
    private const val MAX_BYTES = 150L * 1024 * 1024

    /** How far an update has got, for the progress bar: phase `download`, `send` or `wait`, bytes done and total. */
    fun interface Progress {
        fun report(phase: String, done: Long, total: Long)
    }

    /**
     * Reports progress to the app's update row and to [UpdateWorkService]'s notification; at most every
     * 200 ms, plus the end of each phase. [what] names the app being downloaded ("watch" or "phone").
     */
    fun toApp(c: Context, what: String): Progress {
        var last = 0L
        return Progress { phase, done, total ->
            val now = System.currentTimeMillis()
            if ((total <= 0 || done < total) && now - last < 200) return@Progress
            last = now
            android.os.Handler(android.os.Looper.getMainLooper()).post {
                NativeBridge.main?.invokeMethod("updateProgress", mapOf("phase" to phase, "done" to done, "total" to total))
            }
            val pct = if (total > 0) (done * 100 / total).toInt() else -1
            val text = when (phase) {
                "download" -> "Downloading the $what app" + if (pct >= 0) " $pct%" else ""
                "send" -> "Sending to the watch" + if (pct >= 0) " $pct%" else ""
                else -> "Waiting for the watch to check it"
            }
            UpdateWorkService.progress(c, text, if (phase == "wait") -1 else pct)
        }
    }

    /**
     * `ready` (the watch checked and staged it), `sent` (delivered, but the watch didn't confirm: builds before
     * 1.1.5 don't), `current` (the watch already has it), `noWatch`, `downloadFailed`, `wrongFile` or
     * `sendFailed`. Blocks: call off the main thread.
     */
    fun send(c: Context, url: String, name: String, code: Long, progress: Progress = Progress { _, _, _ -> }): String {
        val apk = File(c.cacheDir, "watch-update.apk")
        if (!download(url, apk, progress)) return "downloadFailed"
        try {
            @Suppress("DEPRECATION")
            val info = c.packageManager.getPackageArchiveInfo(apk.path, 0)
            if (info?.packageName != c.packageName || info.longVersionCode != code || !sameSigner(c, apk.path)) return "wrongFile"
            val nodes = Tasks.await(Wearable.getNodeClient(c).connectedNodes, 20, TimeUnit.SECONDS)
            if (nodes.isEmpty()) return "noWatch"
            val channels = Wearable.getChannelClient(c)
            val messages = Wearable.getMessageClient(c)
            val outcomes = mutableListOf<String>()
            for (node in nodes) {
                runCatching {
                    // The watch answers on /update-staged or /update-rejected once it has checked the file.
                    val answer = java.util.concurrent.LinkedBlockingQueue<String>()
                    val listener = com.google.android.gms.wearable.MessageClient.OnMessageReceivedListener { m ->
                        if (m.sourceNodeId == node.id && String(m.data) == code.toString()) {
                            answer.offer(if (m.path == "/update-staged") "ready" else "current")
                        }
                    }
                    messages.addListener(listener, Uri.parse("wear://*/update-"), com.google.android.gms.wearable.MessageClient.FILTER_PREFIX)
                    try {
                        val channel = Tasks.await(channels.openChannel(node.id, "/update-apk/$code/$name"), 20, TimeUnit.SECONDS)
                        val done = CountDownLatch(1)
                        var reason = -1
                        val callback = object : ChannelClient.ChannelCallback() {
                            override fun onOutputClosed(ch: ChannelClient.Channel, closeReason: Int, appSpecificErrorCode: Int) {
                                reason = closeReason
                                done.countDown()
                            }

                            override fun onChannelClosed(ch: ChannelClient.Channel, closeReason: Int, appSpecificErrorCode: Int) {
                                if (reason == -1) reason = closeReason
                                done.countDown()
                            }
                        }
                        Tasks.await(channels.registerChannelCallback(channel, callback), 20, TimeUnit.SECONDS)
                        try {
                            // Written in chunks by the app (it is open while sending), so the bar shows the bytes
                            // the link has taken; the watch still receives with receiveFile, safe when frozen.
                            val total = apk.length()
                            var sent = 0L
                            Tasks.await(channels.getOutputStream(channel), 20, TimeUnit.SECONDS).use { out ->
                                apk.inputStream().use { input ->
                                    val buf = ByteArray(32 * 1024)
                                    while (true) {
                                        val n = input.read(buf)
                                        if (n < 0) break
                                        out.write(buf, 0, n)
                                        sent += n
                                        progress.report("send", sent, total)
                                    }
                                    out.flush()
                                }
                            }
                            if (!done.await(5, TimeUnit.MINUTES)) error("timed out")
                            if (reason != ChannelClient.ChannelCallback.CLOSE_REASON_NORMAL) error("closed, reason $reason")
                            Log.i(TAG, "sent $name ($code) to ${node.displayName}, $total bytes")
                        } finally {
                            channels.unregisterChannelCallback(channel, callback)
                            runCatching { channels.close(channel) }
                        }
                        progress.report("wait", 0, 1)
                        val got = answer.poll(2, TimeUnit.MINUTES) ?: "sent"
                        Log.i(TAG, "watch ${node.displayName} answered: $got")
                        outcomes += got
                    } finally {
                        messages.removeListener(listener)
                    }
                }.onFailure { Log.i(TAG, "send to ${node.displayName} failed: ${it.message}") }
            }
            return when {
                "ready" in outcomes -> "ready"
                "sent" in outcomes -> "sent"
                "current" in outcomes -> "current"
                else -> "sendFailed"
            }
        } catch (e: Exception) {
            Log.i(TAG, "send failed: ${e.message}")
            return "sendFailed"
        } finally {
            apk.delete()
        }
    }

    /**
     * The connected watches and the oldest version among those that reported one (`/watch-version`, sent by
     * watch builds from 1.1.1): `{connected, code, name}`; code and name are absent when no connected watch
     * reported.
     * Blocks: call off the main thread.
     */
    fun watchVersion(c: Context): Map<String, Any?> {
        val nodes = runCatching { Tasks.await(Wearable.getNodeClient(c).connectedNodes, 10, TimeUnit.SECONDS).map { it.id }.toSet() }
            .getOrDefault(emptySet())
        val connected = nodes.isNotEmpty()
        var code: Long? = null
        var name: String? = null
        runCatching {
            val items = Tasks.await(
                Wearable.getDataClient(c).getDataItems(android.net.Uri.parse("wear://*/watch-version")), 10, TimeUnit.SECONDS,
            )
            try {
                for (item in items) {
                    // Only watches in reach: an item from a watch that was unpaired stays in the Data Layer.
                    if (item.uri.host !in nodes) continue
                    val map = com.google.android.gms.wearable.DataMapItem.fromDataItem(item).dataMap
                    val k = map.getLong("code")
                    if (k > 0 && (code == null || k < code!!)) {
                        code = k
                        name = map.getString("name")
                    }
                }
            } finally {
                items.release()
            }
        }
        return mapOf("connected" to connected, "code" to code, "name" to name)
    }

    /**
     * True when the APK at [path] is signed by the same key as this installed app. Phone and watch share one
     * release key, so this guards both before anything is installed or sent; Android would refuse a
     * different signer anyway, this just fails early with a clear reason.
     */
    fun sameSigner(c: Context, path: String): Boolean = runCatching {
        val flags = android.content.pm.PackageManager.GET_SIGNING_CERTIFICATES
        fun digests(info: android.content.pm.PackageInfo?): Set<String> =
            info?.signingInfo?.apkContentsSigners.orEmpty().map { sig ->
                java.security.MessageDigest.getInstance("SHA-256").digest(sig.toByteArray()).joinToString("") { "%02x".format(it) }
            }.toSet()
        val mine = digests(c.packageManager.getPackageInfo(c.packageName, flags))
        val theirs = digests(c.packageManager.getPackageArchiveInfo(path, flags))
        mine.isNotEmpty() && mine == theirs
    }.getOrDefault(false)

    /** GitHub's release downloads redirect to its file hosts; only these are ever fetched. */
    fun allowedHost(url: String): Boolean =
        url.startsWith("https://github.com/") ||
            url.startsWith("https://objects.githubusercontent.com/") ||
            url.startsWith("https://release-assets.githubusercontent.com/")

    /**
     * Downloads a release asset from GitHub to [to] (at most 150 MB); false on any failure, with nothing left
     * behind. Redirects are followed by hand so every hop is checked with [allowedHost]. A dropped connection
     * (a network switch, "Software caused connection abort") is retried up to 3 times, resuming where it
     * stopped with an HTTP Range request. Shared with [PhoneUpdater]. Blocks.
     */
    fun download(url: String, to: File, progress: Progress = Progress { _, _, _ -> }): Boolean {
        to.delete()
        var attempt = 0
        while (true) {
            try {
                fetch(url, to, progress)
                return true
            } catch (e: java.io.IOException) {
                attempt++
                Log.i(TAG, "download interrupted at ${to.length()} bytes (attempt $attempt): ${e.message}")
                if (attempt > 3) break
                Thread.sleep(2_000L * attempt)
            } catch (e: Exception) {
                Log.i(TAG, "download failed: ${e.message}")
                break
            }
        }
        to.delete()
        return false
    }

    /** One pass: resumes from what [to] already holds when the server allows it, otherwise starts over. */
    private fun fetch(url: String, to: File, progress: Progress) {
        var next = url
        repeat(5) {
            check(allowedHost(next)) { "download host not allowed: ${next.substringBefore('?').take(80)}" }
            val have = to.length()
            val conn = URL(next).openConnection() as HttpURLConnection
            conn.connectTimeout = 20_000
            conn.readTimeout = 60_000
            conn.instanceFollowRedirects = false
            conn.setRequestProperty("User-Agent", "PrayerTimes")
            if (have > 0) conn.setRequestProperty("Range", "bytes=$have-")
            try {
                val code = conn.responseCode
                if (code in 301..308 && code != 304) {
                    next = conn.getHeaderField("Location") ?: error("redirect without a location")
                    return@repeat
                }
                // 206: the rest from where we stopped; 200: the whole file (start over); anything else fails.
                val resume = code == 206 && conn.getHeaderField("Content-Range")?.startsWith("bytes $have-") == true
                if (!resume && code != 200) error("HTTP $code")
                val total = if (resume) {
                    conn.getHeaderField("Content-Range")?.substringAfterLast('/')?.toLongOrNull() ?: -1L
                } else {
                    conn.contentLengthLong
                }
                if (total > MAX_BYTES) error("too large")
                var done = if (resume) have else 0L
                conn.inputStream.use { input ->
                    java.io.FileOutputStream(to, resume).use { out ->
                        val buf = ByteArray(64 * 1024)
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            done += n
                            if (done > MAX_BYTES) error("too large")
                            out.write(buf, 0, n)
                            progress.report("download", done, total)
                        }
                    }
                }
                check(done > 0) { "empty download" }
                if (total > 0 && done != total) throw java.io.IOException("ended at $done of $total bytes")
                return
            } finally {
                conn.disconnect()
            }
        }
        error("too many redirects")
    }
}
