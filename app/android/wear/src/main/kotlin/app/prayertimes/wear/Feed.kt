package app.prayertimes.wear

import org.json.JSONObject

/** One prayer from the phone's feed (lib/features/widgets/widget_feed.dart). */
data class Prayer(
    val key: String,
    val name: String,
    val nameEn: String,
    val start: Long,
    val end: Long,
    val lateAt: Long,
    val jamaat: Long?,
    val startLabel: String,
    val prefLabel: String,
    val jamaatLabel: String,
    val silentFrom: Long?,
    val silentFromLabel: String,
    /** The school's earlier preferred end, if it has one. */
    val preferred: Long? = null,
    val silentTo: Long? = null,
    val mark: String?,
    /** "to Asr", for a countdown to the start. */
    val toStart: String,
)

data class Day(val date: String, val dayStart: Long, val label: String, val hijri: String, val prayers: List<Prayer>)

data class WeekDay(val letter: String, val statuses: List<String>, val today: Boolean)

data class Owed(val key: String, val name: String, val label: String)

/** One month of the Hijri page: [first] is the Gregorian date of the 1st (ISO); [today] is 0 when today is not in it. */
data class HijriPage(val title: String, val abbr: String, val sub: String, val first: String, val lead: Int, val length: Int, val today: Int)

data class HijriMonth(val title: String, val sub: String, val lead: Int, val length: Int, val today: Int, val letters: List<String>)

/**
 * The phone's feed, read on the watch. "Now", the countdown and the next
 * prayer come from the clock here, so the watch stays right between
 * updates from the phone. [localMarks] are marks made on the watch that
 * the phone hasn't confirmed yet.
 */
class Feed(json: JSONObject, private val localMarks: Map<String, String> = emptyMap()) {
    val builtAt = json.optLong("builtAt")
    val place: String = json.optString("place")
    val urduDigits = json.optBoolean("urduDigits")
    private val clock24 = json.optBoolean("clock24")

    /** "03:55 PM" or "15:55", as the phone writes times (two-digit hours). */
    fun label24(at: Long): String {
        val t = java.time.Instant.ofEpochMilli(at).atZone(java.time.ZoneId.systemDefault())
        val text = if (clock24) "%02d:%02d".format(t.hour, t.minute)
        else "%02d:%02d %s".format(if (t.hour % 12 == 0) 12 else t.hour % 12, t.minute, if (t.hour < 12) "AM" else "PM")
        return digits(text)
    }
    private val strings = json.optJSONObject("strings") ?: JSONObject()
    private val watch = json.optJSONObject("watch") ?: JSONObject()

    /** The phone's interface is Urdu: Arabic-script names in Nastaliq; else in Naskh, keeping Arabic letter shapes. */
    val urduUi: Boolean = json.optBoolean("rtl").also { W.nastaliqNames = it }
    private val wStrings = watch.optJSONObject("strings") ?: JSONObject()

    /** The phone's palette for the theme in use; the watch follows it (see [W.apply]). */
    val colors: JSONObject? = json.optJSONObject("colors")
    init {
        W.apply(colors)
    }

    fun s(name: String): String = wStrings.optString(name).ifEmpty { strings.optString(name) }

    val days: List<Day> = json.optJSONArray("days")?.let { arr ->
        (0 until arr.length()).map { i ->
            val d = arr.getJSONObject(i)
            val ps = d.getJSONArray("prayers")
            Day(
                date = d.optString("date"),
                dayStart = d.optLong("dayStart"),
                // The watch's words are English whatever the phone's language.
                label = watch.optJSONObject("dayLabels")?.optString(d.optString("date"))?.ifEmpty { null } ?: d.optString("label"),
                hijri = watch.optJSONObject("dayHijri")?.optString(d.optString("date"))?.ifEmpty { null } ?: d.optString("hijri"),
                prayers = (0 until ps.length()).map { j ->
                    val p = ps.getJSONObject(j)
                    fun ms(k: String): Long? = if (p.isNull(k)) null else p.optLong(k)
                    Prayer(
                        key = p.optString("key"),
                        name = p.optString("name"),
                        nameEn = p.optString("nameEn"),
                        start = p.optLong("start"),
                        end = p.optLong("end"),
                        lateAt = p.optLong("lateAt"),
                        jamaat = ms("jamaat"),
                        startLabel = p.optString("startLabel"),
                        prefLabel = p.optString("prefLabel"),
                        jamaatLabel = p.optString("jamaatLabel"),
                        silentFrom = ms("silentFrom"),
                        silentFromLabel = p.optString("silentLabel").substringAfterLast(' '),
                        preferred = ms("preferred"),
                        silentTo = ms("silentTo"),
                        mark = if (p.isNull("mark")) null else p.optString("mark").ifEmpty { null },
                        toStart = p.optString("toStart"),
                    )
                },
            )
        }
    } ?: emptyList()

    val week: List<WeekDay> = watch.optJSONArray("week")?.let { arr ->
        (0 until arr.length()).map { i ->
            val o = arr.getJSONObject(i)
            val st = o.getJSONArray("statuses")
            WeekDay(o.optString("letter"), (0 until st.length()).map { st.optString(it) }, o.optBoolean("today"))
        }
    } ?: emptyList()

    val weekSummary: String = watch.optString("weekSummary")

