package app.prayertimes

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import org.json.JSONObject

/**
 * The phase strip drawn as Today's header draws it (lib/features/today/phase_strip.dart): the prayer's own
 * stretches (dark green, light green, yellow, red) with the masjid at jamaat and the marker at now. Before
 * the prayer starts the strip runs from now to its end, with a grey stretch up to the start that shrinks as
 * time passes (it is redrawn each minute); once it has started, the strip is just the prayer. The same rule
 * as Today and the watch. The strip data comes from Dart (`stripData` in alert_plan.dart).
 */
object PhaseStripPainter {
    /** The masjid mark on a 24-unit square (lib/ui/icons.dart `masjidPathData`). */
    private const val MASJID_PATH = "M3 20V7.2L3.8 1.6L4.6 7.2V20ZM19.4 20V7.2L20.2 1.6L21 7.2V20ZM5.4 19.2L12 11L18.6 19.2ZM11.6 11.4V9.6H12.4V11.4ZM1.8 19.4H22.2V21.2H1.8Z"

    /** Where [t] falls along the strip, 0 to 1: from now before the prayer starts, else from its start. */
    fun fraction(s: JSONObject, now: Long, t: Long): Float {
        val start = s.optLong("start")
        val end = s.optLong("end").coerceAtLeast(start + 1)
        val from = if (now < start) now else start
        return ((t - from).toFloat() / (end - from).coerceAtLeast(1)).coerceIn(0f, 1f)
    }

