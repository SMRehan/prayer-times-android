package app.prayertimes.wear

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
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
import org.json.JSONObject

/**
 * The watch's colours are the phone's: the feed carries the palette of the theme in use (light or dark,
 * following the phone's dark mode), and [apply] swaps it in. Until a feed arrives these are the Night theme.
 * Each is state, so what reads it redraws when the theme changes.
 */
object W {
    var isDark by mutableStateOf(true)
        private set
    var bg by mutableStateOf(Color.Black)
        private set
    var well by mutableStateOf(Color(0xFF1D2624))
        private set
    var ink by mutableStateOf(Color(0xFFE3EAE7))
        private set
    var ink2 by mutableStateOf(Color(0xFFA8B4AF))
        private set
    var line by mutableStateOf(Color(0xFF2A3230))
        private set
    var track by mutableStateOf(Color(0xFF374D47))
        private set
    var dial by mutableStateOf(Color(0xFF161F1C))
        private set
    var btn by mutableStateOf(Color(0xFF71BD9D))
        private set
    var btnInk by mutableStateOf(Color(0xFF0C1915))
        private set
    var signal by mutableStateOf(Color(0xFFEDBB64))
        private set
    /** Amber for text: the bright amber is for fills and marks, this one keeps contrast on a light face. */
    var amberText by mutableStateOf(Color(0xFFEDBB64))
        private set
    var onSignal by mutableStateOf(Color(0xFF281D0F))
        private set
    var now by mutableStateOf(Color(0xFFE9B452))
        private set
    var jamaat by mutableStateOf(Color(0xFF71BD9D))
        private set
    var onJamaat by mutableStateOf(Color(0xFF0C1915))
        private set
    var late by mutableStateOf(Color(0xFFE9B452))
        private set
    var lateFill by mutableStateOf(Color(0xFF4A330F))
        private set
    var missed by mutableStateOf(Color(0xFFEF806F))
        private set
    var madeup by mutableStateOf(Color(0xFFA8B4AF))
        private set
    var later by mutableStateOf(Color(0xFF6F7A77))
        private set

    val nastaliq = FontFamily(Font(R.font.nastaliq))
    val plex = FontFamily(Font(R.font.plex), Font(R.font.plex_semibold, FontWeight.SemiBold))

    /** Takes the feed's `colors` (hex strings from the phone's palette); anything missing keeps its value. */
    fun apply(c: JSONObject?) {
        if (c == null) return
        fun pick(key: String, current: Color): Color =
            c.optString(key).takeIf { it.startsWith("#") }?.let { runCatching { Color(android.graphics.Color.parseColor(it)) }.getOrNull() } ?: current
        isDark = c.optBoolean("isDark", isDark)
        // Dark is true black (OLED); light follows the theme.
        bg = if (isDark) Color.Black else pick("bg", bg)
        well = pick("sunken", well)
        ink = pick("ink", ink)
        ink2 = pick("ink2", ink2)
        line = pick("line", line)
        track = pick("ring", pick("track", track))
        dial = pick("surface", dial)
        btn = pick("control", btn)
        btnInk = pick("onControl", btnInk)
        signal = pick("signal", signal)
        amberText = pick("prefText", amberText)
        onSignal = pick("onSignal", onSignal)
        now = pick("now", now)
        jamaat = pick("jamaat", jamaat)
        onJamaat = pick("onJamaat", onJamaat)
        late = pick("late", late)
        lateFill = pick("lateFill", lateFill)
        missed = pick("missed", missed)
        madeup = pick("madeup", madeup)
        later = pick("later", later)
    }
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
