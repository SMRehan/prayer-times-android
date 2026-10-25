package app.prayertimes

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.TextView
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

/**
 * Debug builds only: draws every widget from a test feed (test/render/widget_gallery_feeds_test.dart) at
 * a spread of sizes and moments, one contact sheet per widget, to check nothing clips or overlaps.
 * Feeds are read from, and sheets written to, files/gallery/ and files/gallery/out/ (adb: run-as).
 */
object WidgetGallery {
    private val widgets = listOf(
        "next" to NextWidget::class.java,
        "today" to TodayWidget::class.java,
        "countdown" to CountdownWidget::class.java,
        "tracker" to TrackerWidget::class.java,
        "smart" to SmartWidget::class.java,
    )

    /** Width by height in dp: smallest allowed, defaults, wide and short, tall and narrow, big. */
    private val sizes = listOf(
        WSize(110f, 60f), WSize(110f, 110f), WSize(160f, 90f), WSize(180f, 110f), WSize(220f, 100f), WSize(220f, 150f),
        WSize(300f, 72f), WSize(300f, 150f), WSize(410f, 90f), WSize(150f, 300f), WSize(410f, 300f),
    )

    /** Each widget's smallest box (its info xml's minResize). */
    private val minimum = mapOf(
        "next" to WSize(160f, 40f), "today" to WSize(220f, 90f), "countdown" to WSize(70f, 70f),
        "tracker" to WSize(100f, 90f), "smart" to WSize(110f, 60f),
    )

