package app.prayertimes

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONObject

/**
 * Debug builds only: fire an alert event now, from adb.
 *   adb shell am broadcast -n app.prayertimes/.DebugReceiver -a app.prayertimes.DEBUG_FIRE --es id 'adhan/2026-10-19/asr'
 *   adb shell am broadcast -n app.prayertimes/.DebugReceiver -a app.prayertimes.DEBUG_FIRE --es json '{...}'
 *   adb shell am broadcast -n app.prayertimes/.DebugReceiver -a app.prayertimes.DEBUG_DUMP
 */
class DebugReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val c = context.applicationContext
        when (intent.action) {
            "app.prayertimes.DEBUG_FIRE" -> {
                val e = intent.getStringExtra("json")?.let(::JSONObject)
                    ?: intent.getStringExtra("id")?.let { AlertStore.event(c, it) }
                    ?: intent.getStringExtra("kind")?.let { k ->
                        AlertStore.events(c).firstOrNull { it.optString("kind") == k && it.optLong("at") > System.currentTimeMillis() }
                    }
                if (e == null) {
                    Log.w("PrayerDebug", "no such event")
                    return
                }
                Log.i("PrayerDebug", "fire ${e.optString("id")}")
                AlertReceiver.handle(c, e, replay = true)
            }
            "app.prayertimes.DEBUG_DUMP" -> {
                val now = System.currentTimeMillis()
                val events = AlertStore.events(c)
                Log.i("PrayerDebug", "events=${events.size} lastHandled=${AlertStore.lastHandled(c)} silent=${SilentController.active(c)} queue=${AlertStore.queueSize(c)}")
                events.filter { it.optLong("at") > now - 3_600_000 }.take(40).forEach {
                    Log.i("PrayerDebug", "${java.util.Date(it.optLong("at"))} ${it.optString("id")} | ${it.optString("title")}")
                }
            }
            "app.prayertimes.DEBUG_RUN" -> BackgroundRunner.run(c, goAsync(), "debug")
        }
    }
}
