package app.prayertimes.wear

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.wear.compose.foundation.lazy.ScalingLazyColumn
import androidx.wear.compose.foundation.lazy.ScalingLazyListScope
import androidx.wear.compose.foundation.lazy.rememberScalingLazyListState
import androidx.wear.compose.material3.Text
import androidx.wear.compose.navigation.SwipeDismissableNavHost
import androidx.wear.compose.navigation.composable
import androidx.wear.compose.navigation.rememberSwipeDismissableNavController
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WatchStore.load(this)
        WatchStore.sendPending(this)
        val start = intent?.getStringExtra("screen") ?: "home"
        setContent { WatchApp(start) }
    }
}

/** Re-reads the clock each minute, on the minute. */
@Composable
fun rememberNow(): Long {
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(Unit) {
        while (true) {
            delay(60_000 - now % 60_000 + 50)
            now = System.currentTimeMillis()
        }
    }
    return now
}

@Composable
fun WatchApp(start: String) {
    val nav = rememberSwipeDismissableNavController()
    val feed by WatchStore.feed.collectAsState()
    val now = rememberNow()
    Box(Modifier.fillMaxSize().background(W.bg)) {
        val f = feed
        if (f == null) {
            Message("Open Prayer times on your phone once to send the times to the watch.")
            return@Box
        }
        SwipeDismissableNavHost(navController = nav, startDestination = start) {
            composable("home") { Home(f, now, nav::navigate) }
            composable("mark") { MarkScreen(f, now) { nav.popBackStack() } }
            composable("today") { TodayScreen(f, now) }
            composable("week") { WeekScreen(f) }
            composable("makeup") { MakeUpScreen(f) }
            composable("qibla") { QiblaScreen(f) }
            composable("hijri") { HijriScreen(f) }
        }
    }
}

private fun t(size: Int, color: Color = W.ink, weight: FontWeight = FontWeight.Normal, family: FontFamily = W.plex) =
    TextStyle(fontSize = size.sp, color = color, fontWeight = weight, fontFamily = family)

@Composable
private fun Message(text: String) {
    Box(Modifier.fillMaxSize().padding(28.dp), contentAlignment = Alignment.Center) {
        Text(text, style = t(14, W.ink2), textAlign = TextAlign.Center)
    }
}