    fun render(c: Context, name: String) {
        val dir = File(c.filesDir, "gallery")
        val feed = WidgetFeed(JSONObject(File(dir, "$name.json").readText()))
        val out = File(dir, "out").apply { mkdirs() }
        val moments = moments(feed)
        val problems = mutableListOf<String>()
        val d = c.resources.displayMetrics.density
        val gap = (12 * d).toInt()
        val labelH = (22 * d).toInt()
        val text = Paint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 11 * d; color = Color.rgb(0x20, 0x20, 0x20) }
        for ((wName, cls) in widgets) {
            val min = minimum.getValue(wName)
            val fits = sizes.filter { it.w >= min.w && it.h >= min.h }
            val colW = fits.map { (it.w * d).toInt() }
            val rowH = moments.map { fits.maxOf { (it.h * d).toInt() } }
            val labelW = (120 * d).toInt()
            val sheetW = labelW + colW.sum() + gap * (fits.size + 1)
            val sheetH = labelH + rowH.sum() + gap * (moments.size + 1)
            val sheet = Bitmap.createBitmap(sheetW, sheetH, Bitmap.Config.ARGB_8888)
            val cv = Canvas(sheet)
            cv.drawColor(Color.rgb(0x9A, 0xA8, 0xB4)) // a mid wallpaper, so light and dark cards both show
            var x = labelW + gap
            fits.forEachIndexed { i, s -> cv.drawText("${s.w.toInt()}×${s.h.toInt()}", x.toFloat(), labelH - 6 * d, text); x += colW[i] + gap }
            var y = labelH + gap
            moments.forEachIndexed { r, (label, now) ->
                cv.drawText(label, 6 * d, y + 14 * d, text)
                x = labelW + gap
                fits.forEachIndexed { i, s ->
                    val w = colW[i]
                    val h = (s.h * d).toInt()
                    val bmp = runCatching { draw(c, WidgetUpdater.render(c, cls, feed, now, s), w, h) { problems += "$wName ${s.w.toInt()}x${s.h.toInt()} $label: $it" } }
                        .getOrElse { e ->
                            Log.e("PrayerGallery", "$name/$wName ${s} $label: $e")
                            problems += "$wName ${s.w.toInt()}x${s.h.toInt()} $label: failed to draw: $e"
                            Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.MAGENTA) }
                        }
                    cv.drawBitmap(bmp, x.toFloat(), y.toFloat(), null)
                    x += w + gap
                }
                y += rowH[r] + gap
            }
            val f = File(out, "${name}_$wName.png")
            f.outputStream().use { sheet.compress(Bitmap.CompressFormat.PNG, 100, it) }
            Log.i("PrayerGallery", "wrote ${f.name}")
        }
        File(out, "$name.txt").writeText(problems.joinToString("\n"))
        Log.i("PrayerGallery", "$name: ${problems.size} problems")
    }

    /**
     * What a person would see as broken: a line cut short with an ellipsis, text cut off at the top or
     * bottom, or anything reaching outside the widget.
     */
    private fun check(root: View, report: (String) -> Unit) {
        val rw = root.width
        val rh = root.height
        val d = root.resources.displayMetrics.density
        fun name(v: View) = runCatching { v.resources.getResourceEntryName(v.id) }.getOrDefault("?")
        fun walk(v: View, x: Int, y: Int) {
            if (v.visibility != View.VISIBLE) return
            val l = x + v.left
            val t = y + v.top
            if (v.width > 0 && v.height > 0 && (l < -1 || t < -1 || l + v.width > rw + 1 || t + v.height > rh + 1)) {
                report("${name(v)} outside the widget")
            }
            if (v is TextView && v.text.isNotEmpty() && name(v) != "city") { // a long place name ellipsizes by design
                val lay = v.layout
                val text = v.text.toString()
                val sp = "%.1f".format(v.textSize / d)
                if (lay == null || v.width == 0) {
                    report("${name(v)} has no room \"$text\"")
                } else {
                    if ((0 until lay.lineCount).any { lay.getEllipsisCount(it) > 0 }) {
                        report("${name(v)} cut short at ${sp}dp \"$text\" w=${v.width - v.compoundPaddingLeft - v.compoundPaddingRight} need=${v.paint.measureText(text).toInt()} ls=${v.letterSpacing} line=${lay.height}")
                    }
                    val need = lay.height + v.compoundPaddingTop + v.compoundPaddingBottom
                    if (v.height + 1 < need) report("${name(v)} clipped ${v.height}/$need px at ${sp}dp \"$text\"")
                    if (sp.toFloat() < 7.5f) report("${name(v)} tiny at ${sp}dp \"$text\"")
                }
            }
            if (v is ViewGroup) for (i in 0 until v.childCount) walk(v.getChildAt(i), l, t)
        }
        walk(root, -root.left, -root.top)
    }

    /** Lays the widget out at exactly [w] by [h] px, as a launcher would, and draws it. */
    private fun draw(c: Context, views: android.widget.RemoteViews, w: Int, h: Int, report: (String) -> Unit): Bitmap {
        val host = FrameLayout(c)
        val v = views.apply(c, host)
        host.addView(v, FrameLayout.LayoutParams(w, h))
        host.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY))
        host.layout(0, 0, w, h)
        check(v, report)
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        host.draw(Canvas(bmp))
        return bmp
    }

    /** Moments across the feed's gallery day that change what the widgets show. */
    private fun moments(feed: WidgetFeed): List<Pair<String, Long>> {
        val day = feed.json.optString("galleryDay")
        val ps = feed.days.firstOrNull { it.date == day }?.prayers ?: feed.days.first().prayers
        val (fajr, dhuhr, asr, maghrib, isha) = ps
        val fmt = SimpleDateFormat("HH:mm", Locale.US).apply { timeZone = TimeZone.getDefault() }
        fun at(label: String, t: Long) = "$label ${fmt.format(t)}" to t
        val min = 60_000L
        return listOfNotNull(
            at("before Fajr", fajr.start - 40 * min),
            at("Fajr begins", fajr.start + 2 * min),
            fajr.jamaat?.let { at("Fajr jamaat soon", it - 7 * min) },
            at("after sunrise", fajr.end + 30 * min),
            dhuhr.jamaat?.let { at("Dhuhr after jamaat", it + 10 * min) },
            asr.preferred?.let { at("Asr disliked", it + 10 * min) },
            at("Asr ending", asr.end - 9 * min),
            at("Maghrib", maghrib.start + 3 * min),
            at("Isha", isha.start + 20 * min),
            at("after midnight", feed.days.first { it.date == day }.dayStart + 26 * 3_600_000L),
            at("past the feed", feed.all.last().end + 3_600_000L),
        )
    }
}