    /**
     * The strip bent into a ring, as the watch draws its ring: clockwise from the top, the grey wait before
     * the start, then the prayer's stretches, lit up to now and dim after it; a masjid at jamaat, a dot at now,
     * and the app's masjid in the middle in the colour of the stretch now is in ([centre]).
     */
    fun ring(c: android.content.Context, s: JSONObject, now: Long, feed: WidgetFeed?, centre: Int, px: Int): Bitmap {
        val size = px.coerceAtLeast(8)
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val cv = Canvas(bmp)
        fun col(name: String, fallback: Int) = feed?.color(name, fallback) ?: fallback
        val brand = col("brand", Color.rgb(0x21, 0x3B, 0x34))
        val onBrand = col("onBrand", Color.rgb(0xF0, 0xF7, 0xF4))
        val onBrand2 = col("onBrand2", Color.rgb(0xC5, 0xD5, 0xCF))
        val onDark = Color.luminance(brand) < 0.4f
        val stroke = size * 0.1f
        // Room for the dot at now, which stands out of the ring.
        val inset = stroke * 1.05f
        val box = android.graphics.RectF(inset, inset, size - inset, size - inset)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = stroke; strokeCap = Paint.Cap.BUTT }
        val start = s.optLong("start")
        val end = s.optLong("end").coerceAtLeast(start + 1)
        fun f(t: Long) = fraction(s, now, t)
        val done = if (now < start) 0f else f(now)
        val gap = 4f
        fun arc(a: Float, z: Float, color: Int, faded: Int) {
            val sweep = (z - a) * 360f - gap
            if (sweep <= 0f) return
            val from = -90f + a * 360f + gap / 2
            paint.color = faded
            cv.drawArc(box, from, sweep, false, paint)
            val lit = ((minOf(z, done) - a) * 360f - gap).coerceAtMost(sweep)
            if (lit > 0f) {
                paint.color = color
                cv.drawArc(box, from, lit, false, paint)
            }
        }
        fun alpha(c: Int, a: Int) = Color.argb(a, Color.red(c), Color.green(c), Color.blue(c))
        val grey = alpha(onBrand2, 77)
        arc(0f, f(start), grey, grey)
        fun period(name: String) = feed?.periodColor(name, onDark) ?: when (name) {
            "light" -> Color.rgb(0xC6, 0xEF, 0xD6)
            "yellow" -> Color.rgb(0xF2, 0xD1, 0x3B)
            "red" -> Color.rgb(0xE5, 0x48, 0x4D)
            else -> Color.rgb(0x4E, 0x9C, 0x7E)
        }
        val periods = s.optJSONArray("periods")
        if (periods != null && periods.length() > 0) {
            for (i in 0 until periods.length()) {
                val g = periods.optJSONArray(i) ?: continue
                val colour = period(g.optString(2))
                arc(f(g.optLong(0)), f(g.optLong(1)), colour, alpha(colour, 115))
            }
        } else {
            val colour = period("dark")
            arc(f(start), 1f, colour, alpha(colour, 115))
        }
        val r = (size - 2 * inset) / 2
        fun at(fr: Float): Pair<Float, Float> {
            val a = Math.toRadians((-90.0 + fr * 360.0))
            return (size / 2f + (r * Math.cos(a)).toFloat()) to (size / 2f + (r * Math.sin(a)).toFloat())
        }
        paint.style = Paint.Style.FILL
        // Jamaat: the masjid on a disc in the card's colour, bright once it has passed.
        if (!s.isNull("jamaat")) {
            val j = f(s.optLong("jamaat"))
            val (jx, jy) = at(j)
            val jr = stroke * 1.05f
            paint.color = brand
            cv.drawCircle(jx, jy, jr, paint)
            val path = androidx.core.graphics.PathParser.createPathFromPathData(MASJID_PATH)
            val sc = jr * 1.7f / 24f
            path.transform(android.graphics.Matrix().apply { setScale(sc, sc); postTranslate(jx - 12f * sc, jy - 12f * sc) })
            paint.color = if (now >= s.optLong("jamaat")) onBrand else onBrand2
            cv.drawPath(path, paint)
        }
        // Now: a light dot ringed in the card's colour.
        val (nx, ny) = at(done)
        paint.color = brand
        cv.drawCircle(nx, ny, stroke * 1.0f, paint)
        paint.color = onBrand
        cv.drawCircle(nx, ny, stroke * 0.6f, paint)
        c.getDrawable(R.drawable.ic_stat_prayer)?.mutate()?.let { d ->
            d.setTint(centre)
            val pad = (size * 0.28f).toInt()
            d.setBounds(pad, pad, size - pad, size - pad)
            d.draw(cv)
        }
        return bmp
    }

    /** [background]: on a rounded block in the header's colour (the notification); else bare (a widget card). */
    fun bitmap(s: JSONObject, now: Long, feed: WidgetFeed?, width: Int, height: Int, background: Boolean): Bitmap {
        val w = width.coerceAtLeast(8)
        val h = height.coerceAtLeast(4)
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val cv = Canvas(bmp)
        fun col(name: String, fallback: Int) = feed?.color(name, fallback) ?: fallback
        val brand = col("brand", Color.rgb(0x21, 0x3B, 0x34))
        val onBrand = col("onBrand", Color.rgb(0xF0, 0xF7, 0xF4))
        val onBrand2 = col("onBrand2", Color.rgb(0xC5, 0xD5, 0xCF))
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        // The marker is the tallest thing; the bar is a third of it (Today: 18 and 6).
        val m = if (background) h * 0.69f else h.toFloat()
        if (background) {
            paint.color = brand
            cv.drawRoundRect(0f, 0f, w.toFloat(), h.toFloat(), h * 0.23f, h * 0.23f, paint)
        }
        val inset = if (background) h * 0.31f else m * 0.23f
        val mid = h / 2f
        val start = s.optLong("start")
        val end = s.optLong("end").coerceAtLeast(start + 1)
        // From now while the prayer hasn't started, else its start; always to its end.
        val from = if (now < start) now else start
        val to = end
        val left = inset
        val right = w - inset
        fun x(t: Long) = left + ((t - from).toFloat() / (to - from) * (right - left)).coerceIn(0f, right - left)
        val half = m / 6f
        val gap = m / 18f
        fun seg(a: Long, b: Long, color: Int) {
            if (b <= a) return
            val x0 = x(a) + gap
            val x1 = x(b) - gap
            if (x1 <= x0) return
            paint.color = color
            cv.drawRoundRect(x0, mid - half, x1, mid + half, half, half, paint)
        }
        // Today's grey before the start: onBrand2 at 30%.
        val outside = Color.argb(77, Color.red(onBrand2), Color.green(onBrand2), Color.blue(onBrand2))
        seg(from, start, outside)
        // The four stretches (dark green, light green, yellow, red), the part before now in full and the part
        // still to come at 45%.
        // On the header's colour (dark green in Classic) the dark theme's set reads, on white the light one's.
        val onDark = Color.luminance(brand) < 0.4f
        fun period(name: String) = feed?.periodColor(name, onDark) ?: when (name) {
            "light" -> Color.rgb(0xC6, 0xEF, 0xD6)
            "yellow" -> Color.rgb(0xF2, 0xD1, 0x3B)
            "red" -> Color.rgb(0xE5, 0x48, 0x4D)
            else -> Color.rgb(0x4E, 0x9C, 0x7E)
        }
        fun faded(c: Int) = Color.argb(115, Color.red(c), Color.green(c), Color.blue(c))
        val periods = s.optJSONArray("periods")
        if (periods != null && periods.length() > 0) {
            for (i in 0 until periods.length()) {
                val g = periods.optJSONArray(i) ?: continue
                val a = g.optLong(0)
                val z = g.optLong(1)
                val colour = period(g.optString(2))
                when {
                    now >= z -> seg(a, z, colour)
                    now <= a -> seg(a, z, faded(colour))
                    else -> {
                        seg(a, now, colour)
                        seg(now, z, faded(colour))
                    }
                }
            }
        } else {
            seg(start, end, period("dark"))
        }
        // Jamaat: a masjid in a disc on the strip.
        if (!s.isNull("jamaat")) {
            val jx = x(s.optLong("jamaat"))
            val r = m * 0.34f
            paint.color = onBrand
            cv.drawCircle(jx, mid, r, paint)
            // The app icon's masjid (the same path as the app's own mark), shrunk into the disc.
            val path = androidx.core.graphics.PathParser.createPathFromPathData(MASJID_PATH)
            val sc = r * 1.35f / 24f
            val mx = android.graphics.Matrix().apply { setScale(sc, sc); postTranslate(jx - 12f * sc, mid - 12f * sc) }
            path.transform(mx)
            paint.color = brand
            cv.drawPath(path, paint)
        }
        // The marker: a bar in the header's colour with a lighter core.
        val nx = x(now.coerceIn(from, to))
        val mw = m * 0.22f
        paint.color = brand
        cv.drawRoundRect(nx - mw, mid - m / 2, nx + mw, mid + m / 2, mw, mw, paint)
        paint.color = onBrand
        cv.drawRoundRect(nx - mw / 2, mid - m * 0.39f, nx + mw / 2, mid + m * 0.39f, mw / 2, mw / 2, paint)
        return bmp
    }
}
