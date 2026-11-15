package app.prayertimes.wear

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.animation.core.animateFloat
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.compose.LifecycleStartEffect
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.wear.compose.material3.Text
import java.time.LocalDate
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin

/** The home button the side pages share: a clock in a well circle (WatchMore board). */
@Composable
private fun HomeButton(modifier: Modifier, size: Int = 48, onClick: () -> Unit) {
    Box(
        modifier.size(size.dp).clip(CircleShape).background(W.well).clickable(onClick = onClick)
            .semantics { contentDescription = "Home" },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(Modifier.size((size / 2).dp)) {
            val s = this.size.width / 24f
            drawCircle(W.ink, 9f * s, Offset(12f * s, 12f * s), style = Stroke(2f * s))
            val hands = Path().apply { moveTo(12f * s, 7f * s); lineTo(12f * s, 12f * s); lineTo(15f * s, 14f * s) }
            drawPath(hands, W.ink, style = Stroke(2f * s, cap = StrokeCap.Round, join = StrokeJoin.Round))
        }
    }
}

/** A composable centred on a point, optionally turned about it. */
@Composable
private fun Anchored(x: Float, y: Float, turn: Float = 0f, content: @Composable BoxScope.() -> Unit) {
    // A rotated zero-size layer clips what it holds, so only turn when asked.
    val base = Modifier.offset(x.dp, y.dp).size(0.dp)
    Box(if (turn == 0f) base else base.graphicsLayer { rotationZ = turn }, contentAlignment = Alignment.Center) {
        Box(Modifier.wrapContentSize(unbounded = true), contentAlignment = Alignment.Center, content = content)
    }
}

private fun point(bearing: Float, radius: Float): Offset {
    val a = Math.toRadians(bearing.toDouble())
    return Offset(180f + radius * sin(a).toFloat(), 180f - radius * cos(a).toFloat())
}

/** Knows when the watch starts facing Qibla: in within 3 degrees, out beyond 6 (same as the phone). */
private class FacingTracker {
    var aligned = false
        private set

    fun update(turn: Float?): Boolean {
        if (turn == null) {
            aligned = false
            return false
        }
        val was = aligned
        aligned = if (aligned) abs(turn) <= 6f else abs(turn) <= 3f
        return aligned && !was
    }
}

/** Two firm pulses at full strength when Qibla comes into line (a single light tick was hard to feel). */
private fun tick(c: Context) {
    val v: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        c.getSystemService(VibratorManager::class.java)?.defaultVibrator
    } else {
        @Suppress("DEPRECATION") c.getSystemService(Vibrator::class.java)
    }
    v?.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 70, 80, 110), intArrayOf(0, 255, 0, 255), -1))
}

/** How well the compass is calibrated, as the sensor reports it. */
private fun accuracyWord(a: Int) = when (a) {
    SensorManager.SENSOR_STATUS_ACCURACY_HIGH -> "Good"
    SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM -> "Fair"
    SensorManager.SENSOR_STATUS_ACCURACY_LOW -> "Low"
    SensorManager.SENSOR_STATUS_UNRELIABLE -> "Poor"
    else -> "Checking"
}

/** The sideways figure 8 the user draws with the wrist, on a 24-unit square. */
private fun figureEight(s: Float): Path = Path().apply {
    moveTo(12f * s, 12f * s)
    cubicTo(15f * s, 6f * s, 22f * s, 6f * s, 22f * s, 12f * s)
    cubicTo(22f * s, 18f * s, 15f * s, 18f * s, 12f * s, 12f * s)
    cubicTo(9f * s, 6f * s, 2f * s, 6f * s, 2f * s, 12f * s)
    cubicTo(2f * s, 18f * s, 9f * s, 18f * s, 12f * s, 12f * s)
}

/**
 * Calibrate: tilt and turn the wrist in a figure 8 until the compass reports good accuracy. It reads the
 * magnetometer's own accuracy, so the state shown is the real one; it closes itself a moment after Good.
 */
