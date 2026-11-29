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
 * watch APK, checks it is this app at the expected version, and sends it to each connected watch with
 * ChannelClient.sendFile over a Data Layer channel named `/update-apk/<version code>/<version name>`. The watch keeps the file and offers
 * "Tap to install", which goes through Android's own installer; Android only accepts an update signed with
 * this app's key, so a wrong file can never replace the app.
 */
object WatchUpdateSender {
    private const val TAG = "PrayerWatchUpdate"
    // The phone APK is about 77 MB and the watch's about 3.5 MB; room to grow, but not unbounded.
    private const val MAX_BYTES = 150L * 1024 * 1024

    /** `sent`, `noWatch`, `downloadFailed`, `wrongFile` or `sendFailed`. Blocks: call off the main thread. */
    fun send(c: Context, url: String, name: String, code: Long): String {
        val apk = File(c.cacheDir, "watch-update.apk")
        if (!download(url, apk)) return "downloadFailed"
        try {
            @Suppress("DEPRECATION")
            val info = c.packageManager.getPackageArchiveInfo(apk.path, 0)
            if (info?.packageName != c.packageName || info.longVersionCode != code || !sameSigner(c, apk.path)) return "wrongFile"
            val nodes = Tasks.await(Wearable.getNodeClient(c).connectedNodes, 20, TimeUnit.SECONDS)
            if (nodes.isEmpty()) return "noWatch"
            val channels = Wearable.getChannelClient(c)
            var sent = 0
            for (node in nodes) {
                runCatching {
                    val channel = Tasks.await(channels.openChannel(node.id, "/update-apk/$code/$name"), 20, TimeUnit.SECONDS)
                    // Play services streams the file and reports when our side is done: sent once the output
                    // closes normally (the watch has it all), failed on any other close or after 5 minutes.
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
                        Tasks.await(channels.sendFile(channel, Uri.fromFile(apk)), 60, TimeUnit.SECONDS)
                        if (!done.await(5, TimeUnit.MINUTES)) error("timed out")
                        if (reason != ChannelClient.ChannelCallback.CLOSE_REASON_NORMAL) error("closed, reason $reason")
                        Log.i(TAG, "sent $name ($code) to ${node.displayName}, ${apk.length()} bytes")
                        sent++
                    } finally {
                        channels.unregisterChannelCallback(channel, callback)
                        channels.close(channel)
                    }
                }.onFailure { Log.i(TAG, "send to ${node.displayName} failed: ${it.message}") }
            }
            return if (sent > 0) "sent" else "sendFailed"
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
     * behind. Redirects are followed by hand so every hop is checked with [allowedHost]. Shared with
     * [PhoneUpdater]. Blocks.
     */
    fun download(url: String, to: File): Boolean = try {
        fetch(url, to)
        true
    } catch (e: Exception) {
        Log.i(TAG, "download failed: ${e.message}")
        to.delete()
        false
    }

    private fun fetch(url: String, to: File) {
        var next = url
        repeat(5) {
            check(allowedHost(next)) { "download host not allowed: ${next.substringBefore('?').take(80)}" }
            val conn = URL(next).openConnection() as HttpURLConnection
            conn.connectTimeout = 20_000
            conn.readTimeout = 60_000
            conn.instanceFollowRedirects = false
            conn.setRequestProperty("User-Agent", "PrayerTimes")
            try {
                val code = conn.responseCode
                if (code in 301..308 && code != 304) {
                    next = conn.getHeaderField("Location") ?: error("redirect without a location")
                    return@repeat
                }
                if (code != 200) error("HTTP $code")
                if (conn.contentLengthLong > MAX_BYTES) error("too large")
                var total = 0L
                conn.inputStream.use { input ->
                    to.outputStream().use { out ->
                        val buf = ByteArray(64 * 1024)
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            total += n
                            if (total > MAX_BYTES) error("too large")
                            out.write(buf, 0, n)
                        }
                    }
                }
                check(total > 0) { "empty download" }
                return
            } finally {
                conn.disconnect()
            }
        }
        error("too many redirects")
    }
}
