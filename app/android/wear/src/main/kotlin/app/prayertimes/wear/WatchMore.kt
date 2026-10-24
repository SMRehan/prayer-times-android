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
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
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

/** One small tick when Qibla comes into line. */
private fun tick(c: Context) {
    val v: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        c.getSystemService(VibratorManager::class.java)?.defaultVibrator
    } else {
        @Suppress("DEPRECATION") c.getSystemService(Vibrator::class.java)
    }
    v?.vibrate(VibrationEffect.createPredefined(VibrationEffect.EFFECT_TICK))
}

/**
 * Qibla (WatchMore board): a compass rose that turns with the wrist, a
 * degree ring, the Kaaba mark on it at the bearing, a fixed crosshair and
 * index. Index and mark go green and the watch ticks once when they meet.
 */
@Composable
fun QiblaScreen(f: Feed, goHome: () -> Unit) {
    val ctx = LocalContext.current
    var heading by remember { mutableStateOf<Float?>(null) }
    DisposableEffect(Unit) {
        val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val m = FloatArray(9)
        val a = FloatArray(3)
        // Magnetic to true north for the place the times are for.
        val declination = GeomagneticField(f.lat.toFloat(), f.lon.toFloat(), 0f, System.currentTimeMillis()).declination
        val listener = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) {
                SensorManager.getRotationMatrixFromVector(m, e.values)
                SensorManager.getOrientation(m, a)
                heading = ((Math.toDegrees(a[0].toDouble()) + declination + 360) % 360).toFloat()
            }

            override fun onAccuracyChanged(s: Sensor?, acc: Int) {}
        }
        if (sensor != null) sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
        onDispose { sm.unregisterListener(listener) }
    }
    val q = f.qiblaBearing.toFloat()
    val h = heading ?: 0f
    val tracker = remember { FacingTracker() }
    val started = tracker.update(heading?.let { ((q - it + 540) % 360) - 180 })
    LaunchedEffect(started) { if (started) tick(ctx) }
    val aligned = tracker.aligned

    OnBoard {
        Box(Modifier.fillMaxSize().semantics { contentDescription = if (aligned) "Facing Qibla" else "Qibla ${q.toInt()} degrees" }) {
            // The ring turns; north on it points to true north.
            Canvas(Modifier.fillMaxSize()) {
                val c = Offset(180.dp.toPx(), 180.dp.toPx())
                val u = 1.dp.toPx()
                drawCircle(W.dial, 108f * u, c)
                drawCircle(W.well, 128f * u, c, style = Stroke(22f * u))
                rotate(-h, pivot = c) {
                    for (b in 0 until 360 step 5) {
                        val big = b % 30 == 0
                        val inner = if (big) 120f else if (b % 15 == 0) 126f else 131f
                        val o = point(b.toFloat(), 139f)
                        val i = point(b.toFloat(), inner)
                        drawLine(
                            if (big) W.ink else W.ink2,
                            Offset(o.x * u, o.y * u), Offset(i.x * u, i.y * u),
                            strokeWidth = (if (big) 3f else 2f) * u, cap = StrokeCap.Round,
                        )
                    }
                    drawKaaba(point(q, 139f), u, if (aligned) W.jamaat else W.signal, if (aligned) W.onJamaat else W.onSignal)
                }
                // Fixed: the watch's own direction and the crosshair.
                val pointer = if (aligned) W.jamaat else W.ink
                drawLine(pointer, Offset(180f * u, 14f * u), Offset(180f * u, 40f * u), strokeWidth = 4f * u, cap = StrokeCap.Round)
                drawLine(W.ink, Offset(120f * u, 180f * u), Offset(240f * u, 180f * u), strokeWidth = 2.5f * u, cap = StrokeCap.Round)
                drawLine(W.ink, Offset(180f * u, 120f * u), Offset(180f * u, 240f * u), strokeWidth = 2.5f * u, cap = StrokeCap.Round)
            }
            // Numbers and points turn with the ring.
            Box(Modifier.fillMaxSize().graphicsLayer { rotationZ = -h }) {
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

/**
 * The Hijri month (WatchMore board): each day's Hijri and Gregorian number
 * together, a dot on fast days, today filled, and a rail to move to the
 * last or next month.
 */
@Composable
fun HijriScreen(f: Feed, goHome: () -> Unit) {
    val pages = f.hijriPages
    if (pages.isEmpty()) return Message(f.s("noPhone"))
    var index by remember { mutableIntStateOf(if (pages.size > 1) 1 else 0) }
    val m = pages[index.coerceIn(0, pages.size - 1)]
    val first = runCatching { LocalDate.parse(m.first) }.getOrNull()
    OnBoard {
        Box(Modifier.fillMaxSize()) {
            Column(Modifier.offset(0.dp, 30.dp).fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(m.title, style = t(18, W.ink, FontWeight.SemiBold))
                Text(m.sub, style = t(14, W.ink2))
            }
            Row(Modifier.offset(66.dp, 94.dp), horizontalArrangement = Arrangement.spacedBy(2.dp)) {
                for (d in listOf("Su", "Mo", "Tu", "We", "Th", "Fr", "Sa")) {
                    Text(d, style = t(12, W.ink2, FontWeight.SemiBold), modifier = Modifier.width(30.dp), textAlign = TextAlign.Center)
                }
            }
            Column(Modifier.offset(66.dp, 116.dp)) {
                val cells = List(m.lead) { 0 } + (1..m.length)
                for (week in cells.chunked(7)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(2.dp)) {
                        for (n in week) {
                            val today = n == m.today
                            val wd = ((m.lead + n - 1) % 7)
                            val fast = n > 0 && !today && (wd == 1 || wd == 4 || n in 13..15)
                            Box(
                                Modifier.width(30.dp).height(36.dp).clip(RoundedCornerShape(12.dp)).background(if (today) W.jamaat else Color.Transparent),
                                contentAlignment = Alignment.Center,
                            ) {
                                if (n > 0) {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Text(f.digits("$n"), style = t(15, if (today) W.onJamaat else W.ink, FontWeight.SemiBold))
                                        Text(
                                            f.digits("${first?.plusDays((n - 1).toLong())?.dayOfMonth ?: ""}"),
                                            style = t(12, if (today) W.onJamaat else W.ink2),
                                        )
                                    }
                                    if (fast) Box(Modifier.align(Alignment.TopEnd).padding(top = 2.dp, end = 3.dp).size(6.dp).clip(CircleShape).background(W.jamaat))
                                }
                            }
                        }
                    }
                }
            }
            Column(Modifier.offset(8.dp, 104.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                pages.forEachIndexed { i, p ->
                    val current = i == index
                    Box(
                        Modifier.clip(RoundedCornerShape(12.dp)).background(if (current) W.jamaat else Color.Transparent)
                            .clickable { index = i }.padding(horizontal = 8.dp, vertical = 8.dp),
                    ) { Text(p.abbr, style = t(13, if (current) W.onJamaat else W.ink2, FontWeight.SemiBold)) }
                }
            }
            HomeButton(Modifier.offset(158.dp, 296.dp), size = 44, onClick = goHome)
        }
    }
}

/**
 * The day (WatchCountdown board): a 24-hour ring, noon at the top, with
 * sunrise and sunset, the five prayer starts and the sun now; below it the
 * prayer on now with the time to its jamaat, and the next one.
 */
@Composable
fun DayScreen(f: Feed, now: Long) {
    val day = f.today(now) ?: return
    val ps = day.prayers
    if (ps.size < 5) return
    val dayStart = day.dayStart
    fun hours(t: Long) = (t - dayStart) / 3_600_000f
    val sunrise = hours(ps[0].end)
    val sunset = hours(ps[3].start)
    val nowH = hours(now)
    val cur = f.current(now)
    val first = cur ?: f.hero(now) ?: return
    val second = f.after(first, 1).firstOrNull()
    run {
        Box(Modifier.fillMaxSize()) {
            Canvas(Modifier.fillMaxSize()) {
                val u = 1.dp.toPx()
                val c = Offset(180f * u, 180f * u)
                val radius = 162f * u
                fun at(h: Float): Offset {
                    val a = Math.toRadians(((h - 12f) * 15f).toDouble())
                    return Offset(c.x + radius * sin(a).toFloat(), c.y - radius * cos(a).toFloat())
                }
                val topLeft = Offset(c.x - radius, c.y - radius)
                val box = Size(radius * 2, radius * 2)
                drawArc(W.track, 0f, 360f, false, topLeft, box, style = Stroke(4f * u))
                val upTo = minOf(nowH, sunset)
                if (upTo > sunrise) {
                    drawArc(W.ink2, -90f + (sunrise - 12f) * 15f, (upTo - sunrise) * 15f, false, topLeft, box, style = Stroke(4f * u, cap = StrokeCap.Round))
                }
                for (p in ps) {
                    val o = at(hours(p.start))
                    drawCircle(W.bg, 5.5f * u, o)
                    drawCircle(W.ink2, 3.5f * u, o)
                }
                for ((h, rising) in listOf(sunrise to true, sunset to false)) {
                    val o = at(h)
                    drawCircle(W.bg, 14f * u, o)
                    drawCircle(W.ink2, 14f * u, o, style = Stroke(2f * u))
                    val sun = Path().apply {
                        moveTo(o.x - 6f * u, o.y + 4f * u)
                        arcTo(androidx.compose.ui.geometry.Rect(o.x - 6f * u, o.y - 2f * u, o.x + 6f * u, o.y + 10f * u), 180f, 180f, false)
                        close()
                    }
                    drawPath(sun, W.ink2)
                    if (rising) {
                        drawLine(W.ink2, Offset(o.x, o.y - 6f * u), Offset(o.x, o.y - 9f * u), 1.8f * u, StrokeCap.Round)
                    } else {
                        drawLine(W.ink2, Offset(o.x - 8f * u, o.y + 7f * u), Offset(o.x + 8f * u, o.y + 7f * u), 1.8f * u, StrokeCap.Round)
                    }
                }
                val n = at(nowH)
                drawCircle(W.bg, 12f * u, n)
                drawCircle(if (nowH in sunrise..sunset) W.signal else W.ink2, 9f * u, n)
            }
            Column(Modifier.align(Alignment.Center).width(240.dp)) {
                DayRow(f, first, now, first = true, current = cur != null)
                Box(Modifier.fillMaxWidth().height(1.5.dp).background(W.track))
                if (second != null) DayRow(f, second, now, first = false, current = false)
            }
        }
    }
}

@Composable
private fun DayRow(f: Feed, p: Prayer, now: Long, first: Boolean, current: Boolean) {
    // First row: what to act on. Counts to jamaat while it is ahead, to the start if the prayer has not begun, else to the end.
    // The next row counts to its jamaat (its start is the first row's end, which would repeat).
    val target = when {
        p.jamaat != null && p.jamaat > now -> p.jamaat
        p.start > now -> p.start
        else -> p.end
    }
    val sub1 = when {
        first && current && p.jamaat != null -> f.s("dayJamaat").replace("{time}", f.digits(p.jamaatLabel))
        p.jamaat != null -> f.s("dayJamaat").replace("{time}", f.digits(p.jamaatLabel))
        else -> f.s("dayStarts").replace("{time}", f.digits(p.startLabel))
    }
    val sub2 = when {
        first && current && now < p.lateAt && p.prefLabel.isNotEmpty() -> f.s("dayPreferred").replace("{time}", f.digits(p.prefLabel))
        !first || !current -> f.s("dayStarts").replace("{time}", f.digits(p.startLabel))
        else -> ""
    }
    Row(
        Modifier.fillMaxWidth().heightIn(min = 92.dp).padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Column {
            Name(p.name, 28)
            Text(sub1, style = t(15, W.ink), maxLines = 1)
            if (sub2.isNotEmpty()) Text(sub2, style = t(14, W.ink2), maxLines = 1)
        }
        Box(
            Modifier.clip(RoundedCornerShape(50)).background(if (first) W.signal else Color.Transparent)
                .then(if (first) Modifier else Modifier.border(1.5.dp, W.track, RoundedCornerShape(50)))
                .padding(horizontal = 12.dp, vertical = 5.dp),
        ) {
            Text(f.minutes(target - now), style = t(20, if (first) W.onSignal else W.ink, FontWeight.SemiBold), maxLines = 1)
        }
    }
}