    val owed: List<Owed> = watch.optJSONArray("owed")?.let { arr ->
        (0 until arr.length()).map { i ->
            val o = arr.getJSONObject(i)
            Owed(o.optString("key"), o.optString("name"), o.optString("label"))
        }
    }?.filter { localMarks[it.key] == null } ?: emptyList()

    val qiblaBearing: Double = watch.optJSONObject("qibla")?.optDouble("bearing", 0.0) ?: 0.0
    val qiblaKm: Int = watch.optJSONObject("qibla")?.optInt("km") ?: 0
    val lat: Double = watch.optJSONObject("qibla")?.optDouble("lat", 0.0) ?: 0.0
    val lon: Double = watch.optJSONObject("qibla")?.optDouble("lon", 0.0) ?: 0.0

    /** Last month, this month and next (the middle one is current). */
    val hijriPages: List<HijriPage> = watch.optJSONArray("hijriMonths")?.let { arr ->
        (0 until arr.length()).map { i ->
            val o = arr.getJSONObject(i)
            HijriPage(o.optString("title"), o.optString("abbr"), o.optString("sub"), o.optString("first"), o.optInt("lead"), o.optInt("length"), o.optInt("today"))
        }
    } ?: emptyList()

    val hijriMonth: HijriMonth? = watch.optJSONObject("hijriMonth")?.let { o ->
        val l = o.optJSONArray("letters")
        HijriMonth(
            o.optString("title"), o.optString("sub"), o.optInt("lead"), o.optInt("length"), o.optInt("today"),
            (0 until (l?.length() ?: 0)).map { l!!.optString(it) },
        )
    }

    private val all get() = days.flatMap { it.prayers }

    fun markOf(p: Prayer): String? = localMarks[p.key]?.takeIf { it != "none" } ?: if (localMarks[p.key] == "none") null else p.mark

    /** True when the mark on [p] was made here and the phone hasn't confirmed it. */
    fun pending(p: Prayer): Boolean = localMarks.containsKey(p.key) && p.mark != localMarks[p.key]

    fun today(now: Long): Day? = days.lastOrNull { it.dayStart <= now } ?: days.firstOrNull()

    fun current(now: Long): Prayer? = all.firstOrNull { now >= it.start && now < it.end }

    /** The prayer the home screen leads with: the current one, else the next to start. */
    fun hero(now: Long): Prayer? = current(now) ?: all.firstOrNull { it.start > now }

    /** The two prayers after [p]. */
    fun after(p: Prayer, n: Int = 2): List<Prayer> = all.dropWhile { it.key != p.key }.drop(1).take(n)

    /** Status for a glyph: a mark, or now / later / unmarked. */
    fun status(p: Prayer, now: Long): String = markOf(p) ?: when {
        now < p.start -> "later"
        now < p.end -> "now"
        else -> "unmarked"
    }

    /** The prayer Prayed marks: current if unmarked, else the latest unmarked today. */
    fun markTarget(now: Long): Prayer? {
        current(now)?.let { if (markOf(it) == null) return it }
        return today(now)?.prayers?.filter { it.start <= now }?.lastOrNull { markOf(it) == null }
    }

    val vibrateAdhan: Boolean = watch.optJSONObject("prefs")?.optBoolean("vibrateAdhan") ?: false
    val tapBeforeJamaat: Boolean = watch.optJSONObject("prefs")?.optBoolean("tapBeforeJamaat") ?: false

    /** The Prayed button marks at once instead of asking (phone: Watch settings). */
    val oneTap: Boolean = watch.optJSONObject("prefs")?.optBoolean("oneTap", true) ?: true

    /** One-tap result: jamaat inside the silent window, else on time, late after the late time, made up once over. */
    fun decide(p: Prayer, now: Long): String = when {
        now >= p.end -> "madeup"
        p.silentFrom != null && now >= p.silentFrom && (p.jamaat == null || now < p.end) -> "jamaat"
        now >= p.lateAt -> "late"
        else -> "ontime"
    }

    /** The choices the phone's sheet offers (lib/core/tracker/mark_rules.dart). */
    fun choices(p: Prayer, now: Long): List<String> {
        if (now < p.start) return emptyList()
        val ended = now >= p.end
        val jamaatOpen = p.jamaat == null || now >= p.jamaat
        return buildList {
            if (jamaatOpen) add("jamaat")
            add("ontime")
            add("late")
            if (ended) add("madeup")
            if (ended) add("missed")
        }
    }

    fun minutes(ms: Long): String {
        val total = ((ms + 59_999) / 60_000).coerceAtLeast(0)
        val t = if (total < 60) strings.optString("minutes").replace("{minutes}", "$total")
        else strings.optString("hoursMinutes").replace("{hours}", "${total / 60}").replace("{minutes}", "${total % 60}")
        return digits(t)
    }

    fun digits(t: String): String = if (!urduDigits) t else t.map { if (it in '0'..'9') '۰' + (it - '0') else it }.joinToString("")

    fun label(status: String): String = when (status) {
        "jamaat" -> s("withJamaat")
        "ontime" -> s("onTime")
        "late" -> s("late")
        "madeup" -> s("madeUp")
        // An ended prayer with no mark reads as missed, as on the phone and in Raycast.
        "missed", "unmarked" -> s("missed")
        "none" -> s("unmark")
        else -> status
    }

    fun doneCount(now: Long): Int = today(now)?.prayers?.count { markOf(it) in setOf("jamaat", "ontime", "late", "madeup") } ?: 0
}
