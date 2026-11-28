package app.prayertimes.wear

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.util.Log
import com.google.android.gms.tasks.Tasks
import com.google.android.gms.wearable.ChannelClient
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import java.io.File
import java.util.concurrent.TimeUnit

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

    /** Receives an APK from the phone over [channel] (path `/update-apk/<code>/<name>`) and stages it. Blocks. */
    fun receive(c: Context, channel: ChannelClient.Channel) {
        val parts = channel.path.removePrefix("/update-apk/").split("/", limit = 2)
        val code = parts.getOrNull(0)?.toLongOrNull() ?: return
        val name = parts.getOrNull(1).orEmpty()
        val channels = Wearable.getChannelClient(c)
        val part = File(c.filesDir, "update.part")
        try {
            Tasks.await(channels.getInputStream(channel), 30, TimeUnit.SECONDS).use { input -> part.outputStream().use { input.copyTo(it) } }
            if (part.length() == 0L || code <= installedCode(c)) {
                part.delete()
                return
            }
            part.renameTo(file(c))
            c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putLong("code", code).putString("name", name).apply()
            stagedState.value = Staged(code, name)
            Log.i(TAG, "staged $name ($code), ${file(c).length()} bytes")
        } catch (e: Exception) {
            Log.i(TAG, "receive failed: ${e.message}")
            part.delete()
        } finally {
            runCatching { channels.close(channel) }
        }
    }

    /** Installs what is staged; false when nothing is, or installs aren't allowed yet. Call with the app open. */
    fun installStaged(c: Context): Boolean {
        val f = file(c)
        if (stagedState.value == null || !f.exists() || !allowed(c)) return false
        install(c, f)
        return true
    }

    /** True when this app may ask Android to install packages. */
    fun allowed(c: Context): Boolean = c.packageManager.canRequestPackageInstalls()

    /** Starts installing [apk]; the result (or the confirmation Android needs) arrives in [InstallResultReceiver]. */
    fun install(c: Context, apk: File) {
        val installer = c.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
            setAppPackageName(c.packageName)
            setSize(apk.length())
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
                c, id, Intent(c, InstallResultReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
            )
            session.commit(done.intentSender)
        }
        Log.i(TAG, "session $id committed (${apk.length()} bytes, allowed=${allowed(c)})")
    }
}

/** Android's answer to an install: show its confirmation when it asks for one, else log how it ended. */
class InstallResultReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
        Log.i("WatchInstaller", "status $status: $message")
        if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            @Suppress("DEPRECATION")
            val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
            c.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }
}
