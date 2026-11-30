package app.prayertimes.wear

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.util.Log
import com.google.android.gms.wearable.ChannelClient
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import java.io.File

/**
 * Installs a newer build of this watch app from an APK file on the watch (sent by the phone), through
 * Android's own package installer: Android shows its "Install?" confirmation, and the update keeps the
 * app's data. Needs "Install unknown apps" for this app, which Wear OS has no screen for, so it is granted
 * once with adb: `adb shell appops set app.prayertimes REQUEST_INSTALL_PACKAGES allow`.
 */
object WatchInstaller {
    private const val TAG = "WatchInstaller"
    private const val PREFS = "watch_update"

    /** A newer build the phone sent and that is ready to install: its version code and name. */
    data class Staged(val code: Long, val name: String)

    private val stagedState = MutableStateFlow<Staged?>(null)
    val staged: StateFlow<Staged?> = stagedState

    private fun file(c: Context) = File(c.filesDir, "update.apk")

    /** This app's own version code. */
    fun installedCode(c: Context): Long =
        runCatching { c.packageManager.getPackageInfo(c.packageName, 0).longVersionCode }.getOrDefault(Long.MAX_VALUE)

    /**
     * Tells the phone which version this watch runs, as the `/watch-version` data item, so the phone offers
     * Send to watch only when the watch is behind. The Data Layer keeps the item and skips unchanged puts;
     * called when the app opens, when a feed arrives and after an update installs.
     */
    fun reportVersion(c: Context) {
        runCatching {
            val info = c.packageManager.getPackageInfo(c.packageName, 0)
            val req = PutDataMapRequest.create("/watch-version").apply {
                dataMap.putLong("code", info.longVersionCode)
                dataMap.putString("name", info.versionName ?: "")
            }.asPutDataRequest()
            Wearable.getDataClient(c).putDataItem(req)
        }.onFailure { Log.i(TAG, "version not reported: ${it.message}") }
    }

    /** Reads what is staged; drops it once this build is as new (it was installed, or a newer one came another way). */
    fun load(c: Context) {
        val prefs = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val code = prefs.getLong("code", 0)
        val f = file(c)
        if (code == 0L || !f.exists() || code <= installedCode(c)) {
            f.delete()
            prefs.edit().clear().apply()
            stagedState.value = null
        } else {
            stagedState.value = Staged(code, prefs.getString("name", "").orEmpty())
        }
    }

    /**
     * The phone opened `/update-apk/<code>/<name>`: has Play services write the file into `files/update.part`
     * and returns at once. The app may be frozen or killed while the file arrives (a background listener is
     * frozen within moments, and reading the stream ourselves got it killed mid-transfer); Play services
     * writes to the file either way and wakes the app with [received] when the input is complete.
     */
    fun receiveStart(c: Context, channel: ChannelClient.Channel) {
        val parts = channel.path.removePrefix("/update-apk/").split("/", limit = 2)
        val code = parts.getOrNull(0)?.toLongOrNull()
        val channels = Wearable.getChannelClient(c)
        if (code == null || code <= installedCode(c)) {
            Log.i(TAG, "not newer, ignored: ${channel.path}")
            if (code != null) answer(c, channel, "/update-rejected", code)
            runCatching { channels.close(channel) }
            return
        }
        val part = partFile(c)
        part.delete()
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putLong("pendingCode", code).putString("pendingName", parts.getOrNull(1).orEmpty()).apply()
        channels.receiveFile(channel, Uri.fromFile(part), false)
            .addOnFailureListener { Log.i(TAG, "receiveFile failed: ${it.message}") }
        Log.i(TAG, "receiving ${channel.path}")
    }

    /**
     * The phone's file is complete (or the channel broke): with a normal close, checks it is this app at the
     * announced version and stages it for "Tap to install"; otherwise drops it.
     */
    fun received(c: Context, channel: ChannelClient.Channel, closeReason: Int) {
        val prefs = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val code = prefs.getLong("pendingCode", 0)
        val name = prefs.getString("pendingName", "").orEmpty()
        prefs.edit().remove("pendingCode").remove("pendingName").apply()
        val part = partFile(c)
        try {
            if (closeReason != ChannelClient.ChannelCallback.CLOSE_REASON_NORMAL || code == 0L || !part.exists() || part.length() == 0L) {
                Log.i(TAG, "receive ended without a file: reason $closeReason, ${part.length()} bytes")
                if (code != 0L) answer(c, channel, "/update-rejected", code)
                return
            }
            @Suppress("DEPRECATION")
            val info = c.packageManager.getPackageArchiveInfo(part.path, 0)
            if (info?.packageName != c.packageName || info.longVersionCode != code || code <= installedCode(c)) {
                Log.i(TAG, "wrong or old file: ${info?.packageName} ${info?.longVersionCode}, expected $code")
                answer(c, channel, "/update-rejected", code)
                return
            }
            file(c).delete()
            if (!part.renameTo(file(c))) return
            prefs.edit().putLong("code", code).putString("name", name).apply()
            stagedState.value = Staged(code, name)
            Log.i(TAG, "staged $name ($code), ${file(c).length()} bytes")
            // The phone's progress bar finishes on this: the update is checked and ready here.
            answer(c, channel, "/update-staged", code)
            // Straight on to installing: silent when Android allows it (this app installed itself last time),
            // otherwise Android asks and [InstallResultReceiver] posts "Tap to install".
            if (allowed(c)) runCatching { install(c, file(c), fromUser = false) }.onFailure { Log.i(TAG, "auto-install failed: ${it.message}") }
        } finally {
            part.delete()
            runCatching { Wearable.getChannelClient(c).close(channel) }
        }
    }

