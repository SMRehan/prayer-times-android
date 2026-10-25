package app.prayertimes

import android.content.BroadcastReceiver
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.view.FlutterCallbackInformation

/**
 * Runs Dart without the app on screen (lib/platform/background.dart): applies
 * queued marks and rebuilds the alert plan. If the app is open, its own
 * engine does the work instead, so its screens update at once.
 */
object BackgroundRunner {
    private const val TAG = "PrayerBackground"
    private const val TIMEOUT_MS = 25_000L

    private val handler = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var bridge: NativeBridge? = null
    private var again = false

    /** When this version of the app was installed: a stored callback handle is only good for the build that made it. */
    fun installTime(c: Context): Long = runCatching { c.packageManager.getPackageInfo(c.packageName, 0).lastUpdateTime }.getOrDefault(0L)

    /** Why the engine now running was started; Dart asks for it (a callback has no arguments). */
    @Volatile var reason: String = ""
        private set
    private val waiting = mutableListOf<BroadcastReceiver.PendingResult>()

    fun run(context: Context, pending: BroadcastReceiver.PendingResult?, reason: String) {
        val c = context.applicationContext
        val live = NativeBridge.main
        if (live != null) {
            handler.post { live.invokeMethod("background", reason) }
            pending?.finish()
            return
        }
        handler.post {
            pending?.let { waiting.add(it) }
            if (engine != null) {
                again = true
                return@post
            }
            start(c, reason)
        }
    }

    private fun start(c: Context, reason: String) {
        Log.i(TAG, "start: $reason")
        this.reason = reason
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(c)
        loader.ensureInitializationComplete(c, null)
        val e = FlutterEngine(c)
        engine = e
        bridge = NativeBridge(c, e, background = true) { handler.post { finish(c) } }
        // From the callback handle the app stored when it last ran (a release build has no library to look
        // up by name); before the app has ever run, by name (debug builds).
        val prefs = AlertStore.prefs(c)
        val handle = if (prefs.getLong("bgHandleBuild", 0L) == installTime(c)) prefs.getLong("bgHandle", 0L) else 0L
        val info = if (handle != 0L) FlutterCallbackInformation.lookupCallbackInformation(handle) else null
        Log.i(TAG, if (info != null) "from the stored handle" else "by name (no handle for this build yet)")
        if (info != null) {
            e.dartExecutor.executeDartCallback(DartExecutor.DartCallback(c.assets, loader.findAppBundlePath(), info))
        } else {
            e.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "package:prayertimes/platform/background.dart", "backgroundMain"),
                listOf(reason),
            )
        }
        handler.postDelayed({ if (engine === e) finish(c) }, TIMEOUT_MS)
    }

    private fun finish(c: Context) {
        handler.removeCallbacksAndMessages(null)
        bridge?.detach()
        bridge = null
        engine?.destroy()
        engine = null
        Log.i(TAG, "done")
        if (again) {
            again = false
            start(c, "again")
            return
        }
        waiting.forEach { runCatching { it.finish() } }
        waiting.clear()
    }
}
