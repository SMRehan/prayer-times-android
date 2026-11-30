package app.prayertimes

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.util.Log
import java.io.File

/**
 * Updates the phone app from inside the app (More › Update now): downloads the release's phone APK, checks
 * it is this app at the expected version, and hands it to Android's package installer. Android asks to
 * confirm the first time (and after an install from elsewhere); once this app installed itself, later
 * updates can go through without asking. Needs "Install unknown apps" for Prayer times, which the phone has
 * a settings screen for (`openSettings("unknownSources")`).
 */
object PhoneUpdater {
    private const val TAG = "PrayerPhoneUpdate"

    /** `started`, `needsPermission`, `downloadFailed`, `wrongFile`, `wrongSigner` or `failed`. Blocks: call off the main thread. */
    fun install(c: Context, url: String, code: Long): String {
        if (!c.packageManager.canRequestPackageInstalls()) return "needsPermission"
        val apk = File(c.cacheDir, "phone-update.apk")
        try {
            if (!WatchUpdateSender.download(url, apk, WatchUpdateSender.toApp(c, "phone"))) return "downloadFailed"
            @Suppress("DEPRECATION")
            val info = c.packageManager.getPackageArchiveInfo(apk.path, 0)
            if (info?.packageName != c.packageName || info.longVersionCode != code) return "wrongFile"
            if (!WatchUpdateSender.sameSigner(c, apk.path)) return "wrongSigner"
            val installer = c.packageManager.packageInstaller
            val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
                setAppPackageName(c.packageName)
                setSize(apk.length())
                if (Build.VERSION.SDK_INT >= 31) setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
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
                    c, id, Intent(c, PhoneInstallResultReceiver::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
                )
                session.commit(done.intentSender)
            }
            Log.i(TAG, "session $id committed ($code, ${apk.length()} bytes)")
            return "started"
        } catch (e: Exception) {
            Log.i(TAG, "install failed: ${e.message}")
            return "failed"
        } finally {
            apk.delete()
        }
    }
}

/**
 * Android's answer to the phone's own update. When it wants a confirmation: shown at once while the app is in
 * front (the user just tapped Update), otherwise an "Update ready · Tap to install" notification, since an app
 * in the background may not open screens.
 */
class PhoneInstallResultReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        Log.i("PrayerPhoneUpdate", "status $status: ${intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)}")
        if (status != PackageInstaller.STATUS_PENDING_USER_ACTION) return
        @Suppress("DEPRECATION")
        val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) ?: return
        val state = android.app.ActivityManager.RunningAppProcessInfo().also { android.app.ActivityManager.getMyMemoryState(it) }
        val inFront = state.importance <= android.app.ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND
        if (inFront && runCatching { c.startActivity(confirm) }.isSuccess) return
        val nm = c.getSystemService(android.app.NotificationManager::class.java)
        // High importance so it pops up; a channel's importance can't be raised later, hence a new id.
        nm.deleteNotificationChannel("updates")
        nm.createNotificationChannel(android.app.NotificationChannel("updates_high", "App updates", android.app.NotificationManager.IMPORTANCE_HIGH))
        val tap = PendingIntent.getActivity(c, 4801, confirm, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val n = android.app.Notification.Builder(c, "updates_high")
            .setSmallIcon(R.drawable.ic_stat_prayer)
            .setContentTitle("Prayer times update ready")
            .setContentText("Tap to install")
            .setContentIntent(tap)
            .setAutoCancel(true)
            .build()
        runCatching { nm.notify(4801, n) }.onFailure { Log.i("PrayerPhoneUpdate", "notice not posted: ${it.message}") }
    }
}
