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
    /** The phone's own times for the periods (ms): the heads-up before the preferred end, the preferred end, Ending soon (= the end when yellow runs to the end). Null from an older phone app. */
    val warn: Long? = null,
    val prefEnd: Long? = null,
    val soon: Long? = null,
)

/** What a countdown counts to. */
data class Moment(val kind: Kind, val at: Long) {
    enum class Kind { START, JAMAAT, PREFERRED, SOON, END }
}

data class Day(
    val date: String,
    val dayStart: Long,
    val label: String,
    val hijri: String,
    val prayers: List<Prayer>,
    /** "New date at Maghrib" on the phone: sunset, and the Hijri date from then (empty when it is off). */
    val sunset: Long = 0,
    val hijriAfterSunset: String = "",
) {
    fun hijriAt(now: Long): String = if (sunset > 0 && now >= sunset && hijriAfterSunset.isNotEmpty()) hijriAfterSunset else hijri
}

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
                sunset = d.optLong("sunset"),
                hijriAfterSunset = watch.optJSONObject("dayHijriAfterSunset")?.optString(d.optString("date"))?.ifEmpty { null }
                    ?: d.optString("hijriAfterSunset"),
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
                        warn = ms("warn"),
                        prefEnd = ms("prefEnd"),
                        soon = ms("soon"),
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

    /** The latest release the phone knows of: its version code and the words to show when this watch is behind. */
    private val release = watch.optJSONObject("release")
    val releaseCode: Long = release?.optLong("code") ?: 0
    val releaseLine: String = release?.optString("line").orEmpty()
    val releaseNote: String = release?.optString("note").orEmpty()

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

    // Built once per feed: everything below reads it many times a minute.
    private val all: List<Prayer> = days.flatMap { it.prayers }

    fun markOf(p: Prayer): String? = localMarks[p.key]?.takeIf { it != "none" } ?: if (localMarks[p.key] == "none") null else p.mark

    /** True when the mark on [p] was made here and the phone hasn't confirmed it. */
    fun pending(p: Prayer): Boolean = localMarks.containsKey(p.key) && p.mark != localMarks[p.key]

    fun today(now: Long): Day? = days.lastOrNull { it.dayStart <= now } ?: days.firstOrNull()

    fun current(now: Long): Prayer? = all.firstOrNull { now >= it.start && now < it.end }

    /** The prayer the home screen leads with: the current one, else the next to start. */
    fun hero(now: Long): Prayer? = current(now) ?: all.firstOrNull { it.start > now }

    /**
     * The prayer to lead with: the one on now until it is marked, then the next to start.
     * Marking moves the home page, tile and complications on at once.
     */
    fun focus(now: Long): Prayer? {
        val cur = current(now)
        if (cur != null && markOf(cur) == null) return cur
        return all.firstOrNull { it.start > now } ?: cur ?: hero(now)
    }

    /** The latest started prayer that has a mark: what Undo takes back. */
    fun lastMarked(now: Long): Prayer? = all.lastOrNull { it.start <= now && markOf(it) != null }

    /** Minutes before the end that the ring turns red (the phone's "Ending soon" setting; 30 when the feed has none). */
    val endingSoonMin: Int = watch.optJSONObject("prefs")?.optInt("endingSoonMin", 30) ?: 30

    /** Minutes before the preferred time ends that the ring goes light green (the phone's setting; 15 when the feed has none). */
    val preferredWarnMin: Int = watch.optJSONObject("prefs")?.optInt("preferredWarnMin", 15) ?: 15

    /** When "Ending soon" starts: the ending-soon minutes before the end, never before the start. */
    fun soonAt(p: Prayer): Long = p.soon ?: maxOf(p.start, p.end - endingSoonMin * 60_000L)

    /**
     * The end of the preferred time. A school's earlier preferred end stands even when it falls inside the
     * Ending soon stretch (after it the ring is yellow, not red). With no earlier preferred end, the preferred
     * time is taken to end when Ending soon starts, so there is no yellow.
     */
    fun preferredEnd(p: Prayer): Long = p.prefEnd ?: (p.preferred?.coerceIn(p.start, p.end) ?: soonAt(p))

    /** When the ring turns red: Ending soon, unless the preferred end is after it (then the rest after the preferred end is yellow, with no red). */
    fun redFrom(p: Prayer): Long = if (p.soon != null) p.soon else if (p.preferred == null || soonAt(p) > preferredEnd(p)) soonAt(p) else p.end

    /**
     * The prayer's timeline as fractions of its window, each with its phase: "green" until the heads-up
     * before the preferred end, "light" (light green) from there to the preferred end, "yellow" from there
     * to Ending soon (or to the end), "red" for the last stretch. A window shorter than Ending soon with no
     * earlier preferred end is red throughout.
     */
    /**
     * Where the ring starts: the prayer's start, or, before it starts, now. So before the prayer the ring
     * runs from now to its end with a grey stretch up to the start that shrinks as time passes, as the
     * phone's strip does.
     */
    fun ringFrom(p: Prayer, now: Long): Long = if (now < p.start) now else p.start

    fun phases(p: Prayer, now: Long = p.start): List<Triple<Float, Float, String>> {
        val from = ringFrom(p, now)
        val span = (p.end - from).coerceAtLeast(1L).toFloat()
        fun at(t: Long) = ((t - from) / span).coerceIn(0f, 1f)
        val preferredEnd = preferredEnd(p)
        val lightFrom = lightFrom(p)
        val redFrom = redFrom(p)
        return listOf(
            Triple(0f, at(p.start), "wait"),
            Triple(at(p.start), at(lightFrom), "green"),
            Triple(at(lightFrom), at(preferredEnd), "light"),
            Triple(at(preferredEnd), at(redFrom), "yellow"),
            Triple(at(redFrom), 1f, "red"),
        ).filter { it.second > it.first }
    }

    /**
     * The times the countdown runs to, in order: the start, jamaat, the school's preferred end, Ending soon
     * (when the ring turns red) and the end.
     */
    fun cells(p: Prayer): List<Moment> = buildList {
        add(Moment(Moment.Kind.START, p.start))
        p.jamaat?.let { add(Moment(Moment.Kind.JAMAAT, it)) }
        p.preferred?.let { add(Moment(Moment.Kind.PREFERRED, it)) }
        if (redFrom(p) < p.end) add(Moment(Moment.Kind.SOON, redFrom(p)))
        add(Moment(Moment.Kind.END, p.end))
    }

    /** When the ring turns light green: the heads-up before the preferred end. */
    fun lightFrom(p: Prayer): Long = p.warn ?: maxOf(p.start, preferredEnd(p) - preferredWarnMin * 60_000L)

    /** Where jamaat falls on the ring (0 to 1), if the prayer has one. */
    fun jamaatAt(p: Prayer, now: Long = p.start): Float? {
        val from = ringFrom(p, now)
        return p.jamaat?.let { ((it - from) / (p.end - from).coerceAtLeast(1L).toFloat()).coerceIn(0f, 1f) }
    }

    /** The phase [now] is in: "wait" before the start, else one of [phases]'s names. */
    fun phaseNow(p: Prayer, now: Long): String {
        if (now < p.start) return "wait"
        val done = progress(p, now)
        return phases(p).firstOrNull { done < it.second }?.third ?: "red"
    }

    /** How far through the prayer's window [now] is, 0 before it starts. */
    fun progress(p: Prayer, now: Long): Float = ((now - p.start) / (p.end - p.start).coerceAtLeast(1L).toFloat()).coerceIn(0f, 1f)

    /** The prayer before [p] in the feed. */
    fun before(p: Prayer): Prayer? = all.takeWhile { it.key != p.key }.lastOrNull()

    /** The times a table shows: [cells] without Ending soon, which is a setting, not a time (it still colours the ring and the countdown). */
    fun rows(p: Prayer): List<Moment> = cells(p).filter { it.kind != Moment.Kind.SOON }

    /** The next time the countdown runs to: the first of [cells] still ahead, else the end. */
    fun moment(p: Prayer, now: Long): Moment = cells(p).firstOrNull { it.at > now } ?: Moment(Moment.Kind.END, p.end)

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

    /** Buzz at each change of period (heads-ups, preferred end, ending soon, end); follows the adhan buzz unless the phone sends its own. */
    val vibrateMoments: Boolean = watch.optJSONObject("prefs")?.optBoolean("vibrateMoments", vibrateAdhan) ?: vibrateAdhan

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
        // With jamaat is always offered once the prayer has started, also before the jamaat time (an
        // earlier jamaat elsewhere, or marking on the way in), as on the phone.
        return buildList {
            add("jamaat")
            add("ontime")
            add("late")
            if (ended) add("madeup")
            if (ended) add("missed")
        }
    }

    fun minutes(ms: Long): String {
        val total = ((ms + 59_999) / 60_000).coerceAtLeast(0)
        // English words on the watch (DESIGN.md §12): s() reads the watch's English strings first.
        val t = if (total < 60) s("minutes").replace("{minutes}", "$total")
        else s("hoursMinutes").replace("{hours}", "${total / 60}").replace("{minutes}", "${total % 60}")
        return digits(t)
    }

    /** "Next: Isha at 07:45 PM", the phone's words, with the name as the phone shows it. */
    fun nextAt(p: Prayer): String =
        s("nextAt").ifEmpty { "Next: {prayer} at {time}" }.replace("{prayer}", "\u2068${p.name}\u2069").replace("{time}", label24(p.start))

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
