package app.prayertimes.wear

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Watch-local alerts, off unless the phone's Watch settings turn them on:
 * three long pulses at each adhan, one tap [TAP_BEFORE_MS] before jamaat.
 * One exact alarm is armed at a time; it re-arms itself after it fires.
 */
object WatchAlerts {
    private const val ACTION = "app.prayertimes.wear.ALERT"
    private const val TAP_BEFORE_MS = 10 * 60 * 1000L

    enum class Kind { ADHAN, TAP }

    /** The next alert after [now] the feed's prefs ask for, if any. */
    fun next(f: Feed, now: Long): Pair<Long, Kind>? {
        val due = mutableListOf<Pair<Long, Kind>>()
        for (p in f.days.flatMap { it.prayers }) {
            if (f.vibrateAdhan && p.start > now) due += p.start to Kind.ADHAN
            val j = p.jamaat
            if (f.tapBeforeJamaat && j != null && j - TAP_BEFORE_MS > now && f.markOf(p) == null) due += (j - TAP_BEFORE_MS) to Kind.TAP
        }
        return due.minByOrNull { it.first }
    }

    fun arm(c: Context, f: Feed?, now: Long = System.currentTimeMillis()) {
        val am = c.getSystemService(AlarmManager::class.java) ?: return
        val pi = PendingIntent.getBroadcast(
            c, 1, Intent(c, WatchAlertReceiver::class.java).setAction(ACTION),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val next = f?.let { next(it, now) }
        if (next == null) {
            am.cancel(pi)
            return
        }
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        runCatching {
            if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.first, pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.first, pi)
        }
    }

    fun vibrate(c: Context, kind: Kind) {
        val v: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            c.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION") c.getSystemService(Vibrator::class.java)
        } ?: return
        val pattern = if (kind == Kind.ADHAN) longArrayOf(0, 600, 300, 600, 300, 600) else longArrayOf(0, 200)
        v.vibrate(VibrationEffect.createWaveform(pattern, -1))
    }
}

class WatchAlertReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val f = WatchStore.load(c)
        val now = System.currentTimeMillis()
        // Anything due within the last half minute fires; later ones are skipped.
        if (f != null) {
            val fired = listOf(WatchAlerts.Kind.ADHAN, WatchAlerts.Kind.TAP).firstOrNull { k ->
                f.days.flatMap { it.prayers }.any { p ->
                    val at = if (k == WatchAlerts.Kind.ADHAN) p.start else (p.jamaat ?: Long.MAX_VALUE) - 10 * 60 * 1000L
                    val on = if (k == WatchAlerts.Kind.ADHAN) f.vibrateAdhan else f.tapBeforeJamaat
                    on && now >= at && now - at < 30_000L
                }
            }
            if (fired != null) WatchAlerts.vibrate(c, fired)
        }
        WatchAlerts.arm(c, f, now)
    }
}
