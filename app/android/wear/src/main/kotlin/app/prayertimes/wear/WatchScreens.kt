package app.prayertimes.wear

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.ui.graphics.graphicsLayer
import kotlin.math.roundToInt
import androidx.compose.ui.unit.IntOffset
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.foundation.pager.PagerState
import androidx.compose.foundation.pager.VerticalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.wear.compose.foundation.BasicSwipeToDismissBox
import androidx.wear.compose.material3.Text
import kotlinx.coroutines.launch
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.foundation.focusable
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.input.rotary.onRotaryScrollEvent
import androidx.compose.ui.semantics.Role
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin

/**
 * The boards are drawn on a 360-unit circle, so 1dp here is 1/360 of the
 * screen's width, whatever the watch. Text keeps the user's font scale.
 */
@Composable
fun OnBoard(content: @Composable () -> Unit) {
    val density = LocalDensity.current
    val widthPx = LocalConfiguration.current.screenWidthDp * density.density
    CompositionLocalProvider(LocalDensity provides Density(widthPx / 360f, density.fontScale)) { content() }
}

/** What sits over the pages: the result of a mark (with undo), or the choices. */
sealed interface Sheet {
    data class Done(val key: String, val status: String) : Sheet
    data class Choose(val key: String) : Sheet
}

/** The pages and the sheet over them (WatchApp, WatchDay and WatchMark boards). */
@Composable
fun WatchRoot(start: String) {
    val feed by WatchStore.feed.collectAsState()
    val loaded by WatchStore.loaded.collectAsState()
    val now = rememberNow()
    var sheet by remember { mutableStateOf<Sheet?>(null) }
    Box(Modifier.fillMaxSize().background(W.bg)) {
        val f = feed
        // Still reading the stored feed: a blank page, not the "no times yet" message.
        if (f == null && !loaded) return@Box
        if (f == null) {
            Message("Open Prayer times on your phone once to send the times to the watch.")
            return@Box
        }
        Pages(f, now, start, sheet == null) { sheet = it }
        val open = sheet
        if (open != null) {
            BackHandler { sheet = null }
            BasicSwipeToDismissBox(onDismissed = { sheet = null }) { isBackground ->
                Box(Modifier.fillMaxSize().background(W.bg)) {
                    if (!isBackground) {
                        OnBoard {
                            when (open) {
                                is Sheet.Done -> DoneScreen(f, open, now, { sheet = it }) { sheet = null }
                                is Sheet.Choose -> ChooseScreen(f, open, now, { sheet = it }) { sheet = null }
                            }
                        }
                    }
                }
            }
        }
    }
}

/**
 * Three screens in one vertical list: Qibla above, Home, Today below. The crown moves one step per turn
 * (clockwise goes down), a swipe moves too, and every change buzzes. Small dots down the right show where you are.
 */
@Composable
private fun Pages(f: Feed, now: Long, start: String, active: Boolean, open: (Sheet) -> Unit) {
    val first = when (start) {
        "qibla" -> 0
        "today" -> 2
        else -> 1
    }
    val pager = rememberPagerState(initialPage = first) { 3 }
    val scope = rememberCoroutineScope()
    val ctx = LocalContext.current
    val crown = remember { FocusRequester() }
    var turned by remember { mutableFloatStateOf(0f) }
    var lastMove by remember { mutableLongStateOf(0L) }
    fun go(to: Int) {
        scope.launch { pager.animateScrollToPage(to, animationSpec = tween(220, easing = FastOutSlowInEasing)) }
    }
    // The crown works only while something holds focus: ask again when the sheet over the pages closes.
    LaunchedEffect(active) { if (active) runCatching { crown.requestFocus() } }
    // A buzz on every change of page, by crown or by swipe.
    var shown by remember { mutableIntStateOf(pager.currentPage) }
    LaunchedEffect(pager.currentPage) {
        if (pager.currentPage != shown) Haptics.click(ctx)
        shown = pager.currentPage
    }
    Box(
        Modifier.fillMaxSize()
            .onRotaryScrollEvent { e ->
                turned += e.verticalScrollPixels
                if (abs(turned) > 30f) {
                    // From where the pager is heading, so a second detent during the move goes one further
                    // instead of being dropped.
                    val to = (pager.targetPage + if (turned > 0) 1 else -1).coerceIn(0, 2)
                    turned = 0f
                    if (to != pager.targetPage) {
                        lastMove = System.currentTimeMillis()
                        go(to)
                    }
                }
                true
            }
            .focusRequester(crown)
            .focusable(),
    ) {
        // Both neighbours of Home stay composed, so a swipe doesn't build the next page on its first frame.
        VerticalPager(pager, Modifier.fillMaxSize(), beyondViewportPageCount = 1) { page ->
            when (page) {
                // The compass runs while Qibla is showing or a swipe is heading there, not behind Home.
                0 -> QiblaScreen(f, active = active && (pager.currentPage == 0 || pager.targetPage == 0)) { go(1) }
                // The ring's pulse runs only while Home is settled on screen with nothing over it.
                1 -> OnBoard { Home(f, now, open, live = active && pager.settledPage == 1) }
                else -> OnBoard { TodayScreen(f, now, open) }
            }
        }
        PageDots(pager)
    }
}

