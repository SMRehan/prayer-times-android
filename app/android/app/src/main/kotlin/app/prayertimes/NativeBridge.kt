package app.prayertimes

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/**
 * The `app.prayertimes/native` channel, used by both the app's engine and
 * the headless one BackgroundRunner starts.
 */
class NativeBridge(
    private val context: Context,
    engine: FlutterEngine,
    private val background: Boolean,
    private val onDone: (() -> Unit)? = null,
) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "app.prayertimes/native"

        /** The visible app's channel, so background work goes to the live engine. */
        @Volatile var main: MethodChannel? = null

        var activity: Activity? = null
        var pendingRoute: String? = null
        var soundResult: MethodChannel.Result? = null
        var textResult: MethodChannel.Result? = null
        const val REQ_TEXT = 4405
        const val REQ_SOUND = 4401
        const val REQ_NOTIFICATIONS = 4402
    }

    val channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).also {
        it.setMethodCallHandler(this)
        if (!background) main = it
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val c = context
        when (call.method) {
            "setPlan" -> {
                AlertStore.savePlan(c, call.arguments as String)
                // Local marks stay until the new widget feed is written (setWidgetFeed): clearing them here left
                // the old feed drawing a just-marked prayer as unmarked in between.
                AlertStore.setLastHandled(c, System.currentTimeMillis())
                Notifier.ensureChannels(c)
                Notifier.cancelForMarked(c)
                Notifier.applyCurrentBar(c)
                AlertScheduler.armNext(c)
                result.success(true)
            }
            "takeQueue" -> result.success(AlertStore.takeQueue(c))
            "setBackgroundHandle" -> {
                // Tagged with this install's update time: a handle from an older build is never used.
                AlertStore.prefs(c).edit().putLong("bgHandle", (call.arguments as Number).toLong())
                    .putLong("bgHandleBuild", BackgroundRunner.installTime(c)).apply()
                result.success(true)
            }
            "backgroundReason" -> result.success(BackgroundRunner.reason)
            // The Alert log screen: what is planned next and what fired recently, as JSON text.
            "alertLog" -> result.success(
                JSONObject().put("planned", AlertLog.planned(c)).put("fired", AlertLog.fired(c)).toString(),
            )
            "systemIsDark" -> result.success(
                (c.resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) ==
                    android.content.res.Configuration.UI_MODE_NIGHT_YES,
            )
            "backgroundDone" -> {
                result.success(true)
                onDone?.invoke()
            }
            "status" -> result.success(status(c))
            // The installed version, for the update check: its name ("1.1.0") and version code.
            "appVersion" -> {
                val info = c.packageManager.getPackageInfo(c.packageName, 0)
                result.success(mapOf("name" to (info.versionName ?: ""), "code" to info.longVersionCode))
            }
            // Whether a watch is connected and which version it runs (WatchUpdateSender.watchVersion).
            "watchVersion" -> {
                Thread {
                    val v = WatchUpdateSender.watchVersion(c)
                    android.os.Handler(android.os.Looper.getMainLooper()).post { result.success(v) }
                }.start()
            }
            // A newer phone app: download it and install it over this one (PhoneUpdater); answers with the outcome.
            "installPhoneUpdate" -> {
                val a = JSONObject(call.arguments as String)
                // Held up by a foreground service, so leaving the app doesn't stall the download.
                UpdateWorkService.begin(c, "Downloading the phone app")
                Thread {
                    val outcome = try {
                        PhoneUpdater.install(c, a.optString("url"), a.optLong("code"))
                    } finally {
                        UpdateWorkService.end(c)
                    }
                    android.os.Handler(android.os.Looper.getMainLooper()).post { result.success(outcome) }
                }.start()
            }
            // A newer watch app: download it and send it to the watch (WatchUpdateSender); answers with the outcome.
            "sendWatchUpdate" -> {
                val a = JSONObject(call.arguments as String)
                // Held up by a foreground service, so leaving the app doesn't stall the download or the transfer.
                UpdateWorkService.begin(c, "Downloading the watch app")
                Thread {
                    val outcome = try {
                        WatchUpdateSender.send(c, a.optString("url"), a.optString("name"), a.optLong("code"), WatchUpdateSender.toApp(c, "watch"))
                    } finally {
                        UpdateWorkService.end(c)
                    }
                    android.os.Handler(android.os.Looper.getMainLooper()).post { result.success(outcome) }
                }.start()
            }
            // A web page or download in the browser (a new version's APK or its release notes).
            "openUrl" -> {
                val url = call.arguments as String
                val ok = url.startsWith("https://") && runCatching {
                    c.startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                }.isSuccess
                result.success(ok)
            }
            "openSettings" -> {
                openSettings(c, call.arguments as String)
                result.success(true)
            }
            "requestNotifications" -> {
                val a = activity
                if (Build.VERSION.SDK_INT >= 33 && a != null) {
                    a.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_NOTIFICATIONS)
                }
                result.success(true)
            }
            "testAlert" -> {
                val e = JSONObject(call.arguments as String)
                AlertScheduler.replay(c, e, System.currentTimeMillis() + (e.optLong("delayMs", 60_000)), test = true)
                result.success(true)
            }
            "fireNow" -> {
                // Debug and tests: handle one event straight away.
                AlertReceiver.handle(c, JSONObject(call.arguments as String), replay = true)
                result.success(true)
            }
            "previewSound" -> {
                val a = JSONObject(call.arguments as String)
                result.success(SoundPreview.play(c, a.optString("raw"), a.optString("uri")))
            }
            "stopPreview" -> {
                SoundPreview.stop()
                result.success(true)
            }
            "stopAdhan" -> {
                AdhanService.stop(c)
                SilentController.end(c, null)
                result.success(true)
            }
            "pickText" -> {
                val a = activity ?: return result.success(null)
                textResult = result
                a.startActivityForResult(
                    Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*")
                        .putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("text/csv", "text/comma-separated-values", "text/plain", "application/csv", "application/vnd.ms-excel")),
                    REQ_TEXT,
                )
            }
            "pickSound" -> {
                val a = activity ?: return result.success(null)
                soundResult = result
                a.startActivityForResult(
                    Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("audio/*"),
                    REQ_SOUND,
                )
            }
            "launchRoute" -> {
                result.success(pendingRoute)
                pendingRoute = null
            }
            "silentActive" -> result.success(SilentController.active(c))
            "currentLocation" -> LocationHelper.current(c, activity, result)
            "backgroundLocation" -> LocationHelper.requestBackground(c, activity, result)
            "deviceName" -> result.success(
                android.provider.Settings.Global.getString(c.contentResolver, android.provider.Settings.Global.DEVICE_NAME)
                    ?: Build.MODEL,
            )
            "shareFile" -> {
                val args = call.arguments as Map<*, *>
                shareFile(c, args["name"] as String, args["text"] as? String, args["bytes"] as? ByteArray, args["mime"] as String)
                result.success(true)
            }
            "calendarPermission" -> CalendarSync.requestPermission(c, activity, result)
            "calendars" -> result.success(CalendarSync.calendars(c))
            "syncCalendar" -> {
                runCatching { CalendarSync.sync(c, call.arguments as String) }
                    .onFailure { android.util.Log.w("PrayerCalendar", "sync failed: ${it.message}") }
                result.success(true)
            }
            "clearCalendar" -> {
                CalendarSync.clear(c)
                result.success(true)
            }
            "broadcastMarked" -> {
                AutomationReceiver.broadcastMarked(c, call.arguments as Map<*, *>)
                result.success(true)
            }
            "broadcastMarks" -> {
                AutomationReceiver.broadcastMarks(c, call.arguments as Map<*, *>)
                result.success(true)
            }
            "setAutomation" -> {
                AutomationReceiver.setEnabled(c, call.arguments as Boolean)
                result.success(true)
            }
            "setWidgetFeed" -> {
                WidgetFeed.save(c, call.arguments as String)
                // Local marks the new feed already shows are done with; one made after this feed read the
                // marks (a tap during the rebuild) stays until the next feed carries it.
                WidgetFeed.load(c)?.let { AlertStore.reconcileLocal(c, it) }
                WidgetFeed.load(c)?.let { AutomationReceiver.timesChanged(c, it) }
                WidgetUpdater.updateAll(c)
                WearSync.pushFeed(c, call.arguments as String)
                result.success(true)
            }
            "pinWidget" -> result.success(pinWidget(c, call.arguments as String))
            "timeZone" -> result.success(java.util.TimeZone.getDefault().id)
            else -> result.notImplemented()
        }
    }

    private fun status(c: Context): Map<String, Any?> {
        val nm = c.getSystemService(NotificationManager::class.java)!!
        val pm = c.getSystemService(PowerManager::class.java)!!
        return mapOf(
            "sdk" to Build.VERSION.SDK_INT,
            "notifications" to ((Build.VERSION.SDK_INT < 33 ||
                c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) &&
                nm.areNotificationsEnabled()),
            "exactAlarms" to AlertScheduler.canExact(c),
            "battery" to pm.isIgnoringBatteryOptimizations(c.packageName),
            "fullScreen" to (Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()),
            "dnd" to nm.isNotificationPolicyAccessGranted,
            "nextAlert" to AlertStore.events(c).firstOrNull {
                it.optLong("at") > System.currentTimeMillis() && it.optString("kind") != "bar" && it.optString("kind") != "refresh"
            }?.optLong("at"),
            "planEnds" to AlertStore.events(c).lastOrNull()?.optLong("at"),
        )
    }

    private fun openSettings(c: Context, kind: String) {
        val pkg = Uri.parse("package:${c.packageName}")
        val intent = when (kind) {
            "notifications" -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, c.packageName)
            "exactAlarms" -> if (Build.VERSION.SDK_INT >= 31) Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, pkg) else null
            "battery" -> Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            "fullScreen" -> if (Build.VERSION.SDK_INT >= 34) Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, pkg) else null
            "dnd" -> Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
            // "Install unknown apps" for Prayer times, so it can update itself.
            "unknownSources" -> Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, pkg)
            else -> null
        } ?: Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        runCatching { (activity ?: c).startActivity(intent) }
            .onFailure { c.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
    }

    /** Writes [text] or [bytes] to a cache file and opens the share sheet for it. */
    private fun shareFile(c: Context, name: String, text: String?, bytes: ByteArray?, mime: String) {
        val dir = java.io.File(c.cacheDir, "share").apply { mkdirs() }
        val f = java.io.File(dir, name).apply { if (bytes != null) writeBytes(bytes) else writeText(text ?: "") }
        val uri = androidx.core.content.FileProvider.getUriForFile(c, "${c.packageName}.files", f)
        val send = Intent(Intent.ACTION_SEND).setType(mime).putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        val chooser = Intent.createChooser(send, name).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        (activity ?: c).startActivity(chooser)
    }

    /** Asks the launcher to add a widget (Android 8+ launchers that support it). */
    private fun pinWidget(c: Context, kind: String): Boolean {
        val m = android.appwidget.AppWidgetManager.getInstance(c)
        if (!m.isRequestPinAppWidgetSupported) return false
        val cls = when (kind) {
            "next" -> NextWidget::class.java
            "countdown" -> CountdownWidget::class.java
            "smart" -> SmartWidget::class.java
            "tracker" -> TrackerWidget::class.java
            else -> TodayWidget::class.java
        }
        return m.requestPinAppWidget(android.content.ComponentName(c, cls), null, null)
    }

    fun detach() {
        channel.setMethodCallHandler(null)
        if (main === channel) main = null
    }
}
