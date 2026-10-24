package app.prayertimes

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF

/** The status glyphs (lib/ui/widgets/status_glyph.dart) and the countdown ring, as bitmaps. */
object WidgetGlyphs {
    fun glyph(feed: WidgetFeed, status: String, px: Int): Bitmap {
        val b = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
        val cv = Canvas(b)
        cv.scale(px / 24f, px / 24f)
        fun stroke(color: Int, w: Float = 2f) = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.color = color
            style = Paint.Style.STROKE
            strokeWidth = w
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        fun fill(color: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        when (status) {
            "jamaat" -> {
                cv.drawCircle(12f, 12f, 11f, fill(feed.color("jamaat")))
                val on = feed.color("onJamaat")
                val dome = Path().apply {
                    moveTo(8.4f, 17.2f); lineTo(8.4f, 13.9f)
                    arcTo(RectF(8.4f, 10.3f, 15.6f, 17.5f), 180f, 180f)
                    lineTo(15.6f, 17.2f); close()
                }
                cv.drawPath(dome, fill(on))
                val l = stroke(on, 1.6f)
                cv.drawLine(12f, 6.6f, 12f, 8.9f, l)
                cv.drawLine(6.3f, 17.2f, 6.3f, 11.8f, l)
                cv.drawLine(17.7f, 17.2f, 17.7f, 11.8f, l)
                cv.drawLine(4.8f, 17.4f, 19.2f, 17.4f, l)
            }
            "ontime" -> {
                val c = feed.color("jamaat")
                cv.drawCircle(12f, 12f, 10f, stroke(c))
                cv.drawPath(Path().apply { moveTo(7.5f, 12.5f); lineTo(10.5f, 15.5f); lineTo(16.5f, 9f) }, stroke(c, 2.2f))
            }
            "late" -> {
                cv.drawCircle(12f, 12f, 10f, fill(feed.color("lateFill")))
                val c = feed.color("late")
                cv.drawCircle(12f, 12f, 10f, stroke(c))
                cv.drawPath(Path().apply { moveTo(12f, 7f); lineTo(12f, 12f); lineTo(15f, 14f) }, stroke(c))
            }
            // Time ended without a mark: shown as missed.
            "missed", "unmarked" -> {
                val c = feed.color("missed")
                cv.drawCircle(12f, 12f, 10f, stroke(c).apply { strokeCap = Paint.Cap.BUTT; pathEffect = DashPathEffect(floatArrayOf(3f, 3f), 0f) })
                cv.drawLine(9f, 9f, 15f, 15f, stroke(c))
                cv.drawLine(15f, 9f, 9f, 15f, stroke(c))
            }
            "madeup" -> {
                val c = feed.color("madeup")
                cv.drawCircle(12f, 12f, 10f, fill(feed.color("madeupFill")))
                cv.drawCircle(12f, 12f, 10f, stroke(c))
                val p = Path().apply {
                    moveTo(10f, 8f); lineTo(7f, 11f); lineTo(10f, 14f)
                    moveTo(7f, 11f); lineTo(13f, 11f)
                    arcTo(RectF(10f, 11f, 16f, 17f), -90f, 180f)
                    lineTo(11f, 17f)
                }
                cv.drawPath(p, stroke(c))
            }
            "now" -> {
                val c = feed.color("now")
                cv.drawCircle(12f, 12f, 10f, stroke(c))
                cv.drawCircle(12f, 12f, 4.5f, fill(c))
            }
            else -> cv.drawCircle(12f, 12f, 10f, stroke(feed.color("later")))
        }
        return b
    }

    /** Track plus the remaining part, from the top, clockwise. */
    fun ring(feed: WidgetFeed, fraction: Float, px: Int): Bitmap {
        val b = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
        val cv = Canvas(b)
        val w = px * 0.06f
        val r = RectF(w, w, px - w, px - w)
        cv.drawArc(r, 0f, 360f, false, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = feed.color("line"); style = Paint.Style.STROKE; strokeWidth = w
        })
        cv.drawArc(r, -90f, 360f * fraction.coerceIn(0f, 1f), false, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = feed.color("signal"); style = Paint.Style.STROKE; strokeWidth = w; strokeCap = Paint.Cap.ROUND
        })
        return b
    }
}
