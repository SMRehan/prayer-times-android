package app.prayertimes

import android.content.Context
import android.graphics.Color
import org.json.JSONObject
import java.io.File

/** One prayer in the widget feed (lib/features/widgets/widget_feed.dart). */
data class WPrayer(
    val key: String,
    val name: String,
    val nameEn: String,
    val start: Long,
    val end: Long,
    val lateAt: Long,
    val jamaat: Long?,
    val startLabel: String,
    val jamaatLabel: String,
    val jamaatFull: String,
    val startFull: String,
    val silentFrom: Long?,
    val silentLabel: String,
    val mark: String?,
    val markLabel: String,
    val toStart: String,
    val endLabel: String = "",
    val preferred: Long? = null,
    val startAt: String = "",
    val jamaatAt: String = "",
    val prefAt: String = "",
    val endAt: String = "",
    /** Ending soon's time, and where the periods turn: light green (warn), yellow (prefEnd), red (soon). */
    val soonAt: String = "",
    val warn: Long = 0,
    val prefEnd: Long = 0,
    val soon: Long = 0,
    /** Today's strip for this prayer (alert_plan.dart `stripData`). */
    val strip: JSONObject? = null,
)

/** What Smart countdown counts to: [kind] is start, jamaat, pref, soon or end, at [at], since [from]. */
data class WMoment(val prayer: WPrayer, val kind: String, val at: Long, val from: Long)

data class WDay(
    val date: String,
    val dayStart: Long,
    val label: String,
    val hijri: String,
    val prayers: List<WPrayer>,
    /** "New date at Maghrib": sunset, and the Hijri date from then (empty when the setting is off). */
    val sunset: Long = 0,
    val hijriAfterSunset: String = "",
) {
    fun hijriAt(now: Long): String = if (sunset > 0 && now >= sunset && hijriAfterSunset.isNotEmpty()) hijriAfterSunset else hijri
}

/**
 * The widgets' data, written by Dart with the alert plan. Everything that
 * depends on the clock (which prayer is now, minutes left) is worked out
 * here from the current time, so widgets stay right between rebuilds.
 */
class WidgetFeed(val json: JSONObject) {
    companion object {
        private fun file(c: Context) = File(c.filesDir, "widget_feed.json")

        @Synchronized
        fun save(c: Context, text: String) {
            val tmp = File(c.filesDir, "widget_feed.json.tmp")
            tmp.writeText(text)
            tmp.renameTo(file(c))
        }

        fun load(c: Context): WidgetFeed? {
            val f = file(c)
            if (!f.exists()) return null
            return runCatching { WidgetFeed(JSONObject(f.readText())) }.getOrNull()
        }
    }

    val place: String = json.optString("place")
    val rtl = json.optBoolean("rtl")
    val urduNames = json.optBoolean("urduNames", true)
    val urduDigits = json.optBoolean("urduDigits")
    val showHijri = json.optBoolean("showHijri", true)
    val alwaysOn = json.optBoolean("alwaysOn", true)
    val builtAt: Long = json.optLong("builtAt")
    val followsSystem: Boolean = json.optBoolean("followsSystem")
    private val colors = json.optJSONObject("colors") ?: JSONObject()
    private val strings = json.optJSONObject("strings") ?: JSONObject()

    fun color(name: String, fallback: Int = Color.BLACK): Int =
        runCatching { Color.parseColor(colors.optString(name)) }.getOrDefault(fallback)

    val surfaceAlpha: Int get() = (colors.optDouble("surfaceAlpha", 1.0) * 255).toInt().coerceIn(0, 255)

    fun s(name: String): String = strings.optString(name)