/** A list that narrows toward the top and bottom of the round screen. */
@Composable
private fun RoundList(content: ScalingLazyListScope.() -> Unit) {
    ScalingLazyColumn(
        state = rememberScalingLazyListState(),
        modifier = Modifier.fillMaxSize(),
        // Start at the top, inside the round screen's safe area.
        autoCentering = null,
        contentPadding = PaddingValues(top = 26.dp, bottom = 40.dp, start = 8.dp, end = 8.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(6.dp),
        content = content,
    )
}

/** Prayer names: Nastaliq for Urdu, Plex for English. */
@Composable
private fun Name(text: String, size: Int, color: Color = W.ink) {
    val urdu = text.any { it in '؀'..'ۿ' }
    Text(text, style = if (urdu) t(size, color, family = W.nastaliq).copy(lineHeight = (size * 1.9).sp) else t(size - 2, color, FontWeight.SemiBold))
}

/** The one primary button per screen (jamaat green). */
@Composable
private fun Primary(label: String, onClick: () -> Unit) {
    Box(
        Modifier.fillMaxWidth(0.8f).heightIn(min = 48.dp).clip(RoundedCornerShape(24.dp)).background(W.jamaat).clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) { Text(label, style = t(15, W.onJamaat, FontWeight.SemiBold), maxLines = 1, overflow = TextOverflow.Ellipsis) }
}

@Composable
private fun Chip(label: String, onClick: () -> Unit, leading: (@Composable () -> Unit)? = null, sub: String? = null) {
    Row(
        Modifier.fillMaxWidth(0.9f).heightIn(min = 48.dp).clip(RoundedCornerShape(24.dp)).background(W.well).clickable(onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (leading != null) {
            leading()
            Spacer(Modifier.width(10.dp))
        }
        Column(Modifier.weight(1f)) {
            Text(label, style = t(15, W.ink, FontWeight.SemiBold), maxLines = 1, overflow = TextOverflow.Ellipsis)
            if (sub != null) Text(sub, style = t(12, W.ink2), maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
    }
}

/** Home (WatchApp board): the prayer now, its jamaat and silence, the next two, Prayed. */
@Composable
fun Home(f: Feed, now: Long, go: (String) -> Unit) {
    val ctx = LocalContext.current
    val hero = f.hero(now) ?: return Message(f.s("noPhone"))
    val target = f.markTarget(now)
    RoundList {
        item {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Name(hero.name, 30)
                if (hero.name != hero.nameEn) Text(hero.nameEn, style = t(12, W.ink2))
            }
        }
        f.markOf(hero)?.let { m ->
            item {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Glyph(m, 18.dp)
                    Spacer(Modifier.width(6.dp))
                    Text(f.label(m), style = t(13, W.jamaat, FontWeight.SemiBold))
                }
            }
        }
        item {
            val line = if (hero.jamaat != null && hero.jamaat > now) {
                f.s("jamaatIn").replace("{time}", f.digits(hero.jamaatLabel)).replace("{minutes}", f.minutes(hero.jamaat - now))
            } else if (now < hero.start) {
                f.s("startsIn").replace("{time}", f.digits(hero.startLabel)).replace("{minutes}", f.minutes(hero.start - now))
            } else {
                f.label(f.status(hero, now)).takeIf { f.markOf(hero) != null } ?: f.s("adhanAt").replace("{time}", f.digits(hero.startLabel))
            }
            Text(line, style = t(15, W.signal, FontWeight.SemiBold), textAlign = TextAlign.Center)
        }
        if (hero.silentFrom != null && hero.silentFrom > now) {
            item { Text(f.s("silentFrom").replace("{time}", f.digits(hero.silentFromLabel)), style = t(12, W.ink2)) }
        }
        if (target != null) item { Primary(f.s("prayed")) { if (f.oneTap) { WatchStore.mark(ctx, target.key, f.decide(target, now)) } else go("mark") } }
        for (n in f.after(hero)) {
            item {
                Row(Modifier.fillMaxWidth(0.72f), verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.weight(1f)) { Name(n.name, 17) }
                    Column(horizontalAlignment = Alignment.End) {
                        Text(f.s("adhanAt").replace("{time}", f.digits(n.startLabel)), style = t(11, W.ink2))
                        if (n.jamaat != null) Text(f.digits(n.jamaatLabel), style = t(15, W.ink, FontWeight.SemiBold))
                    }
                }
            }
        }
        item { Chip(f.s("today"), { go("today") }) }
        item { Chip(f.s("thisWeek"), { go("week") }, sub = f.weekSummary) }
        if (f.owed.isNotEmpty()) item { Chip(f.s("toMakeUp"), { go("makeup") }, sub = "${f.owed.size}") }
        item { Chip(f.s("qibla"), { go("qibla") }, sub = f.digits("${f.qiblaBearing.roundToInt()}°")) }
        f.hijriMonth?.let { m -> item { Chip(m.title, { go("hijri") }, sub = f.today(now)?.hijri) } }
    }
}

/** How did you pray (WatchMark board). */
@Composable
fun MarkScreen(f: Feed, now: Long, done: () -> Unit) {
    val ctx = LocalContext.current
    val p = f.markTarget(now) ?: return Message(f.s("synced"))
    RoundList {
        item { Text(f.s("howDidYouPray"), style = t(13, W.ink2)) }
        item { Name(p.name, 24) }
        for (choice in f.choices(p, now)) {
            item {
                Chip(f.label(choice), {
                    WatchStore.mark(ctx, p.key, choice)
                    done()
                }, leading = { Glyph(choice, 24.dp) })
            }
        }
        item { Text(f.s("swipeCancel"), style = t(11, W.ink2)) }
    }
}

@Composable
fun TodayScreen(f: Feed, now: Long) {
    val day = f.today(now) ?: return
    RoundList {
        item { Text(day.label, style = t(13, W.ink2)) }
        for (p in day.prayers) {
            item {
                val isNow = now >= p.start && now < p.end
                Row(
                    Modifier.fillMaxWidth(0.88f).clip(RoundedCornerShape(16.dp)).background(if (isNow) W.well else Color.Transparent)
                        .padding(horizontal = 10.dp, vertical = 2.dp)
                        .semantics { contentDescription = "${p.nameEn} ${p.startLabel}, jamaat ${p.jamaatLabel}" },
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Glyph(f.status(p, now), 18.dp)
                    Spacer(Modifier.width(8.dp))
                    Box(Modifier.weight(1f)) { Name(p.name, 17) }
                    Text(f.digits(p.startLabel), style = t(12, W.ink2))
                    Spacer(Modifier.width(8.dp))
                    Text(f.digits(p.jamaatLabel), style = t(14, W.ink, FontWeight.SemiBold))
                }
            }
        }
    }
}

/** This week (WatchDay board): five glyphs a day, a week of days. */
@Composable
fun WeekScreen(f: Feed) {
    RoundList {
        item { Text(f.s("thisWeek"), style = t(14, W.ink, FontWeight.SemiBold)) }
        item { Text(f.weekSummary, style = t(11, W.ink2), textAlign = TextAlign.Center) }
        item {
            Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                for (d in f.week) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(3.dp)) {
                        Text(d.letter, style = t(11, if (d.today) W.signal else W.ink2, FontWeight.SemiBold))
                        for (s in d.statuses) Glyph(s, 16.dp)
                    }
                }
            }
        }
    }
}