@Composable
private fun CalibrateScreen(close: () -> Unit) {
    val ctx = LocalContext.current
    var accuracy by remember { mutableIntStateOf(-1) }
    DisposableEffect(Unit) {
        val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        val listener = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) { if (accuracy < 0) accuracy = e.accuracy }
            override fun onAccuracyChanged(s: Sensor?, acc: Int) { accuracy = acc }
        }
        if (sensor != null) sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
        onDispose { sm.unregisterListener(listener) }
    }
    val good = accuracy == SensorManager.SENSOR_STATUS_ACCURACY_HIGH
    LaunchedEffect(good) {
        if (good) {
            kotlinx.coroutines.delay(1500)
            close()
        }
    }
    val lap by androidx.compose.animation.core.rememberInfiniteTransition(label = "eight").animateFloat(
        0f, 1f, androidx.compose.animation.core.infiniteRepeatable(androidx.compose.animation.core.tween(3200, easing = androidx.compose.animation.core.LinearEasing)), label = "lap",
    )
    val tone = if (good) W.jamaat else W.signal
    run {
        Box(Modifier.fillMaxSize().background(W.bg), contentAlignment = Alignment.Center) {
            Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                Text("Calibrate compass", style = t(20, W.ink, FontWeight.SemiBold))
                Canvas(Modifier.size(width = 170.dp, height = 90.dp)) {
                    val s = size.width / 24f
                    val path = figureEight(s)
                    translate(0f, -6f * s + 2f) {
                        drawPath(path, W.track, style = Stroke(0.6f * s, cap = StrokeCap.Round))
                        val measure = androidx.compose.ui.graphics.PathMeasure().apply { setPath(path, false) }
                        val at = measure.getPosition(measure.length * lap)
                        drawCircle(tone, 1.4f * s, at)
                    }
                }
                Text(
                    if (good) "Calibrated" else "Turn your wrist in a figure 8",
                    style = t(18, tone, FontWeight.SemiBold), textAlign = TextAlign.Center,
                )
                Text(if (accuracy < 0) "Checking accuracy" else "Accuracy ${accuracyWord(accuracy).lowercase()}", style = t(17, W.ink2))
                Spacer(Modifier.height(8.dp))
                Box(
                    Modifier.width(128.dp).height(48.dp).clip(RoundedCornerShape(24.dp)).background(W.well)
                        .clickable(role = androidx.compose.ui.semantics.Role.Button, onClick = close),
                    contentAlignment = Alignment.Center,
                ) { Text("Done", style = t(18, W.ink, FontWeight.SemiBold)) }
            }
        }
    }
}

/**
 * Qibla (WatchMore board): a compass rose that turns with the wrist, a
 * degree ring, the Kaaba mark on it at the bearing, a fixed crosshair and
 * index. Index and mark go green and the watch ticks once when they meet.
 */
@Composable
fun QiblaScreen(f: Feed, active: Boolean = true, goHome: () -> Unit) {
    val ctx = LocalContext.current
    // The heading changes many times a second: it is read only while drawing, never in composition, so a turn
    // of the wrist redraws (and rotates a cached layer) without recomposing the screen.
    val heading = remember { mutableFloatStateOf(Float.NaN) }
    val tracker = remember { FacingTracker() }
    var aligned by remember { mutableStateOf(false) }
    val q = f.qiblaBearing.toFloat()
    var accuracy by remember { mutableIntStateOf(SensorManager.SENSOR_STATUS_ACCURACY_HIGH) }
    var calibrating by remember { mutableStateOf(false) }
    val sm = remember { ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager }
    val sensor = remember { sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) }
    // Listen only while the app is on screen and this page is (or is about to be) showing: the sensor
    // otherwise runs on with the screen off, or behind Home.
    LifecycleStartEffect(calibrating, active, q) {
        val m = FloatArray(9)
        val a = FloatArray(3)
        // Magnetic to true north for the place the times are for.
        val declination = GeomagneticField(f.lat.toFloat(), f.lon.toFloat(), 0f, System.currentTimeMillis()).declination
        val listener = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) {
                SensorManager.getRotationMatrixFromVector(m, e.values)
                SensorManager.getOrientation(m, a)
                val h = ((Math.toDegrees(a[0].toDouble()) + declination + 360) % 360).toFloat()
                heading.floatValue = h
                // Qibla is "ahead" when the crown side points at it: worn on the left wrist, 3 o'clock is where the hand points.
                if (tracker.update(((q - (h + 90f) + 540) % 360) - 180)) Haptics.qibla(ctx)
                if (tracker.aligned != aligned) aligned = tracker.aligned
            }

            override fun onAccuracyChanged(s: Sensor?, acc: Int) { accuracy = acc }
        }
        if (sensor != null && !calibrating && active) sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
        onStopOrDispose {
            sm.unregisterListener(listener)
            // The page stays composed behind Home: start fresh next time, so facing the Qibla on return buzzes
            // again and no old heading or green shows before the first reading.
            tracker.update(null)
            aligned = false
            heading.floatValue = Float.NaN
        }
    }
    fun h() = heading.floatValue.let { if (it.isNaN()) 0f else it }

    OnBoard {
        Box(Modifier.fillMaxSize().semantics { contentDescription = if (aligned) f.s("facing").ifEmpty { "Facing the Qibla" } else "Qibla ${q.toInt()} degrees" }) {
            // The dial, fixed.
            Canvas(Modifier.fillMaxSize()) {
                val c = Offset(180.dp.toPx(), 180.dp.toPx())
                val u = 1.dp.toPx()
                drawCircle(W.dial, 108f * u, c)
                drawCircle(W.well, 128f * u, c, style = Stroke(22f * u))
            }
            // The ticks, drawn once and turned as a layer; north on them points to true north.
            Spacer(
                Modifier.fillMaxSize().graphicsLayer { rotationZ = -h() }.drawWithCache {
                    val u = 1.dp.toPx()
                    val ink = W.ink
                    val ink2 = W.ink2
                    onDrawBehind {
                        for (b in 0 until 360 step 5) {
                            val big = b % 30 == 0
                            val inner = if (big) 120f else if (b % 15 == 0) 126f else 131f
                            val o = point(b.toFloat(), 139f)
                            val i = point(b.toFloat(), inner)
                            drawLine(
                                if (big) ink else ink2,
                                Offset(o.x * u, o.y * u), Offset(i.x * u, i.y * u),
                                strokeWidth = (if (big) 3f else 2f) * u, cap = StrokeCap.Round,
                            )
                        }
                    }
                },
            )
            Canvas(Modifier.fillMaxSize()) {
                val u = 1.dp.toPx()
                // The Kaaba mark rides the ring but is drawn upright, whatever way the ring has turned.
                val onRing = point(q - h(), 139f)
                drawKaaba(Offset(onRing.x, onRing.y), u, if (aligned) W.jamaat else W.signal, if (aligned) W.onJamaat else W.onSignal)
                // Fixed: the crown side (where the hand points) and the crosshair.
                val pointer = if (aligned) W.jamaat else W.ink
                drawLine(pointer, Offset(322f * u, 180f * u), Offset(348f * u, 180f * u), strokeWidth = 4f * u, cap = StrokeCap.Round)
                drawLine(W.ink, Offset(120f * u, 180f * u), Offset(240f * u, 180f * u), strokeWidth = 2.5f * u, cap = StrokeCap.Round)
                drawLine(W.ink, Offset(180f * u, 120f * u), Offset(180f * u, 240f * u), strokeWidth = 2.5f * u, cap = StrokeCap.Round)
            }
            // Numbers and points turn with the ring.
            Box(Modifier.fillMaxSize().graphicsLayer { rotationZ = -h() }) {
                for (b in 0 until 360 step 30) {
                    val p = point(b.toFloat(), 152f)
                    Anchored(p.x, p.y) { Text("$b", style = t(13, W.ink2, FontWeight.Medium)) }
                }
                val cardinals = listOf("N" to 0f, "E" to 90f, "S" to 180f, "W" to 270f)
                for ((name, b) in cardinals) {
                    val p = point(b, 92f)
                    Anchored(p.x, p.y) { Text(name, style = t(20, if (name == "N") W.amberText else W.ink, FontWeight.SemiBold)) }
                }
                for ((name, b) in listOf("NE" to 45f, "SE" to 135f, "SW" to 225f, "NW" to 315f)) {
                    val p = point(b, 84f)
                    Anchored(p.x, p.y) { Text(name, style = t(13, W.ink2, FontWeight.SemiBold)) }
                }
            }
            HomeButton(Modifier.offset(14.dp, 156.dp), onClick = goHome)
            CalibrateButton(Modifier.offset(22.dp, 212.dp), attention = accuracy <= SensorManager.SENSOR_STATUS_ACCURACY_LOW) { calibrating = true }
            if (sensor == null) {
                Text("No compass on this watch", style = t(16, W.missed), modifier = Modifier.align(Alignment.Center).offset(y = 40.dp))
            }
            if (calibrating) CalibrateScreen { calibrating = false }
        }
    }
}