    val days: List<WDay> by lazy {
        val arr = json.optJSONArray("days") ?: return@lazy emptyList()
        (0 until arr.length()).map { i ->
            val d = arr.getJSONObject(i)
            val ps = d.getJSONArray("prayers")
            WDay(
                date = d.optString("date"),
                dayStart = d.optLong("dayStart"),
                label = d.optString("label"),
                hijri = d.optString("hijri"),
                sunset = d.optLong("sunset"),
                hijriAfterSunset = d.optString("hijriAfterSunset"),
                prayers = (0 until ps.length()).map { j ->
                    val p = ps.getJSONObject(j)
                    fun ms(k: String): Long? = if (p.isNull(k)) null else p.optLong(k)
                    WPrayer(
                        key = p.optString("key"),
                        name = p.optString("name"),
                        nameEn = p.optString("nameEn"),
                        start = p.optLong("start"),
                        end = p.optLong("end"),
                        lateAt = p.optLong("lateAt"),
                        jamaat = ms("jamaat"),
                        startLabel = p.optString("startLabel"),
                        jamaatLabel = p.optString("jamaatLabel"),
                        jamaatFull = p.optString("jamaatFull"),
                        startFull = p.optString("startFull"),
                        silentFrom = ms("silentFrom"),
                        silentLabel = p.optString("silentLabel"),
                        mark = if (p.isNull("mark")) null else p.optString("mark").ifEmpty { null },
                        markLabel = p.optString("markLabel"),
                        toStart = p.optString("toStart"),
                        endLabel = p.optString("endLabel"),
                        preferred = ms("preferred"),
                        startAt = p.optString("startAt"),
                        jamaatAt = p.optString("jamaatAt"),
                        prefAt = p.optString("prefAt"),
                        endAt = p.optString("endAt"),
                        soonAt = p.optString("soonAt"),
                        warn = p.optLong("warn"),
                        prefEnd = p.optLong("prefEnd"),
                        soon = p.optLong("soon"),
                        strip = p.optJSONObject("strip"),
                    )
                },
            )
        }
    }

    val all: List<WPrayer> get() = days.flatMap { it.prayers }

    /**
     * The day whose midnight has passed most recently. Null once the feed has run out (past the end of its
     * last day): the widgets then say so instead of showing an old day as if it were today.
     */
    fun today(now: Long): WDay? {
        val d = days.lastOrNull { it.dayStart <= now } ?: return days.firstOrNull()
        val next = days.getOrNull(days.indexOf(d) + 1)?.dayStart ?: (d.dayStart + 25 * 3_600_000L)
        return if (now >= next) null else d
    }

    /** The next prayers after [key], for the expanded notification's table (at most four). */
    fun restOfDay(key: String, now: Long): List<WPrayer> =
        all.dropWhile { it.key != key }.drop(1).filter { it.start <= now + 24 * 3_600_000L }.take(4)

    /** The notification's table: [key]'s prayer first, then three after it (four rows is what the height allows). */
    fun dayFrom(key: String): List<WPrayer> = all.dropWhile { it.key != key }.take(4)

    fun current(now: Long): WPrayer? = all.firstOrNull { now >= it.start && now < it.end }

    /**
     * The prayer's mark. One made here (widget, notification, watch, automation) since Dart last rebuilt
     * the feed is newer than the feed's, so it wins; "none" is one taken back here.
     */
    fun markOf(c: Context, p: WPrayer): String? = when (val local = AlertStore.localMark(c, p.key)) {
        null -> p.mark
        "none" -> null
        else -> local
    }

    /**
     * What Next and Countdown show: the next jamaat still ahead (in the
     * current prayer or a later one); with no jamaat set, the next start.
     */
    fun target(now: Long): Pair<WPrayer, Boolean>? {
        val withJamaat = all.firstOrNull { it.end > now && it.jamaat != null && it.jamaat > now }
        if (withJamaat != null) return withJamaat to true
        return all.firstOrNull { it.start > now }?.let { it to false }
    }

    /**
     * Smart countdown (like the Raycast menu bar and the watch's complication): the prayer Today shows
     * (the current one until it is marked, then the next), counting to its next moment: the start, the
     * jamaat, the preferred end, the end.
     */
    fun smart(c: Context, now: Long): WMoment? {
        val p = current(now)?.takeIf { markOf(c, it) == null } ?: all.firstOrNull { it.start > now } ?: return null
        val jam = p.jamaat?.takeIf { it > p.start && it < p.end }
        // The school's earlier preferred end is a moment of its own; Ending soon too, where red begins there.
        val pref = p.prefEnd.takeIf { p.prefAt.isNotEmpty() && it > p.start && it < p.end }
        return when {
            now < p.start -> WMoment(p, "start", p.start, all.lastOrNull { it.end <= p.start }?.end?.coerceAtMost(p.start - 60_000) ?: (p.start - 3_600_000))
            jam != null && now < jam -> WMoment(p, "jamaat", jam, p.start)
            pref != null && now < pref -> WMoment(p, "pref", pref, jam ?: p.start)
            p.soon > p.start && p.soon < p.end && now < p.soon -> WMoment(p, "soon", p.soon, pref ?: jam ?: p.start)
            else -> WMoment(p, "end", p.end, p.soon.takeIf { it > p.start && it < p.end } ?: pref ?: jam ?: p.start)
        }
    }

