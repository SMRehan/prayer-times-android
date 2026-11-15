package app.prayertimes.wear

import android.app.PendingIntent
import android.content.Intent
import android.graphics.drawable.Icon
import androidx.wear.watchface.complications.data.ComplicationData
import androidx.wear.watchface.complications.data.ComplicationText
import androidx.wear.watchface.complications.data.ComplicationType
import androidx.wear.watchface.complications.data.CountDownTimeReference
import androidx.wear.watchface.complications.data.LongTextComplicationData
import androidx.wear.watchface.complications.data.MonochromaticImage
import androidx.wear.watchface.complications.data.NoDataComplicationData
import androidx.wear.watchface.complications.data.MonochromaticImageComplicationData
import androidx.wear.watchface.complications.data.PlainComplicationText
import androidx.wear.watchface.complications.data.RangedValueComplicationData
import androidx.wear.watchface.complications.data.ShortTextComplicationData
import androidx.wear.watchface.complications.data.TimeDifferenceComplicationText
import androidx.wear.watchface.complications.data.TimeDifferenceStyle
import androidx.wear.watchface.complications.datasource.ComplicationDataSourceService
import androidx.wear.watchface.complications.datasource.ComplicationRequest
import java.time.Instant
import java.util.concurrent.TimeUnit
import kotlin.math.roundToInt

private fun plain(s: String): ComplicationText = PlainComplicationText.Builder(s).build()

/** Time until [at] as "3h 35m" (not rounded to "4h"), counted down by the watch face itself; [text] may wrap it, `^1` being the time. */
private fun countdown(at: Long, text: String? = null, style: TimeDifferenceStyle = TimeDifferenceStyle.SHORT_DUAL_UNIT): ComplicationText =
    TimeDifferenceComplicationText.Builder(style, CountDownTimeReference(Instant.ofEpochMilli(at)))
        .setMinimumTimeUnit(TimeUnit.MINUTES)
        .apply { if (text != null) setText(text) }
        .build()

/**
 * The six sources (DESIGN.md §12): next prayer, jamaat countdown, silent
 * window, today's prayers, Hijri date and Qibla. Each draws from the feed;
 * tapping opens the watch app.
 */
abstract class PrayerComplication : ComplicationDataSourceService() {
    abstract fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData?

    override fun onComplicationRequest(request: ComplicationRequest, listener: ComplicationRequestListener) {
        val f = WatchStore.load(this)
        // No feed yet (or none for today): say so on the face instead of leaving the slot empty.
        listener.onComplicationData(
            f?.let { data(it, System.currentTimeMillis(), request.complicationType) }
                ?: NoDataComplicationData(),
        )
    }

    override fun getPreviewData(type: ComplicationType): ComplicationData? = when (type) {
        ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(plain("3:55"), plain("Jamaat")).setTitle(plain("Asr")).build()
        ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(plain("Asr, jamaat 3:55"), plain("Jamaat")).build()
        ComplicationType.RANGED_VALUE -> RangedValueComplicationData.Builder(7f, 0f, 60f, plain("Jamaat in 7 min")).setText(plain("7m")).build()
        ComplicationType.MONOCHROMATIC_IMAGE -> MonochromaticImageComplicationData.Builder(icon(R.drawable.ic_masjid), plain("Prayer times")).build()
        else -> null
    }

    /** The watch app screen a tap opens. */
    protected open val screen = "home"

    protected fun tap() = PendingIntent.getActivity(
        this, screen.hashCode(), Intent(this, MainActivity::class.java).putExtra("screen", screen),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    protected fun icon(res: Int) = MonochromaticImage.Builder(Icon.createWithResource(this, res)).build()
}

class NextPrayerComplication : PrayerComplication() {
    override fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData? {
        val p = f.focus(now) ?: return null
        val name = p.nameEn
        val time = f.digits(p.jamaatLabel.ifEmpty { p.startLabel })
        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(plain(time), plain("$name $time"))
                .setTitle(plain(name)).setMonochromaticImage(icon(R.drawable.ic_masjid)).setTapAction(tap()).build()
            ComplicationType.MONOCHROMATIC_IMAGE -> MonochromaticImageComplicationData.Builder(icon(R.drawable.ic_masjid), plain("$name $time"))
                .setTapAction(tap()).build()
            ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(
                plain(if (p.jamaatLabel.isNotEmpty()) "$name jamaat $time" else "$name $time"), plain(name),
            ).setTitle(plain(f.digits(f.s("endsAt").ifEmpty { "Ends {time}" }.replace("{time}", f.label24(p.end)))))
                .setMonochromaticImage(icon(R.drawable.ic_masjid)).setTapAction(tap()).build()
            ComplicationType.RANGED_VALUE -> {
                val span = (p.end - p.start).coerceAtLeast(1)
                RangedValueComplicationData.Builder(((now - p.start).coerceIn(0, span)).toFloat(), 0f, span.toFloat(), plain(name))
                    .setText(plain(time)).setTitle(plain(name)).setTapAction(tap()).build()
            }
            else -> null
        }
    }
}

