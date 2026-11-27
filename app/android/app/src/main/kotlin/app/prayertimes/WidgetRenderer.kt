package app.prayertimes

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.util.TypedValue
import android.view.View
import android.view.ViewGroup
import android.widget.RemoteViews
import android.widget.TextView

/** A widget's size on the home screen, in dp. */
data class WSize(val w: Float, val h: Float)

/**
 * Builds each widget's RemoteViews from the feed at a moment, for one widget's size. Text follows the
 * widget: the width sets how big things can be, every line is measured as a TextView lays it out and
 * shrunk to the room it has, and the height caps the lot. Lines that can't fit at a readable size are
 * dropped or shortened, least needed first.
 */
object WidgetRenderer {
    /** Each layout's size before the launcher reports one (its default cells on a phone). */
    val design = mapOf(
        R.layout.widget_next to WSize(300f, 72f),
        R.layout.widget_today to WSize(300f, 150f),
        R.layout.widget_countdown to WSize(150f, 150f),
        R.layout.widget_tracker to WSize(150f, 150f),
        R.layout.widget_smart to WSize(220f, 150f),
    )

    /** Below this a line is too small to read: it is shortened or dropped instead. */
    private const val READABLE = 7.5f

    private val faces = HashMap<Int, Typeface>()
    private var probe: TextView? = null

    private fun face(c: Context, font: Int): Typeface =
        faces.getOrPut(font) { runCatching { c.resources.getFont(font) }.getOrDefault(Typeface.DEFAULT) }