/** To make up (WatchMark board, second half). */
@Composable
fun MakeUpScreen(f: Feed) {
    val ctx = LocalContext.current
    RoundList {
        item { Text(f.s("toMakeUp"), style = t(14, W.ink, FontWeight.SemiBold)) }
        if (f.owed.isEmpty()) {
            item { Text(f.s("nothingOwed"), style = t(12, W.ink2)) }
        } else {
            item { Text(f.s("markMadeUp"), style = t(11, W.ink2)) }
        }
        for (o in f.owed) {
            item { Chip(o.name, { WatchStore.mark(ctx, o.key, "madeup") }, leading = { Glyph("missed", 22.dp) }, sub = o.label) }
        }
    }
}

/** Qibla on the watch (WatchMore board): a dial that turns with the wrist. */
@Composable
fun QiblaScreen(f: Feed) {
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
    val diff = ((q - h + 540) % 360) - 180
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize().padding(14.dp).rotate(-h)) {
            val r = size.minDimension / 2
            val c = Offset(size.width / 2, size.height / 2)
            drawCircle(W.well, r, c)
            for (b in 0 until 360 step 15) {
                val rad = Math.toRadians(b.toDouble())
                val o = Offset((c.x + r * sin(rad)).toFloat(), (c.y - r * cos(rad)).toFloat())
                val i = Offset((c.x + (r - if (b % 90 == 0) 14 else 7) * sin(rad)).toFloat(), (c.y - (r - if (b % 90 == 0) 14 else 7) * cos(rad)).toFloat())
                drawLine(if (b == 0) W.missed else W.ink2, i, o, 3f)
            }
            val qr = Math.toRadians(q.toDouble())
            drawLine(if (abs(diff) <= 3) W.jamaat else W.signal, c, Offset((c.x + (r - 20) * sin(qr)).toFloat(), (c.y - (r - 20) * cos(qr)).toFloat()), 8f)
        }
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(f.digits("${q.roundToInt()}°"), style = t(22, W.ink, FontWeight.SemiBold))
            Text(
                when {
                    heading == null -> f.s("qibla")
                    abs(diff) <= 3 -> f.s("facing")
                    diff < 0 -> f.s("turnLeft").replace("{deg}", f.digits("${abs(diff).roundToInt()}"))
                    else -> f.s("turnRight").replace("{deg}", f.digits("${abs(diff).roundToInt()}"))
                },
                style = t(12, if (heading != null && abs(diff) <= 3) W.jamaat else W.ink2),
            )
        }
        // The watch's top: a fixed index.
        Box(Modifier.align(Alignment.TopCenter).padding(top = 6.dp).size(8.dp).clip(CircleShape).background(W.ink))
    }
}

/** The Hijri month (WatchMore board), today in amber, white days marked. */
@Composable
fun HijriScreen(f: Feed) {
    val m = f.hijriMonth ?: return
    Column(Modifier.fillMaxSize().padding(horizontal = 24.dp, vertical = 22.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(m.title, style = t(14, W.ink, FontWeight.SemiBold))
        Text(m.sub, style = t(10, W.ink2))
        Spacer(Modifier.height(4.dp))
        Row { for (l in m.letters) Text(l, style = t(10, W.ink2), modifier = Modifier.width(22.dp), textAlign = TextAlign.Center) }
        val cells = List(m.lead) { 0 } + (1..m.length)
        for (row in cells.chunked(7)) {
            Row {
                for (d in row) {
                    val today = d == m.today
                    Box(
                        Modifier.size(22.dp).clip(CircleShape).background(if (today) W.signal else Color.Transparent),
                        contentAlignment = Alignment.Center,
                    ) {
                        if (d > 0) {
                            Text(
                                f.digits("$d"),
                                style = t(10, if (today) W.onSignal else if (d in 13..15) W.signal else W.ink, if (today) FontWeight.SemiBold else FontWeight.Normal),
                            )
                        }
                    }
                }
            }
        }
    }
}