class JamaatCountdownComplication : PrayerComplication() {
    override fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData? {
        val p = f.days.flatMap { it.prayers }.firstOrNull { it.jamaat != null && it.jamaat > now } ?: return null
        val at = p.jamaat!!
        // The title is the prayer's name (as the phone shows names): a face's small slot shows only the
        // title and the countdown, so "Jamaat" there said nothing about which prayer.
        val name = p.name
        val desc = plain("${p.nameEn} jamaat")
        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(countdown(at), desc)
                .setTitle(plain("\u2068${p.name}\u2069 ${f.s("chipJamaat")}")).setMonochromaticImage(icon(R.drawable.ic_masjid)).setTapAction(tap()).build()
            ComplicationType.RANGED_VALUE -> {
                val left = ((at - now) / 60_000f).coerceIn(0f, 60f)
                RangedValueComplicationData.Builder(left, 0f, 60f, desc)
                    .setText(countdown(at)).setTitle(plain("\u2068${p.name}\u2069 ${f.s("chipJamaat")}")).setTapAction(tap()).build()
            }
            ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(countdown(at, "$name jamaat in ^1"), desc)
                .setTitle(plain(f.digits(p.jamaatLabel))).setTapAction(tap()).build()
            else -> null
        }
    }
}

class SilentComplication : PrayerComplication() {
    override val screen = "today"
    override fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData? {
        val p = f.days.flatMap { it.prayers }.firstOrNull { it.silentFrom != null && (it.jamaat ?: 0) + 15 * 60_000 > now } ?: return null
        val from = f.digits(p.silentFromLabel)
        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(plain(from), plain("Silent $from"))
                .setMonochromaticImage(icon(R.drawable.ic_silent)).setTapAction(tap()).build()
            ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(
                plain(if (p.silentTo != null) "Silent $from to ${f.label24(p.silentTo)}" else f.s("silentFrom").replace("{time}", from)), plain("Silent"),
            ).setTitle(plain("For \u2068${p.name}\u2069 jamaat")).setMonochromaticImage(icon(R.drawable.ic_silent)).setTapAction(tap()).build()
            // Before it: the time to it; during it: how long is left (the ring empties).
            ComplicationType.RANGED_VALUE -> {
                val start = p.silentFrom!!
                val end = p.silentTo ?: ((p.jamaat ?: start) + 15 * 60_000)
                val during = now >= start
                val total = ((end - start) / 60_000f).coerceAtLeast(1f)
                val left = (((if (during) end else start) - now) / 60_000f).coerceAtLeast(0f)
                RangedValueComplicationData.Builder(if (during) left.coerceAtMost(total) else total, 0f, total, plain("Silent $from"))
                    .setText(countdown(if (during) end else start)).setMonochromaticImage(icon(R.drawable.ic_silent)).setTapAction(tap()).build()
            }
            ComplicationType.MONOCHROMATIC_IMAGE -> MonochromaticImageComplicationData.Builder(icon(R.drawable.ic_silent), plain("Silent $from"))
                .setTapAction(tap()).build()
            else -> null
        }
    }
}

class TodayComplication : PrayerComplication() {
    override val screen = "today"
    override fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData? {
        val done = f.doneCount(now)
        val text = f.digits("$done/5")
        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(plain(text), plain("$done of 5 prayed")).setTapAction(tap()).build()
            ComplicationType.RANGED_VALUE -> RangedValueComplicationData.Builder(done.toFloat(), 0f, 5f, plain("$done of 5 prayed"))
                .setText(plain(text)).setTapAction(tap()).build()
            ComplicationType.LONG_TEXT -> {
                // "Asr now, Fajr on time": what is on now, and the last mark.
                val cur = f.current(now)?.let { "\u2068${it.name}\u2069 now" }
                val last = f.today(now)?.prayers?.lastOrNull { f.markOf(it) != null }?.let { "\u2068${it.name}\u2069 ${f.label(f.markOf(it)!!).lowercase()}" }
                LongTextComplicationData.Builder(plain(f.digits("$done of 5 prayed")), plain("Today"))
                    .setTitle(plain(listOfNotNull(cur, last).joinToString(", "))).setTapAction(tap()).build()
            }
            else -> null
        }
    }
}

class HijriComplication : PrayerComplication() {
    override fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData? {
        val full = f.today(now)?.hijriAt(now) ?: return null
        val parts = full.split(' ')
        val day = parts.firstOrNull() ?: ""
        val month = parts.drop(1).dropLast(1).joinToString(" ")
        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(plain(day), plain(full)).setTitle(plain(month.take(9))).setTapAction(tap()).build()
            ComplicationType.RANGED_VALUE -> RangedValueComplicationData.Builder((day.toIntOrNull() ?: 1).toFloat(), 1f, 30f, plain(full))
                .setText(plain(day)).setTitle(plain(month.take(9))).setTapAction(tap()).build()
            ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(plain(full), plain(full))
                .setMonochromaticImage(icon(R.drawable.ic_moon)).setTapAction(tap()).build()
            ComplicationType.MONOCHROMATIC_IMAGE -> MonochromaticImageComplicationData.Builder(icon(R.drawable.ic_moon), plain(full))
                .setTapAction(tap()).build()
            else -> null
        }
    }
}