    /**
     * [text]'s width and height in dp at [size] dp in [font], laid out by a real TextView as the launcher
     * will (fallback fonts for Urdu digits and Latin in Nastaliq, line spacing, font padding). Raw font
     * metrics come out several dp short, which is enough to cut a line.
     */
    private fun measure(c: Context, text: CharSequence, font: Int, size: Float, pad: Boolean = true): Pair<Float, Float> {
        // Layout params: a TextView without them throws when its text changes after a layout.
        val tv = probe ?: TextView(c.applicationContext).also {
            it.layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT)
            probe = it
        }
        val d = c.resources.displayMetrics.density
        tv.typeface = face(c, font)
        tv.setTextSize(TypedValue.COMPLEX_UNIT_DIP, size)
        tv.includeFontPadding = pad
        tv.isSingleLine = true
        tv.text = if (text.isEmpty()) " " else text
        val any = View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED)
        tv.measure(any, any)
        return tv.measuredWidth / d to tv.measuredHeight / d
    }

    private fun widthOf(c: Context, text: CharSequence, font: Int, size: Float) = measure(c, text, font, size).first

    private fun heightOf(c: Context, text: CharSequence, font: Int, size: Float, pad: Boolean = true) = measure(c, text, font, size, pad).second

    /** The largest size up to [want] at which [text] fits [avail] dp, but not below [floor] (it ellipsizes there). */
    private fun fit(c: Context, text: CharSequence, font: Int, want: Float, avail: Float, floor: Float = 8f): Float {
        if (text.isEmpty() || avail <= 0f) return want
        var size = want
        repeat(4) {
            val w = widthOf(c, text, font, size)
            if (w <= avail - 3f) return size
            size = maxOf(floor, size * (avail - 3f) / w * 0.97f)
            if (size == floor) return floor
        }
        return size
    }

    /** Whether [text] fits [avail] dp at [want] dp or less without going below [min]. */
    private fun fits(c: Context, text: CharSequence, font: Int, want: Float, avail: Float, min: Float) =
        fit(c, text, font, want, avail, min).let { it > min || widthOf(c, text, font, it) <= avail - 3f }

    /**
     * A prayer name as the widget shows it. Arabic names with the English interface get the system's
     * Arabic (Naskh) face: the layouts use Nastaliq, which gives Arabic letters their Urdu shapes.
     */
    private fun nameText(feed: WidgetFeed, p: WPrayer): CharSequence {
        if (!feed.urduNames) return p.nameEn
        if (feed.rtl) return p.name
        return android.text.SpannableString(p.name).apply {
            setSpan(android.text.style.TypefaceSpan("sans-serif"), 0, length, 0)
            setSpan(android.text.style.LocaleSpan(java.util.Locale("ar")), 0, length, 0)
        }
    }

    /** Shrinks [k] until [height] at that scale fits [avail] dp (a few rounds; text sizes don't scale exactly). */
    private fun solve(k0: Float, avail: Float, min: Float, height: (Float) -> Float): Float {
        var k = k0
        repeat(5) {
            val h = height(k)
            if (h <= avail || k <= min) return k.coerceAtLeast(min)
            k = (k * avail / h * 0.98f).coerceAtLeast(min)
        }
        return k
    }

    /** Sets [id]'s text size in dp (not sp: the widget's box doesn't grow with the font setting, so the fit decides). */
    private fun size(v: RemoteViews, id: Int, dp: Float) = v.setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_DIP, dp)

    /** Resizes a fixed-size view (Android 12+; before that it keeps its layout size). */
    private fun box(v: RemoteViews, id: Int, wDp: Float, hDp: Float) {
        if (android.os.Build.VERSION.SDK_INT >= 31) {
            v.setViewLayoutWidth(id, wDp, TypedValue.COMPLEX_UNIT_DIP)
            v.setViewLayoutHeight(id, hDp, TypedValue.COMPLEX_UNIT_DIP)
        }
    }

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

    private fun dp(c: Context, v: Float) = (v * c.resources.displayMetrics.density).toInt().coerceAtLeast(1)

    /** Card colour and see-through alpha, and the reading direction. */
    private fun base(c: Context, feed: WidgetFeed, layout: Int, card: Int): RemoteViews =
        RemoteViews(c.packageName, layout).apply {
            setInt(R.id.bg, "setColorFilter", card)
            setInt(R.id.bg, "setImageAlpha", feed.surfaceAlpha)
            setInt(R.id.root, "setLayoutDirection", if (feed.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR)
            setOnClickPendingIntent(R.id.root, openToday(c))
        }

    /** Today and Tracker once the feed has run out: the message in [textId], the rest hidden. */
    private fun staleCard(c: Context, v: RemoteViews, feed: WidgetFeed, textId: Int, hide: List<Int>, show: Int?, sz: WSize): RemoteViews {
        for (id in hide) WidgetUpdater.hidden(v, id, true)
        show?.let { WidgetUpdater.hidden(v, it, false) }
        WidgetUpdater.hidden(v, textId, false)
        return stale(c, v, feed, textId, feed.color("ink"), sz.w - 40f, sz.h - 16f)
    }

    /** The feed has run out (the app hasn't run for two weeks): say so instead of a blank card. */
    private fun stale(c: Context, v: RemoteViews, feed: WidgetFeed, id: Int, color: Int, avail: Float, height: Float): RemoteViews {
        val text = feed.s("stale")
        // Two lines when the height allows, else one smaller line.
        val two = fit(c, text, R.font.plex, 13f, avail * 1.8f, 8f)
        val lines = if (heightOf(c, text, R.font.plex, two) * 2 <= height) 2 else 1
        val size = if (lines == 2) two else minOf(fit(c, text, R.font.plex, 13f, avail, READABLE), 13f * height / heightOf(c, text, R.font.plex, 13f))
        v.setTextViewText(id, text)
        v.setTextColor(id, color)
        v.setInt(id, "setMaxLines", lines)
        size(v, id, size)
        return v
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

    fun next(c: Context, feed: WidgetFeed, now: Long, sz: WSize = design.getValue(R.layout.widget_next)): RemoteViews {
        val v = base(c, feed, R.layout.widget_next, feed.color("brand"))
        val ink = feed.color("onBrand")
        val ink2 = feed.color("onBrand2")
        val t = feed.target(now) ?: return stale(c, v, feed, R.id.title, ink, sz.w - 40f, sz.h - 8f)
        val (p, hasJamaat) = t
        val name = nameText(feed, p)
        val fullTitle = feed.digits(if (hasJamaat) p.jamaatFull else p.startFull)
        // Narrow: just the time ("01:30 PM"), and "In 2 h 5 min" without the masjid.
        val shortTitle = feed.digits(if (hasJamaat) p.jamaatAt else p.startAt)
        val left = feed.duration((if (hasJamaat) p.jamaat!! else p.start) - now)
        val fullSub = if (hasJamaat) feed.s("inAt").replace("{duration}", left) else feed.s("in").replace("{duration}", left)
        val shortSub = feed.s("in").replace("{duration}", left)
        val silentText = feed.digits(p.silentLabel)
        var silent = p.silentFrom != null && p.silentFrom > now && hasJamaat

        // The width sets the scale; each line then shrinks to its room, and the height caps the lot.
        val inner = sz.w - 40f
        val nameBase = if (feed.urduNames) 24f else 18f
        var title = fullTitle
        var sub = fullSub
        var nameSize = 0f
        var titleSize = 0f
        var subSize = 0f
        var silentSize = 0f
        fun layout(k: Float): Float {
            nameSize = fit(c, name, R.font.nastaliq, nameBase * k, inner * 0.32f, 9f)
            val nameW = widthOf(c, name, R.font.nastaliq, nameSize) + 16f
            silentSize = 12f * k
            val silentW = if (silent) widthOf(c, silentText, R.font.plex, silentSize) + 12f else 0f
            // Narrow: the silent note goes first, it is the least needed.
            if (silent && inner - nameW - silentW < 120f) silent = false
            val room = inner - nameW - (if (silent) silentW else 0f)
            title = if (fits(c, fullTitle, R.font.plex_semibold, 16f * k, room, 9f)) fullTitle else shortTitle
            sub = if (fits(c, fullSub, R.font.plex, 13f * k, room, 9f)) fullSub else shortSub
            titleSize = fit(c, title, R.font.plex_semibold, 16f * k, room)
            subSize = fit(c, sub, R.font.plex, 13f * k, room)
            return maxOf(heightOf(c, name, R.font.nastaliq, nameSize, pad = false),
                heightOf(c, title, R.font.plex_semibold, titleSize) + heightOf(c, sub, R.font.plex, subSize))
        }
        solve((sz.w / 230f).coerceIn(0.55f, 2.4f), sz.h - 8f, 0.5f, ::layout)

        v.setTextViewText(R.id.name, name)
        v.setTextColor(R.id.name, ink)
        size(v, R.id.name, nameSize)
        v.setTextViewText(R.id.title, title)
        v.setTextColor(R.id.title, ink)
        size(v, R.id.title, titleSize)
        v.setTextViewText(R.id.sub, sub)
        v.setTextColor(R.id.sub, ink2)
        size(v, R.id.sub, subSize)
        WidgetUpdater.hidden(v, R.id.silent, !silent)
        if (silent) {
            v.setTextViewText(R.id.silent, silentText)
            v.setTextColor(R.id.silent, ink2)
            size(v, R.id.silent, silentSize)
        }
        return v
    }

    private val cols = listOf(R.id.col0, R.id.col1, R.id.col2, R.id.col3, R.id.col4)
    private val names = listOf(R.id.name0, R.id.name1, R.id.name2, R.id.name3, R.id.name4)
    private val starts = listOf(R.id.start0, R.id.start1, R.id.start2, R.id.start3, R.id.start4)
    private val jams = listOf(R.id.jam0, R.id.jam1, R.id.jam2, R.id.jam3, R.id.jam4)
    private val glyphs = listOf(R.id.glyph0, R.id.glyph1, R.id.glyph2, R.id.glyph3, R.id.glyph4)

    fun today(c: Context, feed: WidgetFeed, now: Long, sz: WSize = design.getValue(R.layout.widget_today)): RemoteViews {
        val v = base(c, feed, R.layout.widget_today, feed.color("surface"))
        val day = feed.today(now) ?: return staleCard(c, v, feed, R.id.day, listOf(R.id.cols, R.id.hijri, R.id.city), R.id.header, sz)
        val ink = feed.color("ink")
        val ink2 = feed.color("ink2")

        // The date line: only when there is height to spare, sized by the width. The Hijri date keeps its
        // room; a long place name shrinks behind it and ellipsizes, and goes when there's no room at all.
        val showHeader = sz.h >= 110f
        val headSize = (12f * sz.w / 300f).coerceIn(10f, 15f)
        val dayText = feed.digits(day.label)
        val hijri = feed.digits(day.hijriAt(now))
        val headerH = if (showHeader) heightOf(c, dayText, R.font.plex_semibold, headSize) + 6f else 0f
        WidgetUpdater.hidden(v, R.id.header, !showHeader)
        val headInner = sz.w - 40f
        val dayW = widthOf(c, dayText, R.font.plex_semibold, headSize) + 12f
        var showHijri = feed.showHijri && sz.w >= 230f
        val hijriW = if (showHijri) widthOf(c, hijri, R.font.plex, headSize) else 0f
        if (showHijri && dayW + hijriW + 6f > headInner) showHijri = false
        val cityRoom = headInner - dayW - (if (showHijri) hijriW + 6f else 0f) - 8f
        v.setTextViewText(R.id.day, dayText)
        v.setTextColor(R.id.day, ink)
        size(v, R.id.day, headSize)
        v.setTextViewText(R.id.hijri, hijri)
        v.setTextColor(R.id.hijri, ink2)
        size(v, R.id.hijri, headSize)
        WidgetUpdater.hidden(v, R.id.hijri, !showHijri)
        v.setTextViewText(R.id.city, feed.place)
        v.setTextColor(R.id.city, ink2)
        size(v, R.id.city, headSize)
        WidgetUpdater.hidden(v, R.id.city, cityRoom < 40f)
        v.setInt(R.id.city, "setMaxWidth", dp(c, cityRoom.coerceAtLeast(40f)))

        // Columns: the width sets the scale; each line then shrinks to the column's width (the same size
        // across all five, so they line up), and the height caps the lot. Short: the glyphs go, then the
        // start times (when there are jamaat times to show instead).
        val nameBase = if (feed.urduNames) 16f else 13f
        val colH = sz.h - 24f - headerH
        val colText = (sz.w - 24f) / 5f - 6f
        val shown = day.prayers.map { nameText(feed, it) }
        val startTexts = day.prayers.map { feed.digits(it.startLabel) }
        val jamTexts = day.prayers.map { feed.digits(it.jamaatLabel) }
        val anyJamaat = jamTexts.any { it.isNotEmpty() }
        var nameSize = 0f
        var startSize = 0f
        var jamSize = 0f
        var showGlyphs = true
        var showStarts = true
        fun layout(k: Float): Float {
            nameSize = shown.minOf { fit(c, it, R.font.nastaliq, nameBase * k, colText, READABLE) }
            startSize = startTexts.minOf { fit(c, it, R.font.plex, 12f * k, colText, READABLE) }
            jamSize = jamTexts.filter { it.isNotEmpty() }.minOfOrNull { fit(c, it, R.font.plex_semibold, 15f * k, colText, READABLE) } ?: 15f * k
            return 8f + shown.maxOf { heightOf(c, it, R.font.nastaliq, nameSize) } +
                (if (showStarts) startTexts.maxOf { heightOf(c, it, R.font.plex, startSize) } else 0f) +
                (jamTexts.filter { it.isNotEmpty() }.maxOfOrNull { heightOf(c, it, R.font.plex_semibold, jamSize) } ?: 0f) +
                (if (showGlyphs) 24f * k else 0f)
        }
        val kw = (sz.w / 300f).coerceIn(0.6f, 2.2f)
        var k = solve(kw, colH, 0.5f, ::layout)
        if (k < 0.75f) {
            showGlyphs = false
            k = solve(kw, colH, 0.5f, ::layout)
        }
        if (k < 0.65f && anyJamaat) {
            showStarts = false
            k = solve(kw, colH, 0.5f, ::layout)
        }
        val glyphDp = (20f * k).coerceAtMost(colText)
        val glyphPx = dp(c, glyphDp)
        day.prayers.forEachIndexed { i, p ->
            val status = feed.status(c, p, now)
            val isNow = status == "now" || (now >= p.start && now < p.end)
            // The prayer on now takes its period's colour (dark green, light green, yellow, red).
            val surfaceDark = Color.luminance(feed.color("surface")) < 0.4f
            val fg = if (isNow) feed.onPeriod(surfaceDark) else ink
            val sub = if (isNow) feed.onPeriod(surfaceDark) else ink2
            tint(v, cols[i], if (isNow) feed.periodColor(feed.period(p, now), surfaceDark) else 0)
            v.setTextViewText(names[i], shown[i])
            size(v, names[i], nameSize)
            v.setTextColor(names[i], fg)
            v.setTextViewText(starts[i], startTexts[i])
            size(v, starts[i], startSize)
            v.setTextColor(starts[i], sub)
            WidgetUpdater.hidden(v, starts[i], !showStarts)
            v.setTextViewText(jams[i], jamTexts[i])
            size(v, jams[i], jamSize)
            v.setTextColor(jams[i], fg)
            WidgetUpdater.hidden(v, glyphs[i], !showGlyphs)
            if (showGlyphs) {
                box(v, glyphs[i], glyphDp, glyphDp)
                v.setImageViewBitmap(glyphs[i], WidgetGlyphs.glyph(feed, status, glyphPx))
            }
            v.setContentDescription(cols[i], "${p.nameEn}, ${p.startLabel}, ${p.jamaatFull}, ${statusWord(feed, status)}")
        }
        return v
    }

    fun countdown(c: Context, feed: WidgetFeed, now: Long, sz: WSize = design.getValue(R.layout.widget_countdown)): RemoteViews {
        val v = base(c, feed, R.layout.widget_countdown, feed.color("surface"))
        val ink = feed.color("ink")
        val t = feed.target(now) ?: return stale(c, v, feed, R.id.mins, ink, (minOf(sz.w, sz.h) - 20f) * 0.7f, (minOf(sz.w, sz.h) - 20f) * 0.7f).also {
            WidgetUpdater.hidden(v, R.id.name, true)
            WidgetUpdater.hidden(v, R.id.to, true)
        }
        val (p, hasJamaat) = t
        val at = if (hasJamaat) p.jamaat!! else p.start
        val left = at - now
        val name = nameText(feed, p)
        val mins = feed.duration(left)
        val to = if (hasJamaat) feed.s("toJamaat") else p.toStart
        // Everything sits inside the ring: its inner square is about 70% of the ring. A small ring keeps the
        // name and the minutes and drops "to jamaat".
        val ring = (minOf(sz.w, sz.h) - 20f).coerceAtLeast(40f)
        val inside = ring * 0.7f
        val full = ring >= 90f
        val nameBase = if (feed.urduNames) 17f else 15f
        var nameSize = 0f
        var minsSize = 0f
        var toSize = 0f
        fun layout(k: Float): Float {
            nameSize = fit(c, name, R.font.nastaliq, nameBase * k, inside * 0.9f, READABLE)
            minsSize = fit(c, mins, R.font.plex_semibold, 26f * k, inside, READABLE)
            toSize = fit(c, to, R.font.plex, 12f * k, inside * 0.9f, READABLE)
            return heightOf(c, name, R.font.nastaliq, nameSize, pad = false) + heightOf(c, mins, R.font.plex_semibold, minsSize) +
                (if (full) heightOf(c, to, R.font.plex, toSize) else 0f)
        }
        solve((ring / 130f).coerceIn(0.45f, 2.6f), inside, 0.4f, ::layout)
        v.setTextViewText(R.id.name, name)
        v.setTextColor(R.id.name, ink)
        size(v, R.id.name, nameSize)
        v.setTextViewText(R.id.mins, mins)
        // Once the prayer has started, the countdown takes the period's colour.
        v.setTextColor(R.id.mins, if (now >= p.start) feed.periodColor(feed.period(p, now), Color.luminance(feed.color("surface")) < 0.4f) else ink)
        size(v, R.id.mins, minsSize)
        v.setTextViewText(R.id.to, to)
        v.setTextColor(R.id.to, feed.color("ink2"))
        size(v, R.id.to, toSize)
        WidgetUpdater.hidden(v, R.id.to, !full || toSize < READABLE)
        // The ring empties over the last hour.
        val fraction = (left / 3_600_000f).coerceIn(0f, 1f)
        v.setImageViewBitmap(R.id.ring, WidgetGlyphs.ring(feed, fraction, dp(c, ring)))
        return v
    }

    fun tracker(c: Context, feed: WidgetFeed, now: Long, sz: WSize = design.getValue(R.layout.widget_tracker)): RemoteViews {
        val v = base(c, feed, R.layout.widget_tracker, feed.color("surface"))
        val day = feed.today(now) ?: return staleCard(c, v, feed, R.id.label, listOf(R.id.glyphs, R.id.button, R.id.count), null, sz)
        val ink = feed.color("ink")
        val statuses = day.prayers.map { feed.status(c, it, now) }
        val done = statuses.count { it in setOf("jamaat", "ontime", "late", "madeup") }
        val inner = sz.w - 32f
        val label = feed.s("today")
        val count = feed.digits(feed.s("ofFive").replace("{n}", done.toString()))
        val target = feed.markTarget(c, now)
        val anyStarted = day.prayers.any { it.start <= now }
        // Nothing to mark now: the next prayer and its start ("Asr · 15:44"); "All marked today" only once all
        // five are done.
        val next = feed.nextStart(now)
        val button: CharSequence = when {
            target != null -> target.markLabel
            done >= 5 || next == null -> feed.s("allMarked")
            // The name isolated, so an Arabic name doesn't turn the line around ("15:44 · عصر").
            else -> android.text.SpannableStringBuilder("\u2068").append(nameText(feed, next)).append("\u2069").append(feed.digits(" · ${next.startLabel}"))
        }
        // Short: the "Today" label goes first, then the row of glyphs (the count still says it).
        var showLabel = sz.h >= 130f
        var showGlyphs = true
        var labelSize = 0f
        var countSize = 0f
        var buttonSize = 0f
        var buttonLines = 1
        fun layout(k: Float): Float {
            labelSize = fit(c, label, R.font.plex, 12f * k, inner)
            countSize = fit(c, count, R.font.plex_semibold, 22f * k, inner)
            // A long "Mark … prayed" takes two lines rather than shrinking past reading size.
            val want = maxOf(14f * k, 10f)
            val one = fit(c, button, R.font.plex_semibold, want, inner - 16f, READABLE)
            buttonLines = if (one >= 10f) 1 else 2
            buttonSize = if (buttonLines == 1) one else fit(c, button, R.font.plex_semibold, want, (inner - 16f) * 1.5f, READABLE)
            val buttonH = maxOf((44f * k).coerceIn(40f, 72f), heightOf(c, button, R.font.plex_semibold, buttonSize) * buttonLines + 8f)
            return (if (showLabel) heightOf(c, label, R.font.plex, labelSize) else 0f) + heightOf(c, count, R.font.plex_semibold, countSize) +
                (if (showGlyphs) 22f * k else 0f) + buttonH
        }
        val kw = (inner / 118f).coerceIn(0.5f, 2.2f)
        var k = solve(kw, sz.h - 32f, 0.5f, ::layout)
        if (k < 0.8f) {
            showGlyphs = false
            k = solve(kw, sz.h - 32f, 0.5f, ::layout)
        }
        v.setTextViewText(R.id.label, label)
        v.setTextColor(R.id.label, feed.color("ink2"))
        size(v, R.id.label, labelSize)
        WidgetUpdater.hidden(v, R.id.label, !showLabel)
        v.setTextViewText(R.id.count, count)
        v.setTextColor(R.id.count, ink)
        size(v, R.id.count, countSize)
        WidgetUpdater.hidden(v, R.id.glyphs, !showGlyphs)
        if (showGlyphs) {
            val glyphDp = (22f * k).coerceAtMost(inner / 5.5f)
            val px = dp(c, glyphDp)
            statuses.forEachIndexed { i, s ->
                if (android.os.Build.VERSION.SDK_INT >= 31) v.setViewLayoutHeight(glyphs[i], glyphDp, TypedValue.COMPLEX_UNIT_DIP)
                v.setImageViewBitmap(glyphs[i], WidgetGlyphs.glyph(feed, s, px))
                v.setContentDescription(glyphs[i], "${day.prayers[i].nameEn}: ${statusWord(feed, s)}")
            }
        }
        if (target == null) {
            // Readable on the pale button (grey there falls short of AA contrast); it opens Today.
            v.setTextColor(R.id.button, feed.color("btnInk"))
            v.setOnClickPendingIntent(R.id.button, openToday(c))
        } else {
            v.setTextColor(R.id.button, feed.color("btnInk"))
            v.setOnClickPendingIntent(R.id.button, markClock(c))
        }
        v.setTextViewText(R.id.button, button)
        size(v, R.id.button, buttonSize)
        v.setInt(R.id.button, "setMaxLines", buttonLines)
        // The button keeps a 40 dp touch target, taller when there is room.
        v.setInt(R.id.button, "setMinHeight", dp(c, (44f * k).coerceIn(40f, 72f)))
        tint(v, R.id.button, feed.color("btnBg"))
        return v
    }

    /**
     * The moment's ring: a faint track with an arc in the moment's colour that fills as the moment comes
     * closer, and the masjid in the middle in the same colour (the app's own icon, as on the notification).
     */
    private fun momentRing(c: Context, color: Int, track: Int, fraction: Float, px: Int): android.graphics.Bitmap {
        val bmp = android.graphics.Bitmap.createBitmap(px, px, android.graphics.Bitmap.Config.ARGB_8888)
        val cv = android.graphics.Canvas(bmp)
        val w = px * 0.09f
        val r = android.graphics.RectF(w / 2, w / 2, px - w / 2, px - w / 2)
        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
            style = android.graphics.Paint.Style.STROKE
            strokeWidth = w
            strokeCap = android.graphics.Paint.Cap.ROUND
        }
        paint.color = Color.argb(70, Color.red(track), Color.green(track), Color.blue(track))
        cv.drawArc(r, 0f, 360f, false, paint)
        paint.color = color
        cv.drawArc(r, -90f, 360f * fraction.coerceIn(0.02f, 1f), false, paint)
        c.getDrawable(R.drawable.ic_stat_prayer)?.mutate()?.let { d ->
            d.setTint(color)
            val pad = (px * 0.26f).toInt()
            d.setBounds(pad, pad, px - pad, px - pad)
            d.draw(cv)
        }
        return bmp
    }

    fun smart(c: Context, feed: WidgetFeed, now: Long, sz: WSize = design.getValue(R.layout.widget_smart)): RemoteViews {
        val v = base(c, feed, R.layout.widget_smart, feed.color("brand"))
        // The smallest boxes get a slimmer frame.
        val padV = if (sz.h < 80f) 3f else 8f
        val padH = if (sz.w < 140f) 10f else 14f
        v.setViewPadding(R.id.content, dp(c, padH), dp(c, padV), dp(c, padH), dp(c, padV))
        val m = feed.smart(c, now) ?: return stale(c, v, feed, R.id.left, feed.color("onBrand"), sz.w - 2 * padH, sz.h - 2 * padV).also {
            WidgetUpdater.hidden(v, R.id.strip, true)
            WidgetUpdater.hidden(v, R.id.at, true)
            WidgetUpdater.hidden(v, R.id.name, true)
            WidgetUpdater.hidden(v, R.id.word, true)
            WidgetUpdater.hidden(v, R.id.ring, true)
        }
        val p = m.prayer
        val ink = feed.color("onBrand")
        val ink2 = feed.color("onBrand2")
        val name = nameText(feed, p)
        val word = when (m.kind) {
            "start" -> feed.s("smartStarts")
            "jamaat" -> feed.s("smartJamaat")
            "pref" -> feed.s("tgtPref")
            "soon" -> feed.s("tgtSoon")
            else -> feed.s("smartEnds")
        }
        val fullLeft = feed.duration(m.at - now)
        // "2h 16m" when "2 h 16 min" would have to shrink.
        val compactLeft = feed.digits(((m.at - now + 59_999) / 60_000).let { if (it < 60) "${it}m" else "${it / 60}h ${it % 60}m" })
        var leftText = fullLeft
        val atTime = when (m.kind) {
            "start" -> p.startAt
            "jamaat" -> p.jamaatAt
            "pref" -> p.prefAt
            // Ending soon is a setting, not a time: no clock time is printed for it.
            "soon" -> ""
            else -> p.endAt
        }
        val atText = if (atTime.isEmpty()) "" else feed.digits(feed.s("smartAt").replace("{time}", atTime))
        val strip = p.strip
        // The four moments of the prayer, labelled, with the coming one marked.
        val cells = buildList {
            if (p.startAt.isNotEmpty()) add(Triple("start", feed.s("timeStart"), p.startAt))
            if (p.jamaat != null && p.jamaatAt.isNotEmpty()) add(Triple("jamaat", feed.s("timeJamaat"), p.jamaatAt))
            if (p.prefAt.isNotEmpty()) add(Triple("pref", feed.s("timePref"), p.prefAt))
            if (p.endAt.isNotEmpty()) add(Triple("end", feed.s("timeEnd"), p.endAt))
        }

        // The width sets the scale; each line shrinks to its room and the height caps the lot. When that
        // makes the text too small, the strip goes first, then the time, then the moment's word.
        // The ring (with the masjid in it) takes the left of the row when there is room for it.
        // Even a small box keeps it: it carries the colour and the progress at a glance.
        val ringDp = (sz.w * 0.3f).coerceAtMost(64f).coerceAtMost((sz.h - 2 * padV) * 0.6f)
        val showRing = sz.w >= 110f && ringDp >= 28f
        val outer = sz.w - 2 * padH
        val inner = outer - (if (showRing) ringDp + 10f else 0f)
        val avail = sz.h - 2 * padV
        val nameBase = if (feed.urduNames) 20f else 16f
        var showStrip = strip != null
        var showAt = true
        // Each label and time must fit its quarter of the width at the smallest readable size.
        var showTimes = cells.size >= 3 && sz.h >= 70f && cells.all { (_, label, time) ->
            maxOf(widthOf(c, label, R.font.plex, READABLE), widthOf(c, feed.digits(time), R.font.plex, READABLE)) <= outer / cells.size - 3f
        }
        var timesSize = 0f
        var nameSize = 0f
        var wordSize = 0f
        var leftSize = 0f
        var atSize = 0f
        var atLine = atText
        fun layout(k: Float): Float {
            nameSize = fit(c, name, R.font.nastaliq, nameBase * k, inner * 0.55f, 8f)
            val nameW = widthOf(c, name, R.font.nastaliq, nameSize) + 8f
            // The word sits in a pill (20 dp of padding).
            wordSize = fit(c, word, R.font.plex_semibold, 13f * k, inner - nameW - 20f, 6f)
            leftText = if (fit(c, fullLeft, R.font.plex_semibold, 30f * k, inner, 9f) >= 30f * k * 0.85f) fullLeft else compactLeft
            leftSize = fit(c, leftText, R.font.plex_semibold, 30f * k, inner, 9f)
            // The time line runs the full width under the ring. With no room for the pill, the moment's word
            // goes in front of the time: "Jamaat at 18:55".
            val pillShown = wordSize >= READABLE
            atLine = when {
                atText.isEmpty() -> if (pillShown) "" else word
                pillShown -> atText
                else -> "$word $atText"
            }
            atSize = fit(c, atLine, R.font.plex, 13f * k, outer, READABLE)
            if (showTimes) {
                timesSize = cells.minOf { (_, label, time) ->
                    minOf(
                        fit(c, label, R.font.plex, 11f * k, outer / cells.size - 2f, READABLE),
                        fit(c, feed.digits(time), R.font.plex, 11f * k, outer / cells.size - 2f, READABLE),
                    )
                }
            }
            val rowH = maxOf(heightOf(c, name, R.font.nastaliq, nameSize, pad = false), heightOf(c, word, R.font.plex_semibold, wordSize) + 4f) +
                heightOf(c, leftText, R.font.plex_semibold, leftSize, pad = false)
            return maxOf(if (showRing) ringDp else 0f, rowH) +
                (if (showAt && atLine.isNotEmpty()) 2f + heightOf(c, atLine, R.font.plex, atSize) else 0f) + (if (showStrip) 8f + 16f * k else 0f) +
                (if (showTimes) 6f + 2f * heightOf(c, "Ag", R.font.plex, timesSize, pad = false) else 0f)
        }
        val kw = (outer / 220f).coerceIn(0.8f, 2.4f)
        var k = solve(kw, avail, 0.42f, ::layout)
        // In a short box the labelled times are worth more than the strip, so the strip goes first.
        if (k < kw * 0.8f && showStrip) {
            showStrip = false
            k = solve(kw, avail, 0.42f, ::layout)
        }
        if (k < kw * 0.6f && showTimes) {
            showTimes = false
            k = solve(kw, avail, 0.42f, ::layout)
        }
        if (k < kw * 0.6f) {
            showAt = false
            k = solve(kw, avail, 0.42f, ::layout)
        }
        // The sizes belong to the last size tried, which is not always the one kept.
        layout(k)
        val showWord = wordSize >= READABLE

        v.setTextViewText(R.id.name, name)
        v.setTextColor(R.id.name, ink)
        size(v, R.id.name, nameSize)
        v.setTextViewText(R.id.word, word)
        // The pill takes the moment's colour (start light green, jamaat green, preferred yellow, end red), with
        // dark or light text for contrast.
        // The pill takes the period's colour (dark green, light green, yellow, red), whatever it counts to.
        val cardDark = Color.luminance(feed.color("brand")) < 0.4f
        val pill = feed.periodColor(feed.period(p, now), cardDark)
        tint(v, R.id.word, pill)
        v.setTextColor(R.id.word, feed.onPeriod(cardDark))
        size(v, R.id.word, wordSize)
        WidgetUpdater.hidden(v, R.id.word, !showWord)
        v.setTextViewText(R.id.left, leftText)
        v.setTextColor(R.id.left, ink)
        size(v, R.id.left, leftSize)
        v.setTextViewText(R.id.at, atLine)
        v.setTextColor(R.id.at, ink2)
        size(v, R.id.at, atSize)
        WidgetUpdater.hidden(v, R.id.at, !showAt || atLine.isEmpty())
        WidgetUpdater.hidden(v, R.id.ring, !showRing)
        if (showRing) {
            // Fills as the moment comes closer, over the stretch since the one before it.
            val fraction = ((now - m.from).toFloat() / (m.at - m.from).coerceAtLeast(1)).coerceIn(0f, 1f)
            // The prayer's stretches around the ring, as on the watch; an old feed without the strip keeps the
            // countdown ring.
            val ringBmp = strip?.let { PhaseStripPainter.ring(c, it, now, feed, pill, dp(c, ringDp)) }
                ?: momentRing(c, pill, feed.color("onBrand2"), fraction, dp(c, ringDp))
            v.setImageViewBitmap(R.id.ring, ringBmp)
            box(v, R.id.ring, ringDp, ringDp)
        }
        v.setContentDescription(R.id.root, "$name, $word, $leftText, $atText")
        WidgetUpdater.hidden(v, R.id.strip, !showStrip)
        if (showStrip) {
            val hDp = 16f * k
            // Zoomed to the prayer (not the whole day or night), as in the notification.
            val zoomed = org.json.JSONObject(strip!!.toString()).apply {
                remove("spanFrom")
                remove("spanTo")
            }
            v.setImageViewBitmap(R.id.strip, PhaseStripPainter.bitmap(zoomed, now, feed, dp(c, outer), dp(c, hDp), background = false))
            box(v, R.id.strip, outer, hDp)
        }
        WidgetUpdater.hidden(v, R.id.times, !showTimes)
        if (showTimes) {
            val ids = intArrayOf(R.id.t1, R.id.t2, R.id.t3, R.id.t4, R.id.t5)
            // Each time under its own point on the strip, as on Today: before the start, Start and End first and
            // Jamaat and Pref. once there is room; after it, the coming moment first. A label that would touch
            // one already placed is left out, never moved.
            val from = if (now < p.start) now else p.start
            val span = (p.end - from).coerceAtLeast(1).toFloat()
            fun along(t: Long) = ((t - from) / span).coerceIn(0f, 1f)
            val inset = 16f * k * 0.23f
            val pointOf = mapOf("start" to p.start, "jamaat" to (p.jamaat ?: p.start), "pref" to p.prefEnd, "end" to p.end)
            val order = (if (now < p.start) listOf("start", "end", "jamaat", "pref") else listOf(m.kind, "start", "end", "jamaat", "pref")).distinct()
            val placed = mutableListOf<Pair<Triple<String, String, String>, Float>>()
            val lefts = mutableListOf<Pair<Float, Float>>()
            for (kind in order) {
                val cell = cells.firstOrNull { it.first == kind } ?: continue
                val w = 4f + maxOf(widthOf(c, cell.second, R.font.plex, timesSize), widthOf(c, feed.digits(cell.third), R.font.plex_semibold, timesSize))
                val x = inset + along(pointOf.getValue(kind)) * (outer - 2 * inset)
                val left = (x - w / 2).coerceIn(0f, (outer - w).coerceAtLeast(0f))
                if (lefts.any { (l, lw) -> left < l + lw + 2f && l < left + w + 2f }) continue
                lefts += left to w
                placed += cell to left
            }
            ids.forEachIndexed { i, id -> WidgetUpdater.hidden(v, id, i >= placed.size) }
            placed.forEachIndexed { i, (cell, left) ->
                val (kind, label, time) = cell
                val id = ids[i]
                v.setViewPadding(id, dp(c, left), 0, 0, 0)
                val coming = kind == m.kind
                val text = android.text.SpannableStringBuilder()
                text.append(label)
                text.setSpan(android.text.style.ForegroundColorSpan(ink2), 0, text.length, 0)
                text.append('\n')
                val from = text.length
                text.append(feed.digits(time))
                text.setSpan(android.text.style.ForegroundColorSpan(ink), from, text.length, 0)
                if (coming) text.setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, text.length, 0)
                v.setTextViewText(id, text)
                size(v, id, timesSize)
            }
        }
        return v
    }
}