/** Small position marks down the right edge: one dot per screen, the one you are on bright. */
@Composable
private fun PageDots(pager: PagerState) {
    Canvas(Modifier.fillMaxSize()) {
        val r = 2.5.dp.toPx()
        val gap = 10.dp.toPx()
        // On Qibla the crown-side pointer sits at the right, so the dots move out to the edge there.
        val x = size.width - (if (pager.currentPage == 0) 9.dp else 24.dp).toPx()
        val h = (pager.pageCount - 1) * gap
        for (i in 0 until pager.pageCount) {
            drawCircle(if (i == pager.currentPage) W.ink else W.later, r, Offset(x, size.height / 2 - h / 2 + i * gap))
        }
    }
}

private fun findPrayer(f: Feed, key: String): Prayer? = f.days.flatMap { it.prayers }.firstOrNull { it.key == key }

/** Marks by the clock, shows the result with undo. Marked prayers open the choices instead. */
private fun tapMark(ctx: android.content.Context, f: Feed, p: Prayer, open: (Sheet) -> Unit) {
    // The clock at the tap, not the last minute drawn: a tap just past a boundary counts in the new minute.
    val now = System.currentTimeMillis()
    if (now < p.start) return
    if (f.markOf(p) != null || !f.oneTap) {
        Haptics.click(ctx)
        open(Sheet.Choose(p.key))
    } else {
        val status = f.decide(p, now)
        // The buzz first, so the tap answers at once; the mark follows.
        Haptics.confirm(ctx)
        WatchStore.mark(ctx, p.key, status)
        open(Sheet.Done(p.key, status))
    }
}