class QiblaComplication : PrayerComplication() {
    override val screen = "qibla"
    override fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData? {
        val deg = f.digits("${f.qiblaBearing.roundToInt()}°")
        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(plain(deg), plain("Qibla $deg"))
                .setMonochromaticImage(icon(R.drawable.ic_qibla)).setTapAction(tap()).build()
            ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(plain("Qibla $deg"), plain("Qibla"))
                .setTitle(plain(f.digits("${compassWord(f.qiblaBearing)}, ${"%,d".format(f.qiblaKm)} km to the Kaaba")))
                .setMonochromaticImage(icon(R.drawable.ic_qibla)).setTapAction(tap()).build()
            ComplicationType.MONOCHROMATIC_IMAGE -> MonochromaticImageComplicationData.Builder(icon(R.drawable.ic_qibla), plain("Qibla $deg"))
                .setTapAction(tap()).build()
            else -> null
        }
    }
}

/** The prayer's English name short enough for a small slot. */
private fun shortName(n: String) = when (n) {
    "Maghrib" -> "Magh"
    "Jumu'ah" -> "Jumua"
    else -> n
}

/** North, North-east, … for a bearing. */
private fun compassWord(deg: Double): String =
    listOf("North", "North-east", "East", "South-east", "South", "South-west", "West", "North-west")[(((deg % 360) + 360 + 22.5) / 45).toInt() % 8]

/**
 * The smart countdown, like the Raycast menu bar: the prayer on now (or next) and the next moment that
 * matters for it: its start, its jamaat, the end of its preferred time, then its end.
 */
class SmartCountdownComplication : PrayerComplication() {
    override fun data(f: Feed, now: Long, type: ComplicationType): ComplicationData? {
        // The prayer on now until it is marked, then the next one: marking moves the countdown on.
        val p = f.focus(now) ?: return null
        val moment = f.moment(p, now)
        val at = moment.at
        val word = when (moment.kind) {
            Moment.Kind.START -> "starts"
            Moment.Kind.JAMAAT -> "jamaat"
            Moment.Kind.PREFERRED -> "pref. ends"
            Moment.Kind.SOON -> "ending soon"
            Moment.Kind.END -> "ends"
        }
        // Small slots show the title and the countdown only: the title is the prayer's name (as the phone
        // shows names); what it counts to is in the long text and the description.
        val name = p.name
        val title = "${p.nameEn} $word"
        // A curved face slot holds about a dozen characters with the icon: the prayer's name and what it counts
        // to in the phone's chip words ("Isha Pref", "Asr Jmt") with the time in one unit ("4h", "52m").
        val short = "\u2068${p.name}\u2069 " + f.s(when (moment.kind) {
            Moment.Kind.START -> "chipStart"
            Moment.Kind.JAMAAT -> "chipJamaat"
            Moment.Kind.PREFERRED -> "chipPreferred"
            Moment.Kind.SOON -> "chipSoon"
            Moment.Kind.END -> "chipEnds"
        })
        val small = countdown(at, style = TimeDifferenceStyle.SHORT_SINGLE_UNIT)
        // Ending soon is a setting, not a time: its clock time is never printed; the end's is (DESIGN.md §3.2).
        val timeText = if (moment.kind == Moment.Kind.SOON) "Ends ${f.label24(p.end)}" else f.label24(at)
        return when (type) {
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(small, plain("$title, $timeText"))
                .setTitle(plain(short)).setMonochromaticImage(icon(R.drawable.ic_countdown)).setTapAction(tap()).build()
            ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(countdown(at, "$name $word in ^1"), plain(title))
                .setTitle(plain(f.digits(timeText))).setMonochromaticImage(icon(R.drawable.ic_countdown)).setTapAction(tap()).build()
            ComplicationType.RANGED_VALUE -> {
                // Fills as the moment comes closer, over the stretch since the previous one.
                val from = when (moment.kind) {
                    Moment.Kind.START -> f.before(p)?.end ?: (p.start - 60 * 60_000)
                    Moment.Kind.JAMAAT -> p.start
                    Moment.Kind.PREFERRED -> p.jamaat?.takeIf { it < at } ?: p.start
                    Moment.Kind.SOON -> f.preferredEnd(p).takeIf { it < at } ?: p.start
                    Moment.Kind.END -> f.soonAt(p).takeIf { it < at } ?: p.start
                }
                val total = ((at - from) / 60_000f).coerceAtLeast(1f)
                RangedValueComplicationData.Builder(((now - from) / 60_000f).coerceIn(0f, total), 0f, total, plain(title))
                    .setText(small).setTitle(plain(short)).setMonochromaticImage(icon(R.drawable.ic_countdown)).setTapAction(tap()).build()
            }
            else -> null
        }
    }
}

object Complications {
    val services = listOf(
        SmartCountdownComplication::class.java,
        NextPrayerComplication::class.java, JamaatCountdownComplication::class.java, SilentComplication::class.java,
        TodayComplication::class.java, HijriComplication::class.java, QiblaComplication::class.java,
    )
}
