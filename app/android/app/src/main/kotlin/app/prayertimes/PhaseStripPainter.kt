package app.prayertimes

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import org.json.JSONObject

/**
 * The phase strip drawn as Today's header draws it (lib/features/today/phase_strip.dart): the span it
 * covers (a full day, a full night or half and half) with muted "not yet" and "over" stretches around
 * the prayer's own segments (preferred, disliked, ending soon, late), and the marker at now. The strip
 * data comes from Dart (`stripData` in alert_plan.dart), so the notification and widgets match Today.
 */
object PhaseStripPainter {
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
        val signal = col("signal", Color.rgb(0xED, 0xBB, 0x64))
        val phaseEnd = col("phaseEnd", Color.rgb(0xEF, 0x80, 0x6F))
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
        val from = s.optLong("spanFrom", start).coerceAtMost(start)
        val to = s.optLong("spanTo", end).coerceAtLeast(end)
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
        val outside = Color.argb(56, Color.red(onBrand2), Color.green(onBrand2), Color.blue(onBrand2))
        seg(from, start, outside)
        val hasLate = s.optBoolean("late")
        val segments = s.optJSONArray("segments")
        if (segments != null && segments.length() > 0) {
            for (i in 0 until segments.length()) {
                val g = segments.optJSONArray(i) ?: continue
                seg(g.optLong(0), g.optLong(1), when (g.optString(2)) {
                    "preferred" -> onBrand2
                    "disliked" -> signal
                    "endingSoon" -> if (hasLate) signal else phaseEnd
                    else -> phaseEnd
                })
            }
        } else {
            val pref = s.optLong("preferred").takeIf { it in (start + 1) until end }
            val ending = s.optLong("endingSoon").coerceIn(start, end)
            seg(start, pref ?: ending, onBrand2)
            if (pref != null) seg(pref, ending, signal)
            seg(ending, end, phaseEnd)
        }
        seg(end, to, outside)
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
