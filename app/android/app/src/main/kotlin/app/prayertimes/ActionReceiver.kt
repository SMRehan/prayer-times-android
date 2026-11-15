package app.prayertimes

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject

/** Notification buttons: snooze, skip silence, stop, and marks (queued for Dart). */
class ActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION = "app.prayertimes.ALERT_ACTION"
        const val SNOOZE_MS = 5 * 60 * 1000L

        /** Queues a mark for Dart, which applies it like a tap (change table, clock, MARKED). */
        fun queueMark(c: Context, key: String, status: String, source: String) {
            AlertStore.enqueue(c, JSONObject()
                .put("type", "mark")
                .put("key", key)
                .put("status", status)
                .put("at", System.currentTimeMillis())
                .put("source", source))
            if (status != "none") {
                AlertStore.addMarkedLocal(c, key)
                AlertStore.setLocalMark(c, key, status)
                Notifier.cancelForKey(c, key)
            } else {
                // Taken back here: the widgets show it unmarked now, not when Dart next rebuilds the feed.
                AlertStore.removeMarkedLocal(c, key)
                AlertStore.setLocalMark(c, key, "none")
            }
            WidgetUpdater.updateAll(c)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val c = context.applicationContext
        val action = intent.getStringExtra("action") ?: return
        val e = JSONObject(intent.getStringExtra("event") ?: "{}")
        val id = intent.getIntExtra("notificationId", 0)
        val key = e.optString("key").ifEmpty { null }
        when {
            action == "snooze" -> {
                Notifier.cancel(c, id)
                if (e.optString("kind") == "adhan") AdhanService.stop(c)
                AlertScheduler.replay(c, e, System.currentTimeMillis() + SNOOZE_MS)
            }
            action == "skipSilence" -> {
                val sid = e.optJSONObject("data")?.optString("silentId")?.ifEmpty { null }
                    ?: key?.let { "silent/$it" }
                if (sid != null) {
                    AlertStore.skipSilence(c, sid)
                    SilentController.end(c, sid)
                }
                if (e.optString("kind") != "bar") Notifier.cancel(c, id)
            }
            action == "stop" -> AdhanService.stop(c)
            action == "dismiss" -> Notifier.cancel(c, id)
            action == "markClock" -> {
                // Widget button: the status the clock gives right now.
                val feed = WidgetFeed.load(c) ?: return
                val now = System.currentTimeMillis()
                val p = feed.markTarget(c, now) ?: return
                queueMark(c, p.key, feed.clockStatus(p, now), "widget")
                BackgroundRunner.run(c, goAsync(), "mark")
            }
            action.startsWith("mark:") && key != null -> {
                var status = action.removePrefix("mark:")
                // "Prayed": the clock decides (on time, late, made up); Dart decides again if the feed is missing.
                if (status == "clock") {
                    val feed = WidgetFeed.load(c)
                    val p = feed?.all?.firstOrNull { it.key == key }
                    if (feed != null && p != null) status = feed.clockStatus(p, System.currentTimeMillis())
                }
                queueMark(c, key, status, "notification")
                if (e.optString("kind") == "adhan") AdhanService.stop(c)
                if (id != Notifier.ID_BAR) Notifier.cancel(c, id)
                BackgroundRunner.run(c, goAsync(), "mark")
            }
        }
    }
}