/** The one primary button (the control colour), 176 by 58. */
@Composable
private fun PrayedButton(label: String, onClick: () -> Unit) {
    Row(
        Modifier.width(176.dp).height(52.dp).clip(RoundedCornerShape(26.dp)).background(W.btn).clickable(role = Role.Button, onClick = onClick),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.Center,
    ) {
        Canvas(Modifier.size(20.dp)) {
            val s = size.width / 24f
            val path = Path().apply { moveTo(20f * s, 6f * s); lineTo(9f * s, 17f * s); lineTo(4f * s, 12f * s) }
            drawPath(path, W.btnInk, style = Stroke(2.6f * s, cap = StrokeCap.Round, join = androidx.compose.ui.graphics.StrokeJoin.Round))
        }
        Spacer(Modifier.width(8.dp))
        Text(label, style = t(21, W.btnInk, FontWeight.SemiBold), maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/**
 * The ring's colours: dark green until the warning before the preferred time ends, light green to its end,
 * yellow after it, red for the last stretch (the phone's moment colours: start light green, preferred yellow, ending red).
 */
private fun phaseColor(phase: String): Color = when (phase) {
    "green" -> if (W.isDark) Color(0xFF4E9C7E) else Color(0xFF1E5C44)
    "light" -> if (W.isDark) Color(0xFFC6EFD6) else Color(0xFF3E9E6E)
    "yellow" -> if (W.isDark) Color(0xFFF2D13B) else Color(0xFF9A7B00)
    "red" -> if (W.isDark) Color(0xFFE5484D) else Color(0xFFC4302B)
    else -> W.ink2
}

/**
 * The edge ring is the prayer's timeline, lit up as time passes, with a glowing dot at now and a masjid
 * where jamaat falls. Before the prayer starts the ring runs from now: a grey stretch up to the start that
 * shrinks as time passes, then the prayer's colours, with the dot (now) at the top.
 */
@Composable
private fun PhaseRing(f: Feed, p: Prayer, now: Long, tone: Color, live: Boolean = true) {
    // Worked out once a minute, not on every frame.
    // Keyed on the prayer itself (its times) and the feed, so a new feed redraws at once.
    val segs = remember(f, p, now) { f.phases(p, now) }
    val done = remember(f, p, now) { f.progress(p, now) }
    val jamaat = remember(f, p, now) { f.jamaatAt(p, now) }
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val density = LocalDensity.current
        val stroke = with(density) { 8.dp.toPx() }
        val inset = stroke / 2 + with(density) { 3.dp.toPx() }
        val w = with(density) { maxWidth.toPx() }
        val h = with(density) { maxHeight.toPx() }
        val r = (w - 2 * inset) / 2
        fun at(fraction: Float): Offset {
            val a = Math.toRadians((-90f + fraction * 360f).toDouble())
            return Offset(w / 2 + (r * cos(a)).toFloat(), h / 2 + (r * sin(a)).toFloat())
        }
        // The ring itself: redrawn only when the minute changes.
        Canvas(Modifier.fillMaxSize()) {
            val topLeft = Offset(inset, inset)
            val arc = Size(size.width - 2 * inset, size.height - 2 * inset)
            val gap = 3f
            for ((from, to, phase) in segs) {
                // Before the start: grey, the part still to come dim like the rest.
                val colour = if (phase == "wait") W.later else phaseColor(phase)
                val sweep = (to - from) * 360f - gap
                if (sweep <= 0f) continue
                val startAngle = -90f + from * 360f + gap / 2
                drawArc(colour.copy(alpha = 0.45f), startAngle, sweep, false, topLeft, arc, style = Stroke(stroke))
                val lit = (minOf(to, done) - from) * 360f - gap
                if (lit > 0f) drawArc(colour, startAngle, lit.coerceAtMost(sweep), false, topLeft, arc, style = Stroke(stroke))
            }
            // The masjid marks jamaat: bright once it has passed.
            jamaat?.let { j ->
                val m = at(j)
                val u = 20.dp.toPx() / 24f
                drawCircle(W.bg, 13.dp.toPx(), m)
                drawPath(masjidPath(u, m.x - 12f * u, m.y - 12f * u), if (j <= done) W.ink else W.ink2)
            }
        }
        // The dot at now, and its glow: the glow pulses in its own small layer (only its scale changes each
        // frame, nothing is redrawn), and only while Home is settled on screen.
        val c = at(done)
        val halo = 26.dp
        val pulse = if (live) {
            rememberInfiniteTransition(label = "dot").animateFloat(
                initialValue = 0.85f, targetValue = 1.25f,
                animationSpec = infiniteRepeatable(tween(1400), RepeatMode.Reverse), label = "pulse",
            )
        } else null
        Box(
            Modifier.offset { IntOffset((c.x - with(density) { halo.toPx() } / 2).roundToInt(), (c.y - with(density) { halo.toPx() } / 2).roundToInt()) }
                .size(halo)
                .graphicsLayer {
                    val sc = pulse?.value ?: 1f
                    scaleX = sc
                    scaleY = sc
                }
                .background(tone.copy(alpha = 0.25f), CircleShape),
        )
        Canvas(Modifier.fillMaxSize()) {
            drawCircle(W.bg, 8.dp.toPx(), c)
            drawCircle(W.ink, 5.dp.toPx(), c)
        }
    }
}

/** What each moment's countdown is called (the phone's words; Home and the tile share this). */
fun momentWord(kind: Moment.Kind) = when (kind) {
    Moment.Kind.START -> "Starts in"
    Moment.Kind.JAMAAT -> "Jamaat in"
    Moment.Kind.PREFERRED -> "Pref. ends in"
    Moment.Kind.SOON -> "Ending soon in"
    Moment.Kind.END -> "Ends in"
}

private fun momentTone(phase: String) = if (phase == "wait") W.ink2 else phaseColor(phase)

/** The day at a glance: the five prayers as status glyphs, the one in focus larger. */
@Composable
private fun DayStrip(f: Feed, now: Long, focus: Prayer) {
    val day = f.today(now) ?: return
    Row(horizontalArrangement = Arrangement.spacedBy(7.dp), verticalAlignment = Alignment.CenterVertically) {
        for (q in day.prayers.take(5)) {
            val here = q.key == focus.key
            Glyph(f.status(q, now), if (here) 24.dp else 16.dp)
        }
    }
}

/**
 * The sky: a small arc from the eastern horizon (left) to the western (right). The sun is on it from sunrise
 * to sunset by the time through the day. The moon is on it while it is up: it rises later each day (about 50
 * minutes), so its rise is worked out from the Hijri day (new moon at the start of the month, full moon near
 * the 14th), and it stays up about twelve and a half hours. Below the horizon a body is not drawn. The moon's
 * shape is the phase to within a day; its place is an estimate, not an ephemeris.
 */
@Composable
private fun SkyArc(f: Feed, now: Long) {
    val day = f.today(now) ?: return
    if (day.prayers.size < 5) return
    val rise = day.prayers[0].end
    val set = day.prayers[3].start
    val hour = 3_600_000L
    val sunUp = now in rise until set
    val sunT = ((now - rise).toFloat() / (set - rise).coerceAtLeast(1L)).coerceIn(0f, 1f)
    val lunarDay = day.hijriAt(now).split(' ').firstOrNull()?.filter { it.isDigit() || it in '۰'..'۹' }
        ?.map { if (it in '۰'..'۹') '0' + (it - '۰') else it }?.joinToString("")?.toIntOrNull() ?: 15
    val age = (lunarDay - 0.5f).coerceIn(0f, 29.53f)
    val phase = age / 29.53f
    // The moon's day is 24.84 hours; it is above the horizon for the first half of it.
    val moonDay = (24.84 * hour).toLong()
    val moonRise = rise + (age * moonDay / 29.53f).toLong()
    val sinceRise = Math.floorMod(now - moonRise, moonDay)
    val moonUp = sinceRise < moonDay / 2
    val moonT = (sinceRise.toFloat() / (moonDay / 2)).coerceIn(0f, 1f)
    val lit = if (sunUp) sunT else if (moonUp) moonT else 0f
    Canvas(Modifier.size(width = 120.dp, height = 28.dp).semantics { contentDescription = (if (sunUp) "Sun up" else "Sun down") + (if (moonUp) ", moon up" else ", moon down") }) {
        val u = 1.dp.toPx()
        val cx = size.width / 2
        val horizon = 26f * u
        val rx = 52f * u
        val ry = 20f * u
        fun place(t: Float): Offset {
            val a = Math.toRadians((180f + 180f * t).toDouble())
            return Offset(cx + rx * cos(a).toFloat(), horizon + ry * sin(a).toFloat())
        }
        drawLine(W.track, Offset(0f, horizon), Offset(size.width, horizon), 1.5f * u, StrokeCap.Round)
        drawArc(W.track, 180f, 180f, false, Offset(cx - rx, horizon - ry), Size(rx * 2, ry * 2), style = Stroke(2f * u, pathEffect = androidx.compose.ui.graphics.PathEffect.dashPathEffect(floatArrayOf(3f * u, 4f * u))))
        if (lit > 0f) drawArc(if (sunUp) W.signal else W.ink2, 180f, 180f * lit, false, Offset(cx - rx, horizon - ry), Size(rx * 2, ry * 2), style = Stroke(2.5f * u, cap = StrokeCap.Round))
        if (moonUp) {
            val c = place(moonT)
            val r = 5.5f * u
            drawCircle(W.bg, r + 2f * u, c)
            // A pale disc with an outline, so it reads as the moon on a dark face and on a light one.
            drawCircle(if (W.isDark) W.ink else Color(0xFFFFF6D0), r, c)
            drawCircle(if (W.isDark) W.ink2 else W.ink, r, c, style = Stroke(1.2f * u))
            // The dark part of the disc: slid aside by how much of the moon is lit, to the left while it waxes.
            val k = ((1 - cos(2 * Math.PI * phase)) / 2).toFloat()
            val dx = k * 2.2f * r * (if (phase < 0.5f) -1f else 1f)
            drawCircle(W.bg, r * 1.02f, Offset(c.x + dx, c.y))
        }
        if (sunUp) {
            val c = place(sunT)
            drawCircle(W.signal.copy(alpha = 0.3f), 9f * u, c)
            drawCircle(W.signal, 5.5f * u, c)
        }
    }
}

/** The short name of each time in the times row. */
fun cellLabel(kind: Moment.Kind) = when (kind) {
    Moment.Kind.START -> "Start"
    Moment.Kind.JAMAAT -> "Jamaat"
    Moment.Kind.PREFERRED -> "Pref."
    Moment.Kind.SOON -> "Soon"
    Moment.Kind.END -> "End"
}

/**
 * The prayer's times in order: start, jamaat, the preferred end (when it comes before Ending soon), Ending
 * soon and the end. The one the countdown runs to is bold and highlighted in the period's colour.
 */
@Composable
private fun PeriodRow(f: Feed, p: Prayer, now: Long, tone: Color) {
    val target = f.moment(p, now)
    Row(horizontalArrangement = Arrangement.spacedBy(1.dp), verticalAlignment = Alignment.CenterVertically) {
        for (cell in f.rows(p)) {
            val here = cell == target
            Column(
                Modifier.clip(RoundedCornerShape(9.dp))
                    .background(if (here) tone.copy(alpha = 0.24f) else Color.Transparent)
                    .padding(horizontal = 4.dp, vertical = 2.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Text(cellLabel(cell.kind), style = t(13, if (here) tone else W.ink2, if (here) FontWeight.SemiBold else FontWeight.Normal), maxLines = 1)
                Text(f.digits(f.label24(cell.at).substringBefore(' ')), style = t(17, if (here) W.ink else W.ink2, if (here) FontWeight.SemiBold else FontWeight.Normal), maxLines = 1)
            }
        }
    }
}

/**
 * Home: smart like the app's Today. The prayer in focus (the one on now until it is marked, then the
 * next), the moment it counts to with its time, the phases of its window round the edge, the day's five
 * marks above, and one button. Marking moves Home on to the next prayer and leaves the result as a chip.
 */
@Composable
fun Home(f: Feed, now: Long, open: (Sheet) -> Unit, live: Boolean = true) {
    val ctx = LocalContext.current
    val p = f.focus(now) ?: return Message(f.s("noPhone"))
    val target = f.markTarget(now)
    // A prayer whose time has ended unmarked, while the next has not started: it stays on Home to be marked.
    val ended = target?.takeIf { it.end <= now && now < p.start }
    if (ended != null) return EndedHome(f, ended, p, now, open, live)
    val m = f.moment(p, now)
    val phase = f.phaseNow(p, now)
    val tone = momentTone(phase)
    // A buzz as the ring moves into the next period while Home is open (the alerts cover the screen being off).
    var shown by remember(p.key) { mutableStateOf(phase) }
    LaunchedEffect(phase) {
        if (phase != shown && f.vibrateMoments) Haptics.period(ctx)
        shown = phase
    }
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        PhaseRing(f, p, now, tone, live)
        // Lifted a little so the button clears the page dots at the bottom.
        Column(Modifier.offset(y = (-8).dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
            DayStrip(f, now, p)
            SkyArc(f, now)
            Name(p.name, 28)
            Text(momentWord(m.kind), style = t(17, tone, FontWeight.SemiBold), maxLines = 1)
            Text(
                f.minutes(m.at - now),
                style = t(42, W.ink, FontWeight.SemiBold),
                maxLines = 1,
                modifier = Modifier.semantics { contentDescription = "${p.nameEn}, ${momentWord(m.kind)} ${f.minutes(m.at - now)}" },
            )
            Spacer(Modifier.height(2.dp))
            PeriodRow(f, p, now, tone)
            Spacer(Modifier.height(6.dp))
            if (target != null) {
                // The button marks the prayer it names: the one on screen, or an earlier one still open.
                PrayedButton(if (target.key == p.key) f.s("prayed") else "${f.s("prayed")} · ${target.name}") { tapMark(ctx, f, target, open) }
            }
        }
    }
}

/** A prayer whose time ended unmarked, before the next starts: the full ring, and Made up or Missed (no Unmark). */
@Composable
private fun EndedHome(f: Feed, p: Prayer, next: Prayer, now: Long, open: (Sheet) -> Unit, live: Boolean) {
    val ctx = LocalContext.current
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        PhaseRing(f, p, now, W.missed, live)
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
            Name(p.name, 28)
            Text(f.s("timeHasEnded").ifEmpty { "Time has ended" }, style = t(17, W.missed, FontWeight.SemiBold), maxLines = 1)
            Text(f.s("notMarked").ifEmpty { "Not marked" }, style = t(16, W.ink2), maxLines = 1)
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (status in listOf("madeup", "missed")) {
                    Box(
                        Modifier.width(118.dp).heightIn(min = 48.dp).clip(RoundedCornerShape(24.dp)).background(W.well)
                            .clickable(role = Role.Button) {
                                Haptics.confirm(ctx)
                                WatchStore.mark(ctx, p.key, status)
                                open(Sheet.Done(p.key, status))
                            },
                        contentAlignment = Alignment.Center,
                    ) {
                        // The action words, as on the phone's ended notification: "Made up", "Missed".
                        Text(if (status == "madeup") f.s("madeUpAction").ifEmpty { "Made up" } else f.label(status), style = t(16, W.ink, FontWeight.SemiBold), maxLines = 1)
                    }
                }
            }
            Spacer(Modifier.height(8.dp))
            Text(f.nextAt(next), style = t(15, W.ink2), maxLines = 1)
        }
    }
}

