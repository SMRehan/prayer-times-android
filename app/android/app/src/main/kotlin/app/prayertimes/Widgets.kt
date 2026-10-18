package app.prayertimes

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

class NextWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

class TodayWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

class CountdownWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

class TrackerWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = WidgetUpdater.updateAll(c)
    override fun onDisabled(c: Context) = WidgetUpdater.schedule(c)
}

/** The refresh alarm: redraws every widget and books the next one. */
class WidgetTickReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) = WidgetUpdater.updateAll(c.applicationContext)
}

/**
 * Draws all four widgets from the feed at the current time, then books
 * the next redraw: each minute while a countdown is on screen, else at the
 * next prayer boundary. The alarm is non-waking, so a sleeping phone isn't
 * woken for it; the widgets catch up when the screen comes on.
 */
object WidgetUpdater {
    private val providers = listOf(NextWidget::class.java, TodayWidget::class.java, CountdownWidget::class.java, TrackerWidget::class.java)

    private fun ids(c: Context, cls: Class<*>): IntArray =
        AppWidgetManager.getInstance(c).getAppWidgetIds(ComponentName(c, cls))

    private fun anyWidgets(c: Context) = providers.any { ids(c, it).isNotEmpty() }

    fun updateAll(c: Context) {
        val m = AppWidgetManager.getInstance(c)
        val feed = WidgetFeed.load(c)
        val now = System.currentTimeMillis()
        for (cls in providers) {
            val ids = ids(c, cls)
            if (ids.isEmpty()) continue
            val views = if (feed == null) empty(c, cls) else when (cls) {
                NextWidget::class.java -> WidgetRenderer.next(c, feed, now)
                TodayWidget::class.java -> WidgetRenderer.today(c, feed, now)
                CountdownWidget::class.java -> WidgetRenderer.countdown(c, feed, now)
                else -> WidgetRenderer.tracker(c, feed, now)
            }
            m.updateAppWidget(ids, views)
        }
        schedule(c, feed, now)
    }

    /** Before the app has run once: a plain card that opens it. */
    private fun empty(c: Context, cls: Class<*>): RemoteViews {
        val layout = when (cls) {
            NextWidget::class.java -> R.layout.widget_next
            TodayWidget::class.java -> R.layout.widget_today
            CountdownWidget::class.java -> R.layout.widget_countdown
            else -> R.layout.widget_tracker
        }
        return RemoteViews(c.packageName, layout).apply { setOnClickPendingIntent(R.id.root, WidgetRenderer.openToday(c)) }
    }

    fun schedule(c: Context, feed: WidgetFeed? = WidgetFeed.load(c), now: Long = System.currentTimeMillis()) {
        val am = c.getSystemService(AlarmManager::class.java) ?: return
        val pi = PendingIntent.getBroadcast(
            c, 7001, Intent(c, WidgetTickReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        if (feed == null || !anyWidgets(c)) {
            am.cancel(pi)
            return
        }
        val target = feed.target(now)
        val countdown = target != null && ((target.second && target.first.jamaat!! - now < 2 * 3_600_000) ||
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