    /** The period [now] is in for [p]: dark, light, yellow or red (the first before the start). */
    fun period(p: WPrayer, now: Long): String = when {
        p.soon == 0L -> "dark"
        p.soon < p.end && now >= p.soon -> "red"
        now >= p.prefEnd && p.prefEnd > p.start -> "yellow"
        now >= p.warn -> "light"
        else -> "dark"
    }

    /** Whether the app's theme is dark (what the notifications are drawn for). */
    val isDark: Boolean get() = colors.optBoolean("isDark")

    /** The period's colour for a dark or a light background: the theme set that reads on it. */
    fun periodColor(period: String, onDark: Boolean = isDark): Int {
        val name = when (period) {
            "light" -> "periodLight"
            "yellow" -> "periodYellow"
            "red" -> "periodRed"
            else -> "periodDark"
        }
        return color(name + if (onDark) "OnDark" else "OnLight", Color.GRAY)
    }

    /** The text on a block, pill or chip in a period colour. */
    fun onPeriod(onDark: Boolean = isDark): Int = color(if (onDark) "onPeriodOnDark" else "onPeriodOnLight", Color.BLACK)

    /** "7 min" or "1 h 5 min", in the feed's digits. */
    fun duration(ms: Long): String {
        val total = ((ms + 59_999) / 60_000).coerceAtLeast(0)
        val text = if (total < 60) {
            s("minutes").replace("{minutes}", total.toString())
        } else {
            s("hoursMinutes").replace("{hours}", (total / 60).toString()).replace("{minutes}", (total % 60).toString())
        }
        return digits(text)
    }

    fun digits(text: String): String =
        if (!urduDigits) text else text.map { ch -> if (ch in '0'..'9') '۰' + (ch - '0') else ch }.joinToString("")

    /** Status of a prayer at [now] for glyphs: a mark, or now / later / unmarked. */
    fun status(c: Context, p: WPrayer, now: Long): String = markOf(c, p) ?: when {
        now < p.start -> "later"
        now < p.end -> "now"
        else -> "unmarked"
    }

    /**
     * The prayer the Mark button marks: the current one if unmarked (last
     * night's Isha counts until Fajr), else the latest unmarked one today.
     */
    fun markTarget(c: Context, now: Long): WPrayer? {
        current(now)?.let { if (markOf(c, it) == null) return it }
        val day = today(now) ?: return null
        return day.prayers.filter { it.start <= now }.lastOrNull { markOf(c, it) == null }
    }

    /** Before anything today has started: the next prayer, for the button's label. */
    fun nextStart(now: Long): WPrayer? = all.firstOrNull { it.start > now }

    /** Raycast's clock rule for a mark with no choice: on time, late, made up. */
    fun clockStatus(p: WPrayer, now: Long): String = when {
        now < p.lateAt -> "ontime"
        now < p.end -> "late"
        else -> "madeup"
    }

    /**
     * Every time a widget's content changes, after [now]: starts, ends, jamaats, silent windows, where the
     * period colour turns (light green, yellow, red), midnight and, with "new date at Maghrib", sunset.
     */
    fun nextBoundary(now: Long): Long? =
        (all.flatMap { p ->
            listOfNotNull(p.start, p.end, p.jamaat, p.silentFrom) +
                listOf(p.warn, p.prefEnd, p.soon).filter { it > p.start && it < p.end }
        } + days.map { it.dayStart } + days.map { it.sunset }.filter { it > 0 })
            .filter { it > now }
            .minOrNull()
}