/** After a mark: the result, a four-second ring, Undo and Change. */
@Composable
private fun DoneScreen(f: Feed, s: Sheet.Done, now: Long, open: (Sheet) -> Unit, close: () -> Unit) {
    val ctx = LocalContext.current
    val p = findPrayer(f, s.key)
    val left = remember { Animatable(1f) }
    LaunchedEffect(s) {
        left.snapTo(1f)
        left.animateTo(0f, tween(4000, easing = LinearEasing))
        close()
    }
    val tone = when (s.status) {
        "late" -> W.late
        "madeup" -> W.madeup
        "missed" -> W.missed
        else -> W.jamaat
    }
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val stroke = 4.dp.toPx()
            val inset = stroke / 2 + 2.dp.toPx()
            val arc = Size(size.width - 2 * inset, size.height - 2 * inset)
            drawArc(W.track, 0f, 360f, false, Offset(inset, inset), arc, style = Stroke(stroke))
            drawArc(tone, -90f, left.value * 360f, false, Offset(inset, inset), arc, style = Stroke(stroke, cap = StrokeCap.Round))
        }
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
            Glyph(s.status, 68.dp)
            Text(f.label(s.status), style = t(22, tone, FontWeight.SemiBold))
            if (p != null) Name(p.name, 22)
            Spacer(Modifier.height(10.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                // No Undo once the prayer's time has ended.
                if (p == null || now < p.end) SheetButton(f.s("undo")) {
                    Haptics.undo(ctx)
                    WatchStore.mark(ctx, s.key, "none")
                    close()
                }
                SheetButton(f.s("change")) { Haptics.click(ctx); open(Sheet.Choose(s.key)) }
            }
        }
    }
}

