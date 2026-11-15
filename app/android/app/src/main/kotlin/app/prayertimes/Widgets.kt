package app.prayertimes

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

class NextWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, o: Bundle) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

class TodayWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, o: Bundle) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

class CountdownWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, o: Bundle) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

class SmartWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, o: Bundle) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

class TrackerWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, o: Bundle) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

/** The refresh alarm: redraws every widget and books the next one. */
class WidgetTickReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val app = c.applicationContext
        // Always draw, screen on or off. The alarm doesn't wake the phone, so this only runs while it is awake
        // anyway, and drawing then costs little; skipping it left the widgets showing whatever they had
        // before the screen went off, until the next tick after it came back on.
        runCatching { Notifier.applyCurrentBar(app, onlyShown = true) }
            .onFailure { android.util.Log.e("PrayerWidget", "bar refresh failed", it) }
        WidgetUpdater.updateAll(app)
    }
}

/**
 * Draws all the widgets from the feed at the current time, then books the next redraw: each minute while
 * minutes left are on screen (Next, Countdown or Smart widgets, or the always-on notification), else at the
 * next moment anything changes. The alarm is non-waking, so a sleeping phone isn't woken for it; an
 * overdue one runs as soon as the phone wakes. The next redraw is booked even when a drawing fails, so one
 * bad drawing can't stop the widgets for good.
 */
object WidgetUpdater {
    private val providers = listOf(
        NextWidget::class.java, TodayWidget::class.java, CountdownWidget::class.java, TrackerWidget::class.java, SmartWidget::class.java,
    )

    private fun ids(c: Context, cls: Class<*>): IntArray =
        AppWidgetManager.getInstance(c).getAppWidgetIds(ComponentName(c, cls))

    private fun anyWidgets(c: Context) = providers.any { ids(c, it).isNotEmpty() }

    fun updateAll(c: Context) {
        val m = AppWidgetManager.getInstance(c)
        val feed = WidgetFeed.load(c)
        val now = System.currentTimeMillis()
        try {
            for (cls in providers) {
                // One drawing per widget: each is sized for its own box.
                for (id in ids(c, cls)) {
                    runCatching {
                        val views = runCatching { if (feed == null) empty(c, cls) else render(c, cls, feed, now, sizeOf(c, m, id, layout(cls))) }
                            .getOrElse { empty(c, cls) }
                        m.updateAppWidget(id, views)
                    }.onFailure { android.util.Log.e("PrayerWidget", "drawing ${cls.simpleName} failed", it) }
                }
            }
            // The always-on notification is drawn from the same feed, on the same minute.
            runCatching { Notifier.alwaysOn(c, feed, now) }.onFailure { android.util.Log.e("PrayerAlways", "always-on notification failed", it) }
            if (feed != null) heal(c, feed, now)
        } finally {
            runCatching { schedule(c, feed, now) }.onFailure { android.util.Log.e("PrayerWidget", "booking the next redraw failed", it) }
        }
    }

    /**
     * Asks Dart for a fresh feed when this one is out of date: built more than 36 hours ago (the nightly
     * rebuild has been failing), or drawn for light while the phone is in dark mode or the other way round
     * (the widgets follow the phone). At most once an hour, so a rebuild that fails doesn't loop.
     */
    private fun heal(c: Context, feed: WidgetFeed, now: Long) {
        val old = feed.builtAt > 0 && now - feed.builtAt > 36 * 3_600_000L
        val night = (android.content.res.Resources.getSystem().configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val wrongTheme = feed.followsSystem && night != feed.isDark
        if (!old && !wrongTheme) return
        val p = AlertStore.prefs(c)
        if (now - p.getLong("widgetHealAt", 0L) < 3_600_000L) return
        p.edit().putLong("widgetHealAt", now).apply()
        // A job holds the process open until the rebuild is written (a tick returns at once).
        BackgroundJob.start(c, if (wrongTheme) "theme" else "stale")
    }

    fun layout(cls: Class<*>): Int = when (cls) {
        NextWidget::class.java -> R.layout.widget_next
        TodayWidget::class.java -> R.layout.widget_today
        CountdownWidget::class.java -> R.layout.widget_countdown
        SmartWidget::class.java -> R.layout.widget_smart
        else -> R.layout.widget_tracker
    }

    fun render(c: Context, cls: Class<*>, feed: WidgetFeed, now: Long, size: WSize): RemoteViews = when (cls) {
        NextWidget::class.java -> WidgetRenderer.next(c, feed, now, size)
        TodayWidget::class.java -> WidgetRenderer.today(c, feed, now, size)
        CountdownWidget::class.java -> WidgetRenderer.countdown(c, feed, now, size)
        SmartWidget::class.java -> WidgetRenderer.smart(c, feed, now, size)
        else -> WidgetRenderer.tracker(c, feed, now, size)
    }

    /**
     * The widget's box in dp, as the launcher reports it: in portrait the narrowest width and the tallest
     * height, in landscape the other way round. Before the launcher says, the layout's default size.
     */
    private fun sizeOf(c: Context, m: AppWidgetManager, id: Int, layout: Int): WSize {
        val o = m.getAppWidgetOptions(id)
        val minW = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
        val maxH = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
        val maxW = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH)
        val minH = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
        if (minW <= 0 || minH <= 0) return WidgetRenderer.design.getValue(layout)
        val landscape = c.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        return if (landscape) WSize(maxW.toFloat(), minH.toFloat()) else WSize(minW.toFloat(), maxH.toFloat())
    }

    /** Before the app has run once: a plain card that opens it. */
    private fun empty(c: Context, cls: Class<*>): RemoteViews =
        RemoteViews(c.packageName, layout(cls)).apply { setOnClickPendingIntent(R.id.root, WidgetRenderer.openToday(c)) }

    fun schedule(c: Context, feed: WidgetFeed? = WidgetFeed.load(c), now: Long = System.currentTimeMillis()) {
        val am = c.getSystemService(AlarmManager::class.java) ?: return
        val pi = PendingIntent.getBroadcast(
            c, 7001, Intent(c, WidgetTickReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val bar = Notifier.barShowing(c) || feed?.alwaysOn == true
        if (feed == null || (!anyWidgets(c) && !bar)) {
            am.cancel(pi)
            return
        }
        val target = feed.target(now)
        // Next and Countdown show minutes left, as Smart does: each minute while any of them is placed.
        val countdown = bar || ids(c, SmartWidget::class.java).isNotEmpty() ||
            ids(c, NextWidget::class.java).isNotEmpty() || ids(c, CountdownWidget::class.java).isNotEmpty() ||
            target != null && ((target.second && target.first.jamaat!! - now < 2 * 3_600_000) ||
            (!target.second && target.first.start - now < 2 * 3_600_000))
        val nextMinute = now - now % 60_000 + 60_000
        val boundary = feed.nextBoundary(now) ?: (now + 3_600_000)
        val at = if (countdown) minOf(nextMinute, boundary) else minOf(boundary, now + 30 * 60_000)
        if (AlertScheduler.canExact(c)) {
            am.setExact(AlarmManager.RTC, at, pi)
        } else {
            am.set(AlarmManager.RTC, at, pi)
        }
    }

    fun hidden(views: RemoteViews, id: Int, hide: Boolean) = views.setViewVisibility(id, if (hide) View.GONE else View.VISIBLE)
}
