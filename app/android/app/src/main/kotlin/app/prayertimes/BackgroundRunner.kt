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

    /** A location check asked for while another run was going: the rerun is a location check. */
    private var againLocation = false

    /** When this version of the app was installed: a stored callback handle is only good for the build that made it. */
    fun installTime(c: Context): Long = runCatching { c.packageManager.getPackageInfo(c.packageName, 0).lastUpdateTime }.getOrDefault(0L)

    /** Why the engine now running was started; Dart asks for it (a callback has no arguments). */
    @Volatile var reason: String = ""
        private set
    private val waiting = mutableListOf<BroadcastReceiver.PendingResult>()

    /** Called once the run is done (a job keeping the process alive finishes then). */
    private val done = mutableListOf<() -> Unit>()

    fun run(context: Context, pending: BroadcastReceiver.PendingResult?, reason: String, onDone: (() -> Unit)? = null) {
        val c = context.applicationContext
        val live = NativeBridge.main
        if (live != null) {
            handler.post { live.invokeMethod("background", reason) }
            pending?.finish()
            onDone?.invoke()
            return
        }
        handler.post {
            pending?.let { waiting.add(it) }
            onDone?.let { done.add(it) }
            if (engine != null) {
                again = true
                if (reason == "location") againLocation = true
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
        bridge = NativeBridge(c, e, background = true) { handler.post { finish(c, e) } }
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
        timeout = Runnable { finish(c, e) }.also { handler.postDelayed(it, TIMEOUT_MS) }
    }

    /** The run's time limit, so finishing cancels only that and not runs queued behind it. */
    private var timeout: Runnable? = null

    private fun finish(c: Context, e: FlutterEngine) {
        // Only the engine this was for (its done and its timeout both land here, once each).
        if (engine !== e) return
        timeout?.let { handler.removeCallbacks(it) }
        timeout = null
        bridge?.detach()
        bridge = null
        engine?.destroy()
        engine = null
        Log.i(TAG, "done")
        if (again) {
            again = false
            val next = if (againLocation) "location" else "again"
            againLocation = false
            start(c, next)
            return
        }
        waiting.forEach { runCatching { it.finish() } }
        waiting.clear()
        done.forEach { runCatching { it() } }
        done.clear()
    }
}