@Composable
private fun SheetButton(label: String, onClick: () -> Unit) {
    Box(
        Modifier.width(108.dp).heightIn(min = 48.dp).clip(RoundedCornerShape(24.dp)).background(W.well).clickable(role = Role.Button, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) { Text(label, style = t(16, W.ink, FontWeight.SemiBold), maxLines = 1, overflow = TextOverflow.Ellipsis) }
}

/** How did you pray (WatchMark board): up to four large tiles, no scrolling. */
@Composable
private fun ChooseScreen(f: Feed, s: Sheet.Choose, now: Long, open: (Sheet) -> Unit, close: () -> Unit) {
    val ctx = LocalContext.current
    val p = findPrayer(f, s.key) ?: return Message(f.s("synced"))
    Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
        Text(f.s("howDidYouPray"), style = t(14, W.ink2))
        Name(p.name, 20)
        Spacer(Modifier.height(6.dp))
        // Missed once the time has ended, and Unmark when the prayer already has a mark.
        // Unmark only while the prayer's time is still running: once it has ended, a mark stays (it can be changed, not removed).
        val options = f.choices(p, now) + if (f.markOf(p) != null && now < p.end) listOf("none") else emptyList()
        for (row in options.chunked(2)) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(bottom = 8.dp)) {
                for (choice in row) {
                    Column(
                        Modifier.width(124.dp).height(84.dp).clip(RoundedCornerShape(24.dp)).background(W.well).clickable {
                            if (choice == "none") Haptics.undo(ctx) else Haptics.confirm(ctx)
                            WatchStore.mark(ctx, p.key, choice)
                            if (choice == "none") close() else open(Sheet.Done(p.key, choice))
                        }.padding(6.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.Center,
                    ) {
                        Glyph(choice, 30.dp)
                        Text(f.label(choice), style = t(14, W.ink, FontWeight.SemiBold), textAlign = TextAlign.Center, maxLines = 2)
                    }
                }
            }
        }
    }
}

