package app.prayertimes.wear

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * Watch-local alerts, off unless the phone's Watch settings turn them on. Each is a different buzz
 * (see [Haptics]): the start (with "vibrate at adhan"), one tap [TAP_BEFORE_MS] before jamaat (with "tap before
 * jamaat"), and at each change of period (heads-up before the preferred end, the preferred end, ending soon, the
 * end) while the prayer is unmarked. One exact alarm is armed at a time; it re-arms itself after it fires.
 */
object WatchAlerts {
    private const val ACTION = "app.prayertimes.wear.ALERT"
    const val REFRESH = "app.prayertimes.wear.REFRESH"
    private const val TAP_BEFORE_MS = 10 * 60 * 1000L

    /** Every alert the feed's prefs ask for, in no order: its time, its buzz and the prayer it belongs to. */
    private fun all(f: Feed): List<Triple<Long, Haptics.Alert, Prayer>> = buildList {
        for (p in f.days.flatMap { it.prayers }) {
            if (f.vibrateAdhan) add(Triple(p.start, Haptics.Alert.START, p))
            val j = p.jamaat
            if (f.tapBeforeJamaat && j != null) add(Triple(j - TAP_BEFORE_MS, Haptics.Alert.JAMAAT_SOON, p))
            if (f.vibrateMoments) {
                val pe = f.preferredEnd(p)
                if (f.lightFrom(p) > p.start) add(Triple(f.lightFrom(p), Haptics.Alert.PREFERRED_SOON, p))
                if (p.preferred != null && pe > p.start) add(Triple(pe, Haptics.Alert.PREFERRED_END, p))
                // The buzz for Ending soon follows the setting even where the ring stays yellow.
                add(Triple(f.soonAt(p), Haptics.Alert.ENDING_SOON, p))
                add(Triple(p.end, Haptics.Alert.END, p))
            }
        }
    }

    /** The next alert after [now], if any. */
    fun next(f: Feed, now: Long): Pair<Long, Haptics.Alert>? =
        all(f).filter { it.first > now }.minByOrNull { it.first }?.let { it.first to it.second }

    /** The alert that is due now (within the last half minute), unless its prayer is marked (the start always buzzes). */
    fun due(f: Feed, now: Long): Pair<Long, Haptics.Alert>? =
        all(f).filter { now >= it.first && now - it.first < 30_000L && (it.second == Haptics.Alert.START || f.markOf(it.third) == null) }
            .maxByOrNull { it.first }?.let { it.first to it.second }

    /** The next moment the tile and complications change by themselves: any change of period, a silent window edge. */
    fun nextBoundary(f: Feed, now: Long): Long? =
        f.days.flatMap { it.prayers }
            .flatMap { p -> f.cells(p).map { it.at } + listOfNotNull(f.lightFrom(p), p.silentFrom, p.silentTo) }
            .plus(f.days.map { it.dayStart })
            .filter { it > now }.minOrNull()

    /**
     * One alarm does both jobs: the next buzz, or the next change the tile and complications show (a period turning, a
     * silent window edge, midnight), whichever is first. It fires a moment after a boundary so the redraw sees it as
     * passed. The complications count down by themselves and are no longer polled, so this is their only wake-up.
     */
    fun arm(c: Context, f: Feed?, now: Long = System.currentTimeMillis()) {
        val am = c.getSystemService(AlarmManager::class.java) ?: return
        // The separate refresh alarm of earlier builds is gone.
        am.cancel(PendingIntent.getBroadcast(c, 2, Intent(c, WatchAlertReceiver::class.java).setAction(REFRESH),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
        val pi = PendingIntent.getBroadcast(
            c, 1, Intent(c, WatchAlertReceiver::class.java).setAction(ACTION),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val buzz = f?.let { next(it, now) }?.first
        val change = f?.let { nextBoundary(it, now) }?.plus(2_000)
        val at = listOfNotNull(buzz, change).minOrNull()
        if (at == null) {
            am.cancel(pi)
            return
        }
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        runCatching {
            if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }
}

class WatchAlertReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        // Just updated (from the phone or adb): the phone learns the new version without the app being opened.
        if (i.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            WatchInstaller.reportVersion(c)
            WatchInstaller.load(c)
            UpdateNotice.clear(c)
        }
        val f = WatchStore.load(c)
        val now = System.currentTimeMillis()
        // A buzz or a boundary passed (or the watch restarted): redraw the tile and complications from the clock.
        WatchStore.refreshSurfaces(c)
        // Anything due within the last half minute buzzes; later ones are skipped.
        // The refresh alarm fires a moment after the alert alarm for the same time: buzz once per alert.
        val seen = c.getSharedPreferences("watch_alerts", Context.MODE_PRIVATE)
        if (f != null) WatchAlerts.due(f, now)?.let { (at, kind) ->
            if (at > seen.getLong("last", 0L)) {
                seen.edit().putLong("last", at).apply()
                Haptics.alert(c, kind)
            }
        }
        WatchAlerts.arm(c, f, now)
    }
}