    private fun partFile(c: Context) = File(c.filesDir, "update.part")

    /** Tells the phone that sent [channel] how its update went: `/update-staged` or `/update-rejected`, with the code. */
    private fun answer(c: Context, channel: ChannelClient.Channel, path: String, code: Long) {
        runCatching { Wearable.getMessageClient(c).sendMessage(channel.nodeId, path, code.toString().toByteArray()) }
            .onFailure { Log.i(TAG, "answer not sent: ${it.message}") }
    }

    /** Installs what is staged; false when nothing is, or installs aren't allowed yet. Call with the app open. */
    fun installStaged(c: Context): Boolean {
        val f = file(c)
        if (stagedState.value == null || !f.exists() || !allowed(c)) return false
        install(c, f, fromUser = true)
        return true
    }

    /** True when this app may ask Android to install packages. */
    fun allowed(c: Context): Boolean = c.packageManager.canRequestPackageInstalls()

    /** Starts installing [apk]; the result (or the confirmation Android needs) arrives in [InstallResultReceiver]. */
    fun install(c: Context, apk: File, fromUser: Boolean) {
        val installer = c.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
            setAppPackageName(c.packageName)
            setSize(apk.length())
            // An app may update itself without asking once it is its own installer of record (it installed the
            // build that's there). Android still asks the first time, after an adb install, or when it chooses to.
            if (android.os.Build.VERSION.SDK_INT >= 31) setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        val id = installer.createSession(params)
        installer.openSession(id).use { session ->
            apk.inputStream().use { input ->
                session.openWrite("update.apk", 0, apk.length()).use { out ->
                    input.copyTo(out)
                    session.fsync(out)
                }
            }
            val done = PendingIntent.getBroadcast(
                c, id, Intent(c, InstallResultReceiver::class.java).putExtra("fromUser", fromUser),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
            )
            session.commit(done.intentSender)
        }
        Log.i(TAG, "session $id committed (${apk.length()} bytes, allowed=${allowed(c)})")
    }
}

/**
 * Android's answer to an install. When it wants a confirmation: shown at once if the user started the install
 * from the open app, otherwise a "Tap to install" notification (an app in the background may not open screens).
 * On success the notification goes; the new build reports its version on [Intent.ACTION_MY_PACKAGE_REPLACED].
 */
class InstallResultReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
        Log.i("WatchInstaller", "status $status: $message")
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
                if (intent.getBooleanExtra("fromUser", false)) {
                    c.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                } else {
                    UpdateNotice.post(c, confirm)
                }
            }
            PackageInstaller.STATUS_SUCCESS -> UpdateNotice.clear(c)
        }
    }
}

/** The watch's "Prayer times update ready · Tap to install" notification. */
object UpdateNotice {
    // High importance so it buzzes and pops up on the watch; a channel's importance can't be raised later, hence
    // a new id (the old quiet "updates" channel is deleted).
    private const val CHANNEL = "updates_high"
    private const val ID = 4701

    fun post(c: Context, confirm: Intent) {
        val nm = c.getSystemService(android.app.NotificationManager::class.java)
        nm.deleteNotificationChannel("updates")
        nm.createNotificationChannel(
            android.app.NotificationChannel(CHANNEL, "App updates", android.app.NotificationManager.IMPORTANCE_HIGH),
        )
        val name = WatchInstaller.staged.value?.name.orEmpty()
        val tap = PendingIntent.getActivity(
            c, ID, confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val n = android.app.Notification.Builder(c, CHANNEL)
            .setSmallIcon(R.drawable.ic_masjid)
            .setContentTitle(if (name.isNotEmpty()) "Prayer times $name ready" else "Prayer times update ready")
            .setContentText("Tap to install")
            .setContentIntent(tap)
            .setAutoCancel(true)
            .build()
        runCatching { nm.notify(ID, n) }.onFailure { Log.i("WatchInstaller", "notice not posted: ${it.message}") }
    }

    fun clear(c: Context) {
        runCatching { c.getSystemService(android.app.NotificationManager::class.java).cancel(ID) }
    }
}