/** Today (WatchDay board): five rows, tap one to mark it. */
@Composable
fun TodayScreen(f: Feed, now: Long, open: (Sheet) -> Unit) {
    val ctx = LocalContext.current
    val day = f.today(now) ?: return
    val widths = listOf(232, 252, 260, 252, 232)
    // A newer version: one small line under the date, paid for by slightly shorter rows. Sent from the phone
    // and staged here, it installs with a tap (the app is open, so Android may show its confirmation);
    // known but not sent yet, it says so.
    val staged by WatchInstaller.staged.collectAsState()
    val installed = remember { WatchInstaller.installedCode(ctx) }
    val ready = staged?.takeIf { it.code > installed }
    val behind = ready == null && f.releaseCode > 0 && f.releaseCode > installed
    var note by remember { mutableStateOf<String?>(null) }
    val rowHeight = if (ready != null || behind) 46.dp else 50.dp
    Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
        Text(day.label, style = t(13, W.ink2))
        if (ready != null) {
            Text(
                note ?: f.s("updateReady").replace("{version}", ready.name),
                style = t(12, W.amberText, FontWeight.SemiBold),
                maxLines = 1,
                modifier = Modifier.clickable {
                    Haptics.confirm(ctx)
                    note = if (WatchInstaller.installStaged(ctx)) f.s("updateInstalling") else f.s("updateNotAllowed")
                },
            )
        } else if (behind) {
            Text("${f.releaseLine} · ${f.releaseNote}", style = t(12, W.amberText), maxLines = 1)
        }
        Spacer(Modifier.height(2.dp))
        for ((i, p) in day.prayers.take(5).withIndex()) {
            val isNow = now >= p.start && now < p.end
            Row(
                Modifier.padding(vertical = 1.dp).width(widths[i].dp).height(rowHeight)
                    .background(if (isNow) W.well else Color.Transparent, RoundedCornerShape(25.dp))
                    .clickable { tapMark(ctx, f, p, open) }
                    .padding(horizontal = 16.dp)
                    .semantics { contentDescription = "${p.nameEn} ${p.startLabel}, jamaat ${p.jamaatLabel}, preferred until ${p.prefLabel}" },
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Glyph(f.status(p, now), 28.dp)
                Spacer(Modifier.width(10.dp))
                Box(Modifier.weight(1f)) { Name(p.name, 24) }
                Column(horizontalAlignment = Alignment.End) {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                        // The masjid mark says this is the jamaat time (as in the phone's table).
                        if (p.jamaat != null) MasjidMark(14.dp, W.ink2)
                        Text(f.digits(if (p.jamaat != null) p.jamaatLabel else p.startLabel), style = t(20, if (isNow) W.jamaat else W.ink, FontWeight.SemiBold))
                    }
                    if (p.prefLabel.isNotEmpty()) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                            Box(Modifier.size(8.dp).clip(RoundedCornerShape(2.dp)).background(W.signal))
                            Text(f.digits(p.prefLabel), style = t(14, W.ink2))
                        }
                    }
                }
            }
        }
    }
}

