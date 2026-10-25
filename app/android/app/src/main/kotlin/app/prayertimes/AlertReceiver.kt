package app.prayertimes

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import org.json.JSONObject

/** Fires due events, then arms the next. Also re-arms after boot and clock changes. */
class AlertReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val c = context.applicationContext
        when (intent.action) {
            AlertScheduler.ACTION_FIRE -> fireDue(c)
            AlertScheduler.ACTION_REPLAY -> intent.getStringExtra("event")?.let { handle(c, JSONObject(it), replay = true) }
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_LOCKED_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> {
                AlertStore.setLastHandled(c, System.currentTimeMillis())
                Notifier.ensureChannels(c)
                Notifier.applyCurrentBar(c)
                AlertScheduler.armNext(c)
                WidgetUpdater.updateAll(c)
                // Times depend on the zone and the date: rebuild the plan.
                BackgroundRunner.run(c, goAsync(), "boot")
            }
        }
    }

    companion object {
        fun fireDue(c: Context) {
            val now = System.currentTimeMillis()
            val last = AlertStore.lastHandled(c)
            val due = AlertStore.events(c).filter { it.optLong("at") in (last + 1)..(now + 15_000) }
            // Only the latest bar state matters: per prayer with the live notification, else overall.
            val lastBars = due.filter { it.optString("kind") == "bar" }.associateBy { Notifier.barGroup(it) }.values.toSet()
            var refresh = false
            for (e in due) {
                if (e.optString("kind") == "bar" && e !in lastBars) continue
                if (e.optString("kind") == "refresh") {
                    refresh = true
                    continue
                }
                val late = now - e.optLong("at") > AlertScheduler.STALE_MS
                if (late && e.optString("kind") in setOf("adhan", "headsUp", "didYouPray", "reminder")) continue
                runCatching { handle(c, e, replay = false) }
            }
            val handledTo = due.maxOfOrNull { it.optLong("at") } ?: now
            AlertStore.setLastHandled(c, maxOf(last, handledTo))
            AlertScheduler.armNext(c)
            if (refresh) BackgroundRunner.run(c, null, "refresh")
        }

        fun handle(c: Context, e: JSONObject, replay: Boolean) {
            val data = e.optJSONObject("data") ?: JSONObject()
            val key = e.optString("key").ifEmpty { null }
            when (e.optString("kind")) {
                "adhan" -> when (data.optString("type")) {
                    "vibrate" -> {
                        vibrate(c)
                        Notifier.post(c, e, Notifier.CH_HEADS_UP, Notifier.ID_ADHAN)
                    }
                    "silent" -> {}
                    else -> AdhanService.start(c, e)
                }
                "headsUp" -> if (replay || !AlertStore.isMarked(c, key)) Notifier.post(c, e, Notifier.CH_HEADS_UP, Notifier.idFor(e))
                "silentStart" -> {
                    val sid = data.optString("silentId")
                    if (!AlertStore.isSkipped(c, sid) && SilentController.start(c, data.optString("mode"), sid)) {
                        // The prayer's own notification says so when it is on screen; else a notification of its own.
                        if (Notifier.barShowing(c)) Notifier.applyCurrentBar(c, onlyShown = true) else Notifier.postSilent(c, e)
                    }
                }
                "silentEnd" -> {
                    SilentController.end(c, data.optString("silentId"))
                    Notifier.cancel(c, Notifier.ID_SILENT)
                    Notifier.applyCurrentBar(c, onlyShown = true)
                }
                "didYouPray", "endingSoon" -> if (!AlertStore.isMarked(c, key)) {
                    Notifier.post(c, e, Notifier.CH_PROMPTS, Notifier.idFor(e))
                }
                "bar" -> Notifier.bar(c, e)
                // "Update automatically": check where the phone is before the next phase.
                "locationCheck" -> if (!replay) BackgroundRunner.run(c, null, "location")
                // The user's own reminder: an alarm sound, or a notification.
                "reminder" -> if (data.optBoolean("alarm")) AdhanService.start(c, e) else Notifier.post(c, e, Notifier.CH_REMINDERS, Notifier.idFor(e))
            }
        }

        private fun vibrate(c: Context) {
            val v = if (Build.VERSION.SDK_INT >= 31) {
                c.getSystemService(VibratorManager::class.java).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                c.getSystemService(Vibrator::class.java)
            }
            v?.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 400, 200, 400, 200, 400), -1))
        }
    }
}
