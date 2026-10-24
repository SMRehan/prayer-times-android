package app.prayertimes.wear

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/** The watch's own dark set (DESIGN.md §12): Black theme glyphs, watch surfaces. */
object W {
    val bg = Color(0xFF213B34) // the app's brand green, oklch(33% 0.035 175)
    val well = Color(0xFF334E47) // oklch(40% 0.035 175)
    val ink = Color(0xFFF0F7F4) // onBrand
    val ink2 = Color(0xFFC5D5CF) // onBrand2
    val line = Color(0xFF475E57)
    val track = Color(0xFF475E57) // oklch(46% 0.03 175)
    val dial = Color(0xFF182D27) // the compass face, oklch(28% 0.035 175)
    val btn = Color(0xFFF0F7F4)
    val btnInk = Color(0xFF142F28)
    val signal = Color(0xFFEDBB64)
    val onSignal = Color(0xFF281D0F)
    val now = Color(0xFFE9B452)
    val jamaat = Color(0xFF71BD9D)
    val onJamaat = Color(0xFF081511)
    val late = Color(0xFFE9B452)
    val lateFill = Color(0xFF63471C)
    val missed = Color(0xFFEF806F)
    val madeup = Color(0xFFC5D5CF)
    val later = Color(0xFF98A9A4)

    val nastaliq = FontFamily(Font(R.font.nastaliq))
    val plex = FontFamily(Font(R.font.plex), Font(R.font.plex_semibold, FontWeight.SemiBold))
}

/** One status glyph, the same shapes as the phone (status_glyph.dart). */
@Composable
fun Glyph(status: String, size: Dp = 20.dp, modifier: Modifier = Modifier) {
    Canvas(modifier.size(size)) {
        val s = this.size.width / 24f
        fun o(x: Float, y: Float) = Offset(x * s, y * s)
        fun stroke(w: Float = 2f) = Stroke(width = w * s, cap = StrokeCap.Round)
        val c = o(12f, 12f)
        when (status) {
            "jamaat" -> {
                drawCircle(W.jamaat, 11f * s, c)
                val dome = Path().apply {
                    moveTo(8.4f * s, 17.2f * s); lineTo(8.4f * s, 13.9f * s)
                    arcTo(Rect(8.4f * s, 10.3f * s, 15.6f * s, 17.5f * s), 180f, 180f, false)
                    lineTo(15.6f * s, 17.2f * s); close()
                }
                drawPath(dome, W.onJamaat)
                val st = 1.6f * s
                drawLine(W.onJamaat, o(12f, 6.6f), o(12f, 8.9f), st, StrokeCap.Round)
                drawLine(W.onJamaat, o(6.3f, 17.2f), o(6.3f, 11.8f), st, StrokeCap.Round)
                drawLine(W.onJamaat, o(17.7f, 17.2f), o(17.7f, 11.8f), st, StrokeCap.Round)
                drawLine(W.onJamaat, o(4.8f, 17.4f), o(19.2f, 17.4f), st, StrokeCap.Round)
            }
            "ontime" -> {
                drawCircle(W.jamaat, 10f * s, c, style = stroke())
                drawPath(Path().apply { moveTo(7.5f * s, 12.5f * s); lineTo(10.5f * s, 15.5f * s); lineTo(16.5f * s, 9f * s) }, W.jamaat, style = stroke(2.2f))
            }
            "late" -> {
                drawCircle(W.lateFill, 10f * s, c)
                drawCircle(W.late, 10f * s, c, style = stroke())
                drawPath(Path().apply { moveTo(12f * s, 7f * s); lineTo(12f * s, 12f * s); lineTo(15f * s, 14f * s) }, W.late, style = stroke())
            }
            "missed" -> {
                drawCircle(W.missed, 10f * s, c, style = Stroke(2f * s, pathEffect = PathEffect.dashPathEffect(floatArrayOf(3f * s, 3f * s))))
                drawLine(W.missed, o(9f, 9f), o(15f, 15f), 2f * s, StrokeCap.Round)
                drawLine(W.missed, o(15f, 9f), o(9f, 15f), 2f * s, StrokeCap.Round)
            }
            "madeup" -> {
                drawCircle(W.madeup, 10f * s, c, style = stroke())
                val p = Path().apply {
                    moveTo(10f * s, 8f * s); lineTo(7f * s, 11f * s); lineTo(10f * s, 14f * s)
                    moveTo(7f * s, 11f * s); lineTo(13f * s, 11f * s)
                    arcTo(Rect(10f * s, 11f * s, 16f * s, 17f * s), -90f, 180f, false)
                    lineTo(11f * s, 17f * s)
                }
                drawPath(p, W.madeup, style = stroke())
            }
            "now" -> {
                drawCircle(W.now, 10f * s, c, style = stroke())
                drawCircle(W.now, 4.5f * s, c)
            }
            "" -> {}
            else -> drawCircle(W.later, 10f * s, c, style = stroke())
        }
    }
}