/** One small mark for the week view; each status has its own shape. */
/** The masjid mark (the phone's MasjidMark), from the app icon. */
@Composable
fun MasjidMark(size: androidx.compose.ui.unit.Dp, color: Color) {
    Canvas(Modifier.size(size)) { drawPath(masjidPath(this.size.width / 24f), color) }
}

/** The masjid mark from the app icon (the Faisal Mosque) on a 24-unit square: hall, two minarets, platform. */
fun masjidPath(u: Float, dx: Float = 0f, dy: Float = 0f): Path = Path().apply {
    fun poly(vararg xy: Float) {
        moveTo(dx + xy[0] * u, dy + xy[1] * u)
        for (i in 2 until xy.size step 2) lineTo(dx + xy[i] * u, dy + xy[i + 1] * u)
        close()
    }
    poly(3f, 20f, 3f, 7.2f, 3.8f, 1.6f, 4.6f, 7.2f, 4.6f, 20f)
    poly(19.4f, 20f, 19.4f, 7.2f, 20.2f, 1.6f, 21f, 7.2f, 21f, 20f)
    poly(5.4f, 19.2f, 12f, 11f, 18.6f, 19.2f)
    poly(11.6f, 11.4f, 11.6f, 9.6f, 12.4f, 9.6f, 12.4f, 11.4f)
    poly(1.8f, 19.4f, 22.2f, 19.4f, 22.2f, 21.2f, 1.8f, 21.2f)
}

