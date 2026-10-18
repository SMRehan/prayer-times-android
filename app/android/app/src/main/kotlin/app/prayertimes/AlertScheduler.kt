package app.prayertimes

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject

/**
 * Arms one exact alarm at a time: the next event in the plan. When it fires,
 * AlertReceiver handles every event that is due and arms the next one, so
 * the app never holds more than a few alarms however long the plan is.
 */
object AlertScheduler {
    const val ACTION_FIRE = "app.prayertimes.ALERT_FIRE"
    const val ACTION_REPLAY = "app.prayertimes.ALERT_REPLAY"

    private const val REQ_NEXT = 100
    private const val REQ_SNOOZE = 101
    private const val REQ_TEST = 102

    /** Events more than this late (phone was off) are skipped if they make noise. */
    const val STALE_MS = 10 * 60 * 1000L

    fun alarmManager(c: Context) = c.getSystemService(AlarmManager::class.java)!!

    fun canExact(c: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager(c).canScheduleExactAlarms()

    /** Arms the first event after [after] (default: the last handled time or now). */
    fun armNext(c: Context, after: Long = maxOf(AlertStore.lastHandled(c), System.currentTimeMillis())) {
        val next = AlertStore.events(c).firstOrNull { it.optLong("at") > after }
        val pi = PendingIntent.getBroadcast(
            c, REQ_NEXT, Intent(c, AlertReceiver::class.java).setAction(ACTION_FIRE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val am = alarmManager(c)
        if (next == null) {
            am.cancel(pi)
            return
        }
        val at = next.optLong("at")
        setExact(c, at, pi, alarmClock = next.optString("kind") == "adhan" &&
            next.optJSONObject("data")?.optString("stream") == "alarm")
    }

    private fun setExact(c: Context, at: Long, pi: PendingIntent, alarmClock: Boolean) {
        val am = alarmManager(c)
        if (canExact(c)) {
            if (alarmClock) {
                val show = PendingIntent.getActivity(
                    c, 0, Intent(c, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                am.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), pi)
            } else {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            }
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    /** Plays [event] again at [at] (snooze, test alert). */
    fun replay(c: Context, event: JSONObject, at: Long, test: Boolean = false) {
        val pi = PendingIntent.getBroadcast(
            c, if (test) REQ_TEST else REQ_SNOOZE,
            Intent(c, AlertReceiver::class.java).setAction(ACTION_REPLAY).putExtra("event", event.toString()),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        setExact(c, at, pi, alarmClock = false)
    }
}