/** The calibrate button, opposite the home button: a figure 8, amber while the compass reports low accuracy. */
@Composable
private fun CalibrateButton(modifier: Modifier, attention: Boolean, onClick: () -> Unit) {
    Box(
        modifier.size(48.dp).clip(CircleShape).background(W.well)
            .then(if (attention) Modifier.border(2.dp, W.signal, CircleShape) else Modifier)
            .clickable(role = androidx.compose.ui.semantics.Role.Button, onClick = onClick)
            .semantics { contentDescription = "Calibrate compass" },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(Modifier.size(28.dp)) {
            drawPath(figureEight(size.width / 24f), if (attention) W.signal else W.ink, style = Stroke(2.2f * (size.width / 24f), cap = StrokeCap.Round))
        }
    }
}

/** The Kaaba mark: a disc with a small cube, in the ring's turned space. */
private fun DrawScope.drawKaaba(at: Offset, u: Float, fill: Color, ink: Color) {
    val c = Offset(at.x * u, at.y * u)
    drawCircle(W.bg, 19f * u, c)
    drawCircle(fill, 16f * u, c)
    val cube = Path().apply {
        moveTo(c.x - 8f * u, c.y - 6f * u); lineTo(c.x, c.y - 9f * u); lineTo(c.x + 8f * u, c.y - 6f * u)
        lineTo(c.x + 8f * u, c.y + 4f * u); lineTo(c.x, c.y + 7f * u); lineTo(c.x - 8f * u, c.y + 4f * u); close()
    }
    val stroke = Stroke(2f * u, cap = StrokeCap.Round, join = StrokeJoin.Round)
    drawPath(cube, ink, style = stroke)
    val band = Path().apply { moveTo(c.x - 8f * u, c.y - 2f * u); lineTo(c.x, c.y + 1f * u); lineTo(c.x + 8f * u, c.y - 2f * u) }
    drawPath(band, ink, style = stroke)
}
