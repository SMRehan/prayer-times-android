package app.prayertimes

import android.content.Intent
import android.os.Bundle
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var bridge: NativeBridge? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        NativeBridge.pendingRoute = routeOf(intent)
        super.onCreate(savedInstanceState)
        NativeBridge.activity = this
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        bridge = NativeBridge(applicationContext, flutterEngine, background = false)
        io.flutter.plugin.common.EventChannel(flutterEngine.dartExecutor.binaryMessenger, CompassStream.CHANNEL)
            .setStreamHandler(compass)
    }

    private val compass by lazy { CompassStream(applicationContext) }

    override fun onPause() {
        super.onPause()
        compass.pause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        bridge?.detach()
        bridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        routeOf(intent)?.let { route -> NativeBridge.main?.invokeMethod("openRoute", route) }
    }

    /** A notification's route, or the mark link `prayertimes://mark?key=…&status=…`. */
    private fun routeOf(i: Intent?): String? {
        i?.getStringExtra("route")?.let { return it }
        val uri = i?.data ?: return null
        if (uri.scheme != "prayertimes" || uri.host != "mark") return null
        val key = uri.getQueryParameter("key") ?: return null
        val status = uri.getQueryParameter("status") ?: ""
        return "/mark?key=${android.net.Uri.encode(key)}&status=${android.net.Uri.encode(status)}"
    }

    override fun onResume() {
        super.onResume()
        compass.resume()
        NativeBridge.activity = this
    }

    override fun onDestroy() {
        if (NativeBridge.activity === this) NativeBridge.activity = null
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == LocationHelper.REQ_LOCATION) LocationHelper.onPermissionResult(applicationContext)
        if (requestCode == CalendarSync.REQ_CALENDAR) CalendarSync.onPermissionResult(applicationContext)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == NativeBridge.REQ_TEXT) {
            val result = NativeBridge.textResult ?: return
            NativeBridge.textResult = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) return result.success(null)
            // A timetable is a few hundred KB at most; refuse anything that is not.
            val text = runCatching {
                contentResolver.openInputStream(uri)?.use { it.readNBytes(2_000_000).toString(Charsets.UTF_8) }
            }.getOrNull()
            var name: String? = null
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) name = c.getString(0)
            }
            return result.success(if (text == null) null else mapOf("name" to (name ?: "timetable.csv"), "text" to text))
        }
        if (requestCode != NativeBridge.REQ_SOUND) return
        val result = NativeBridge.soundResult ?: return
        NativeBridge.soundResult = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        runCatching {
            contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        var name: String? = null
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) name = c.getString(0)
        }
        result.success(mapOf("uri" to uri.toString(), "name" to (name?.substringBeforeLast('.') ?: "Sound")))
    }
}
