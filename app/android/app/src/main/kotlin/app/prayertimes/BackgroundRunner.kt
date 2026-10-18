package app.prayertimes

import android.content.BroadcastReceiver
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor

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
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(c)
        loader.ensureInitializationComplete(c, null)
        val e = FlutterEngine(c)
        engine = e
        bridge = NativeBridge(c, e, background = true) { handler.post { finish(c) } }
        e.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "package:prayertimes/platform/background.dart", "backgroundMain"),
            listOf(reason),
        )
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
