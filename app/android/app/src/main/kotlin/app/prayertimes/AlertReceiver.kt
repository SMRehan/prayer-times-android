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
            // A rebuild started here keeps the receiver (and the process) alive until it is done.
            AlertScheduler.ACTION_FIRE -> fireDue(c, lazyAsync())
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

    /** goAsync() once, on first use: a second call would return nothing. */
    private fun lazyAsync(): () -> PendingResult? {
        var taken = false
        var result: PendingResult? = null
        return {
            if (!taken) {
                taken = true
                result = goAsync()
            }
            result.also { result = null }
        }
    }

    companion object {
        private val LATER_SOUNDS = setOf("azan", "prefBeep", "endBeep")

        fun fireDue(c: Context, async: () -> BroadcastReceiver.PendingResult? = { null }) {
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
                    AlertLog.record(c, e, "plan refresh requested")
                    continue
                }
                val late = now - e.optLong("at") > AlertScheduler.STALE_MS
                if (late && e.optString("kind") in setOf("adhan", "headsUp", "didYouPray", "reminder")) {
                    AlertLog.record(c, e, "skipped: too late (the phone was off or the alarm was delayed)")
                    continue
                }
                runCatching { handle(c, e, replay = false, async = async) }
            }
            val handledTo = due.maxOfOrNull { it.optLong("at") } ?: now
            AlertStore.setLastHandled(c, maxOf(last, handledTo))
            AlertScheduler.armNext(c)
            if (refresh) BackgroundRunner.run(c, async(), "refresh")
            // Each prayer alarm also re-books the widgets' redraw, in case that loop was lost.
            runCatching { WidgetUpdater.schedule(c) }
        }

        fun handle(c: Context, e: JSONObject, replay: Boolean, async: () -> BroadcastReceiver.PendingResult? = { null }) {
            val data = e.optJSONObject("data") ?: JSONObject()
            val key = e.optString("key").ifEmpty { null }
            val outcome: String = when (e.optString("kind")) {
                // The later sounds (azan, preferred-end and end beeps) are for a prayer not marked yet.
                "adhan" -> if (data.optString("moment") !in LATER_SOUNDS || !AlertStore.isMarked(c, key)) when (data.optString("type")) {
                    "vibrate" -> {
                        Haptics.play(c, data)
                        Notifier.post(c, e, Notifier.CH_HEADS_UP, Notifier.ID_ADHAN)
                        "vibrated"
                    }
                    "silent" -> "nothing (this prayer is set to silent)"
                    else -> {
                        AdhanService.start(c, e)
                        "played (${data.optString("type")}, ${data.optString("stream")})"
                    }
                } else "skipped: already marked"
                "headsUp" -> if (replay || !AlertStore.isMarked(c, key)) {
                    Notifier.post(c, e, Notifier.CH_HEADS_UP, Notifier.idFor(e))
                    "posted"
                } else "skipped: already marked"
                "silentStart" -> {
                    val sid = data.optString("silentId")
                    if (AlertStore.isSkipped(c, sid)) "skipped by you"
                    else when (SilentController.start(c, data.optString("mode"), sid, data.optLong("until"))) {
                        SilentController.Start.SILENCED -> {
                            // The prayer's own notification says so when it is on screen; else a notification of its own.
                            if (Notifier.barShowing(c)) Notifier.applyCurrentBar(c, onlyShown = true) else Notifier.postSilent(c, e)
                            "silenced the phone (${data.optString("mode")})"
                        }
                        SilentController.Start.ALREADY -> "skipped: already silent for another window"
                        SilentController.Start.NO_ACCESS -> {
                            // Say so, with a tap to the setting: silently doing nothing looks like it works.
                            Notifier.postSilentNoAccess(c, e)
                            "not silenced: Do Not Disturb access is off"
                        }
                    }
                }
                "silentEnd" -> {
                    SilentController.end(c, data.optString("silentId"))
                    Notifier.cancel(c, Notifier.ID_SILENT)
                    Notifier.applyCurrentBar(c, onlyShown = true)
                    "sound restored"
                }
                "didYouPray", "endingSoon" -> if (!AlertStore.isMarked(c, key)) {
                    Notifier.post(c, e, Notifier.CH_PROMPTS, Notifier.idFor(e))
                    "posted"
                } else "skipped: already marked"
                "bar" -> {
                    Notifier.bar(c, e)
                    "shown"
                }
                // "Update automatically": check where the phone is before the next phase.
                "locationCheck" -> if (!replay) {
                    BackgroundRunner.run(c, async(), "location")
                    "location check started"
                } else "skipped (replay)"
                // The user's own reminder: an alarm sound, or a notification.
                "reminder" -> if (data.optBoolean("alarm")) {
                    AdhanService.start(c, e)
                    "played as an alarm"
                } else {
                    Notifier.post(c, e, Notifier.CH_REMINDERS, Notifier.idFor(e))
                    "posted"
                }
                else -> "ignored"
            }
            AlertLog.record(c, e, outcome, replay)
        }
    }
}
