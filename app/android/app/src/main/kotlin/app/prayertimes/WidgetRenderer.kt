package app.prayertimes

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

/** Builds each widget's RemoteViews from the feed at a moment. */
object WidgetRenderer {
    fun openToday(c: Context): PendingIntent = PendingIntent.getActivity(
        c, 7100,
        Intent(c, MainActivity::class.java).putExtra("route", "/today").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun markClock(c: Context): PendingIntent = PendingIntent.getBroadcast(
        c, 7101,
        Intent(c, ActionReceiver::class.java).putExtra("action", "markClock"),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /** Tints a view's rounded background (Android 12+), or fills it flat before that. */
    private fun tint(v: RemoteViews, id: Int, color: Int) {
        if (android.os.Build.VERSION.SDK_INT >= 31) {
            v.setColorStateList(id, "setBackgroundTintList", android.content.res.ColorStateList.valueOf(color))
        } else {
            v.setInt(id, "setBackgroundColor", color)
        }
    }

    private fun dp(c: Context, v: Float) = (v * c.resources.displayMetrics.density).toInt()

    /** Card colour and see-through alpha, and the reading direction. */
    private fun base(c: Context, feed: WidgetFeed, layout: Int, card: Int): RemoteViews =
        RemoteViews(c.packageName, layout).apply {
            setInt(R.id.bg, "setColorFilter", card)
            setInt(R.id.bg, "setImageAlpha", feed.surfaceAlpha)
            setInt(R.id.root, "setLayoutDirection", if (feed.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
            setOnClickPendingIntent(R.id.root, openToday(c))
        }

    private fun statusWord(feed: WidgetFeed, s: String) = when (s) {
        "jamaat" -> feed.s("statusJamaat")
        "ontime" -> feed.s("statusOnTime")
        "late" -> feed.s("statusLate")
        "missed" -> feed.s("statusMissed")
        "madeup" -> feed.s("statusMadeUp")
        "now" -> feed.s("statusNow")
        else -> feed.s("statusLater")
    }

    fun next(c: Context, feed: WidgetFeed, now: Long): RemoteViews {
        val v = base(c, feed, R.layout.widget_next, feed.color("brand"))
        val ink = feed.color("onBrand")
        val ink2 = feed.color("onBrand2")
        val t = feed.target(now) ?: return v
        val (p, hasJamaat) = t
        v.setTextViewText(R.id.name, if (feed.urduNames) p.name else p.nameEn)
        v.setTextColor(R.id.name, ink)
        if (!feed.urduNames) v.setTextViewTextSize(R.id.name, android.util.TypedValue.COMPLEX_UNIT_SP, 18f)
        v.setTextViewText(R.id.title, feed.digits(if (hasJamaat) p.jamaatFull else p.startFull))
        v.setTextColor(R.id.title, ink)
        val left = feed.duration((if (hasJamaat) p.jamaat!! else p.start) - now)
        v.setTextViewText(R.id.sub, if (hasJamaat) feed.s("inAt").replace("{duration}", left) else feed.s("in").replace("{duration}", left))
        v.setTextColor(R.id.sub, ink2)
        val silent = p.silentFrom != null && p.silentFrom > now && hasJamaat
        WidgetUpdater.hidden(v, R.id.silent, !silent)
        if (silent) {
            v.setTextViewText(R.id.silent, feed.digits(p.silentLabel))
            v.setTextColor(R.id.silent, ink2)
        }
        return v
    }

    private val cols = listOf(R.id.col0, R.id.col1, R.id.col2, R.id.col3, R.id.col4)
    private val names = listOf(R.id.name0, R.id.name1, R.id.name2, R.id.name3, R.id.name4)
    private val starts = listOf(R.id.start0, R.id.start1, R.id.start2, R.id.start3, R.id.start4)
    private val jams = listOf(R.id.jam0, R.id.jam1, R.id.jam2, R.id.jam3, R.id.jam4)
    private val glyphs = listOf(R.id.glyph0, R.id.glyph1, R.id.glyph2, R.id.glyph3, R.id.glyph4)

    fun today(c: Context, feed: WidgetFeed, now: Long): RemoteViews {
        val v = base(c, feed, R.layout.widget_today, feed.color("surface"))
        val day = feed.today(now) ?: return v
        val ink = feed.color("ink")
        val ink2 = feed.color("ink2")
        v.setTextViewText(R.id.day, feed.digits(day.label))
        v.setTextColor(R.id.day, ink)
        v.setTextViewText(R.id.hijri, feed.digits(day.hijri))
        v.setTextColor(R.id.hijri, ink2)
        WidgetUpdater.hidden(v, R.id.hijri, !feed.showHijri)
        v.setTextViewText(R.id.city, feed.place)
        v.setTextColor(R.id.city, ink2)
        val glyphPx = dp(c, 20f)
        day.prayers.forEachIndexed { i, p ->
            val status = feed.status(c, p, now)
            val isNow = status == "now" || (now >= p.start && now < p.end)
            val fg = if (isNow) feed.color("onSignal") else ink
            val sub = if (isNow) feed.color("onSignal") else ink2
            tint(v, cols[i], if (isNow) feed.color("signal") else 0)
            v.setTextViewText(names[i], if (feed.urduNames) p.name else p.nameEn)
            if (!feed.urduNames) {
                v.setTextViewTextSize(names[i], android.util.TypedValue.COMPLEX_UNIT_SP, 13f)
            }
            v.setTextColor(names[i], fg)
            v.setTextViewText(starts[i], feed.digits(p.startLabel))
            v.setTextColor(starts[i], sub)
            v.setTextViewText(jams[i], feed.digits(p.jamaatLabel))
            v.setTextColor(jams[i], fg)
            v.setImageViewBitmap(glyphs[i], WidgetGlyphs.glyph(feed, status, glyphPx))
            v.setContentDescription(cols[i], "${p.nameEn}, ${p.startLabel}, ${p.jamaatFull}, ${statusWord(feed, status)}")
        }
        return v
    }

    fun countdown(c: Context, feed: WidgetFeed, now: Long): RemoteViews {
        val v = base(c, feed, R.layout.widget_countdown, feed.color("surface"))
        val ink = feed.color("ink")
        val t = feed.target(now) ?: return v
        val (p, hasJamaat) = t
        val at = if (hasJamaat) p.jamaat!! else p.start
        val left = at - now
        v.setTextViewText(R.id.name, if (feed.urduNames) p.name else p.nameEn)
        v.setTextColor(R.id.name, ink)
        v.setTextViewText(R.id.mins, feed.duration(left))
        v.setTextColor(R.id.mins, ink)
        v.setTextViewText(R.id.to, if (hasJamaat) feed.s("toJamaat") else p.toStart)
        v.setTextColor(R.id.to, feed.color("ink2"))
        // The ring empties over the last hour.
        val fraction = (left / 3_600_000f).coerceIn(0f, 1f)
        v.setImageViewBitmap(R.id.ring, WidgetGlyphs.ring(feed, fraction, dp(c, 150f)))
        return v
    }

    fun tracker(c: Context, feed: WidgetFeed, now: Long): RemoteViews {
        val v = base(c, feed, R.layout.widget_tracker, feed.color("surface"))
        val day = feed.today(now) ?: return v
        val ink = feed.color("ink")
        val statuses = day.prayers.map { feed.status(c, it, now) }
        val done = statuses.count { it in setOf("jamaat", "ontime", "late", "madeup") }
        v.setTextViewText(R.id.label, feed.s("today"))
        v.setTextColor(R.id.label, feed.color("ink2"))
        v.setTextViewText(R.id.count, feed.digits(feed.s("ofFive").replace("{n}", done.toString())))
        v.setTextColor(R.id.count, ink)
        val px = dp(c, 22f)
        statuses.forEachIndexed { i, s ->
            v.setImageViewBitmap(glyphs[i], WidgetGlyphs.glyph(feed, s, px))
            v.setContentDescription(glyphs[i], "${day.prayers[i].nameEn}: ${statusWord(feed, s)}")
        }
        val target = feed.markTarget(c, now)
        val anyStarted = day.prayers.any { it.start <= now }
        if (target == null && !anyStarted) {
            // Nothing to mark yet: say when the first prayer starts.
            val next = feed.nextStart(now)
            v.setTextViewText(R.id.button, feed.digits(next?.let { "${if (feed.rtl) it.name else it.nameEn} · ${it.startLabel}" } ?: ""))
            v.setTextColor(R.id.button, feed.color("ink2"))
            v.setOnClickPendingIntent(R.id.button, openToday(c))
        } else if (target == null) {
            v.setTextViewText(R.id.button, feed.s("allMarked"))
            v.setTextColor(R.id.button, feed.color("ink2"))
            v.setOnClickPendingIntent(R.id.button, openToday(c))
        } else {
            v.setTextViewText(R.id.button, target.markLabel)
            v.setTextColor(R.id.button, feed.color("btnInk"))
            v.setOnClickPendingIntent(R.id.button, markClock(c))
        }
        tint(v, R.id.button, feed.color("btnBg"))
        return v
    }
}
