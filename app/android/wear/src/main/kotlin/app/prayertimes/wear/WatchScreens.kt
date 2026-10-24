package app.prayertimes.wear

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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.pager.HorizontalPager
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
    val now = rememberNow()
    var sheet by remember { mutableStateOf<Sheet?>(null) }
    Box(Modifier.fillMaxSize().background(W.bg)) {
        val f = feed
        if (f == null) {
            Message("Open Prayer times on your phone once to send the times to the watch.")
            return@Box
        }
        Pages(f, now, start) { sheet = it }
        val open = sheet
        if (open != null) {
            BackHandler { sheet = null }
            BasicSwipeToDismissBox(onDismissed = { sheet = null }) { isBackground ->
                Box(Modifier.fillMaxSize().background(W.bg)) {
                    if (!isBackground) {
                        OnBoard {
                            when (open) {
                                is Sheet.Done -> DoneScreen(f, open, now, { sheet = it }) { sheet = null }
                                is Sheet.Choose -> ChooseScreen(f, open, now) { sheet = it }
                            }
                        }
                    }
                }
            }
        }
    }
}

/**
 * Swipe right and left for Qibla, Home column, Make up, Hijri; up and down
 * inside the Home column for Home, Today, This week. No menu to open.
 */
@Composable
private fun Pages(f: Feed, now: Long, start: String, open: (Sheet) -> Unit) {
    // Down from Home is the day ring; up is Today, then This week.
    val (column, row) = when (start) {
        "day" -> 0 to 1
        "today" -> 2 to 1
        "week" -> 3 to 1
        "qibla" -> 1 to 0
        "makeup" -> 1 to 2
        "hijri" -> 1 to 3
        else -> 1 to 1
    }
    val outer = rememberPagerState(initialPage = row) { 4 }
    val inner = rememberPagerState(initialPage = column) { 4 }
    val scope = rememberCoroutineScope()
    Box(Modifier.fillMaxSize()) {
        HorizontalPager(outer, Modifier.fillMaxSize()) { page ->
            when (page) {
                0 -> QiblaScreen(f) { scope.launch { outer.animateScrollToPage(1) } }
                1 -> VerticalPager(inner, Modifier.fillMaxSize()) { p ->
                    OnBoard {
                        when (p) {
                            0 -> DayScreen(f, now)
                            1 -> Home(f, now, open)
                            2 -> TodayScreen(f, now, open)
                            else -> WeekScreen(f) { scope.launch { outer.animateScrollToPage(2) } }
                        }
                    }
                }
                2 -> OnBoard { MakeUpScreen(f, open) }
                else -> HijriScreen(f) { scope.launch { outer.animateScrollToPage(1) } }
            }
        }
        PageDots(outer, inner, outer.currentPage == 1)
    }
}

/** Small position marks: along the bottom for the sideways pages, down the right for the Home column. */
@Composable
private fun PageDots(outer: PagerState, inner: PagerState, onColumn: Boolean) {
    Canvas(Modifier.fillMaxSize()) {
        val r = 2.5.dp.toPx()
        val gap = 10.dp.toPx()
        val bottom = size.height - 12.dp.toPx()
        val w = (outer.pageCount - 1) * gap
        for (i in 0 until outer.pageCount) {
            drawCircle(if (i == outer.currentPage) W.ink else W.later, r, Offset(size.width / 2 - w / 2 + i * gap, bottom))
        }
        if (onColumn) {
            val x = size.width - 12.dp.toPx()
            val h = (inner.pageCount - 1) * gap
            for (i in 0 until inner.pageCount) {
                drawCircle(if (i == inner.currentPage) W.ink else W.later, r, Offset(x, size.height / 2 - h / 2 + i * gap))
            }
        }
    }
}

private fun findPrayer(f: Feed, key: String): Prayer? = f.days.flatMap { it.prayers }.firstOrNull { it.key == key }

/** Marks by the clock, shows the result with undo. Marked prayers open the choices instead. */
private fun tapMark(ctx: android.content.Context, f: Feed, p: Prayer, now: Long, open: (Sheet) -> Unit) {
    if (now < p.start) return
    if (f.markOf(p) != null || !f.oneTap) {
        open(Sheet.Choose(p.key))
    } else {
        val status = f.decide(p, now)
        WatchStore.mark(ctx, p.key, status)
        open(Sheet.Done(p.key, status))
    }
}

/** The one primary button (jamaat green), 156 by 52. */
@Composable
private fun PrayedButton(label: String, onClick: () -> Unit) {
    Row(
        Modifier.width(156.dp).height(52.dp).clip(RoundedCornerShape(26.dp)).background(W.btn).clickable(onClick = onClick),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.Center,
    ) {
        Canvas(Modifier.size(20.dp)) {
            val s = size.width / 24f
            val path = Path().apply { moveTo(20f * s, 6f * s); lineTo(9f * s, 17f * s); lineTo(4f * s, 12f * s) }
            drawPath(path, W.btnInk, style = Stroke(2.6f * s, cap = StrokeCap.Round, join = androidx.compose.ui.graphics.StrokeJoin.Round))
        }
        Spacer(Modifier.width(8.dp))
        Text(label, style = t(18, W.btnInk, FontWeight.SemiBold), maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/** The edge ring: progress through the prayer's window, an amber mark where jamaat is. */
@Composable
private fun WindowRing(p: Prayer, now: Long, full: Boolean) {
    Canvas(Modifier.fillMaxSize()) {
        val stroke = 4.dp.toPx()
        val inset = stroke / 2 + 2.dp.toPx()
        val topLeft = Offset(inset, inset)
        val arc = Size(size.width - 2 * inset, size.height - 2 * inset)
        drawArc(W.track, 0f, 360f, false, topLeft, arc, style = Stroke(stroke))
        val span = (p.end - p.start).coerceAtLeast(1L).toFloat()
        val done = ((now - p.start) / span).coerceIn(0f, 1f)
        drawArc(if (full) W.jamaat else W.ink2, -90f, if (full) 360f else done * 360f, false, topLeft, arc, style = Stroke(stroke, cap = StrokeCap.Round))
        val j = p.jamaat
        if (!full && j != null) {
            val a = Math.toRadians((-90f + ((j - p.start) / span).coerceIn(0f, 1f) * 360f).toDouble())
            val r = arc.width / 2
            val c = Offset(size.width / 2 + (r * cos(a)).toFloat(), size.height / 2 + (r * sin(a)).toFloat())
            drawCircle(W.bg, 8.dp.toPx(), c)
            drawCircle(W.signal, 5.dp.toPx(), c)
        }
    }
}

/** Home (WatchApp board): name, jamaat time, countdown, Prayed. Marked: the result and what is next. */
@Composable
fun Home(f: Feed, now: Long, open: (Sheet) -> Unit) {
    val ctx = LocalContext.current
    val hero = f.hero(now) ?: return Message(f.s("noPhone"))
    val mark = f.markOf(hero)
    val target = f.markTarget(now)
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        WindowRing(hero, now, full = mark != null)
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
            if (mark == null) {
                Name(hero.name, 38)
                Text(
                    f.digits(if (hero.jamaat != null) hero.jamaatLabel else hero.startLabel),
                    style = t(56, W.ink, FontWeight.SemiBold),
                    modifier = Modifier.semantics { contentDescription = "${hero.nameEn}, jamaat ${hero.jamaatLabel}" },
                )
                val line = if (hero.jamaat != null && hero.jamaat > now) {
                    f.s("jamaatInShort").replace("{minutes}", f.minutes(hero.jamaat - now))
                } else if (now < hero.start) {
                    f.s("startsInShort").replace("{minutes}", f.minutes(hero.start - now))
                } else {
                    f.s("adhanAt").replace("{time}", f.digits(hero.startLabel))
                }
                Text(line, style = t(16, W.amberText, FontWeight.SemiBold), textAlign = TextAlign.Center)
                if (hero.prefLabel.isNotEmpty() && now < hero.lateAt) {
                    Text(f.s("preferredUntil").replace("{time}", f.digits(hero.prefLabel)), style = t(14, W.ink2), textAlign = TextAlign.Center)
                }
                if (target != null) {
                    Spacer(Modifier.height(10.dp))
                    // The button marks the prayer it names: the one on screen, or an earlier one still open.
                    PrayedButton(if (target.key == hero.key) f.s("prayed") else "${f.s("prayed")} · ${target.name}") { tapMark(ctx, f, target, now, open) }
                }
            } else {
                Glyph(mark, 56.dp)
                Name(hero.name, 32)
                Text(f.label(mark), style = t(18, W.jamaat, FontWeight.SemiBold))
                f.after(hero, 1).firstOrNull()?.let { n ->
                    Spacer(Modifier.height(10.dp))
                    Row(
                        Modifier.clip(RoundedCornerShape(22.dp)).background(W.well).padding(horizontal = 18.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Text(f.s("next"), style = t(14, W.ink2))
                        Name(n.name, 18)
                        Text(f.digits(if (n.jamaat != null) n.jamaatLabel else n.startLabel), style = t(18, W.ink, FontWeight.SemiBold))
                    }
                }
            }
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
                SheetButton(f.s("undo")) {
                    WatchStore.mark(ctx, s.key, "none")
                    close()
                }
                SheetButton(f.s("change")) { open(Sheet.Choose(s.key)) }
            }
        }
    }
}

@Composable
private fun SheetButton(label: String, onClick: () -> Unit) {
    Box(
        Modifier.width(108.dp).heightIn(min = 48.dp).clip(RoundedCornerShape(24.dp)).background(W.well).clickable(onClick = onClick),
        contentAlignment = Alignment.Center,
    ) { Text(label, style = t(16, W.ink, FontWeight.SemiBold), maxLines = 1, overflow = TextOverflow.Ellipsis) }
}

/** How did you pray (WatchMark board): up to four large tiles, no scrolling. */
@Composable
private fun ChooseScreen(f: Feed, s: Sheet.Choose, now: Long, open: (Sheet) -> Unit) {
    val ctx = LocalContext.current
    val p = findPrayer(f, s.key) ?: return Message(f.s("synced"))
    Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
        Text(f.s("howDidYouPray"), style = t(14, W.ink2))
        Name(p.name, 20)
        Spacer(Modifier.height(6.dp))
        for (row in f.choices(p, now).chunked(2)) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(bottom = 8.dp)) {
                for (choice in row) {
                    Column(
                        Modifier.width(124.dp).height(84.dp).clip(RoundedCornerShape(24.dp)).background(W.well).clickable {
                            WatchStore.mark(ctx, p.key, choice)
                            open(Sheet.Done(p.key, choice))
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
    Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
        Text(day.label, style = t(13, W.ink2))
        Spacer(Modifier.height(2.dp))
        for ((i, p) in day.prayers.take(5).withIndex()) {
            val isNow = now >= p.start && now < p.end
            Row(
                Modifier.padding(vertical = 1.dp).width(widths[i].dp).height(50.dp)
                    .background(if (isNow) W.well else Color.Transparent, RoundedCornerShape(25.dp))
                    .clickable { tapMark(ctx, f, p, now, open) }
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
@Composable
private fun Pip(status: String) {
    Canvas(Modifier.size(14.dp)) {
        val s = size.width / 14f
        val c = Offset(7f * s, 7f * s)
        when (status) {
            "jamaat" -> drawCircle(W.jamaat, 6.5f * s, c)
            "ontime" -> drawCircle(W.jamaat, 5.2f * s, c, style = Stroke(2f * s))
            "late" -> {
                drawCircle(W.late, 5.2f * s, c, style = Stroke(2f * s))
                drawArc(W.late, -90f, 180f, true, Offset(1.8f * s, 1.8f * s), Size(10.4f * s, 10.4f * s))
            }
            "missed" -> {
                drawLine(W.missed, Offset(3f * s, 3f * s), Offset(11f * s, 11f * s), 2.4f * s, StrokeCap.Round)
                drawLine(W.missed, Offset(11f * s, 3f * s), Offset(3f * s, 11f * s), 2.4f * s, StrokeCap.Round)
            }
            "madeup" -> {
                drawCircle(W.madeup, 5.2f * s, c, style = Stroke(2f * s))
                drawLine(W.madeup, Offset(4.5f * s, 7f * s), Offset(9.5f * s, 7f * s), 2f * s, StrokeCap.Round)
            }
            else -> drawCircle(W.later, 2.5f * s, c)
        }
    }
}

/** This week (WatchDay board): seven days of five marks, the count, Make up. */
@Composable
fun WeekScreen(f: Feed, makeUp: () -> Unit) {
    val jamaat = f.week.sumOf { d -> d.statuses.count { it == "jamaat" } }
    Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
        Text(f.s("thisWeek"), style = t(14, W.ink2))
        Spacer(Modifier.height(6.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            for (d in f.week) {
                Column(
                    Modifier.width(32.dp).clip(RoundedCornerShape(16.dp)).background(if (d.today) W.well else Color.Transparent)
                        .padding(top = 8.dp, bottom = 6.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    for (st in d.statuses) Pip(st)
                    Text(d.letter, style = t(12, if (d.today) W.ink else W.ink2, FontWeight.SemiBold))
                }
            }
        }
        Spacer(Modifier.height(10.dp))
        Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(f.digits("$jamaat"), style = t(36, W.jamaat, FontWeight.SemiBold))
            Text(f.label("jamaat"), style = t(15, W.ink2), modifier = Modifier.padding(bottom = 4.dp))
        }
        if (f.owed.isNotEmpty()) {
            Spacer(Modifier.height(8.dp))
            Box(
                Modifier.heightIn(min = 48.dp).clip(RoundedCornerShape(24.dp)).border(1.5.dp, W.later, RoundedCornerShape(24.dp))
                    .clickable(onClick = makeUp).padding(horizontal = 22.dp),
                contentAlignment = Alignment.Center,
            ) { Text("${f.s("toMakeUp")} ${f.digits("${f.owed.size}")}", style = t(16, W.ink, FontWeight.SemiBold)) }
        }
    }
}

/** To make up (WatchMark board): a tap per prayer. */
@Composable
fun MakeUpScreen(f: Feed, open: (Sheet) -> Unit) {
    val ctx = LocalContext.current
    RoundList {
        item { Text(f.s("toMakeUp") + " · " + f.digits("${f.owed.size}"), style = t(15, W.ink2)) }
        if (f.owed.isEmpty()) item { Text(f.s("nothingOwed"), style = t(14, W.ink2), textAlign = TextAlign.Center) }
        for (o in f.owed) {
            item {
                Row(
                    Modifier.fillMaxWidth(0.88f).heightIn(min = 56.dp).clip(RoundedCornerShape(28.dp)).background(W.well).padding(start = 18.dp, end = 6.dp, top = 2.dp, bottom = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f)) {
                        Name(o.name, 20)
                        Text(o.label, style = t(12, W.ink2), maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                    Box(
                        Modifier.size(48.dp).clip(CircleShape).border(1.5.dp, W.madeup, CircleShape).clickable {
                            WatchStore.mark(ctx, o.key, "madeup")
                            open(Sheet.Done(o.key, "madeup"))
                        }.semantics { contentDescription = "${o.name}: ${f.label("madeup")}" },
                        contentAlignment = Alignment.Center,
                    ) { Glyph("madeup", 26.dp) }
                }
            }
        }
    }
}

/** The masjid mark (the phone's MasjidMark): a dome between two minarets. */
@Composable
fun MasjidMark(size: androidx.compose.ui.unit.Dp, color: Color) {
    Canvas(Modifier.size(size)) {
        val u = this.size.width / 24f
        val dome = Path().apply {
            moveTo(7.5f * u, 20f * u); lineTo(7.5f * u, 14f * u)
            arcTo(androidx.compose.ui.geometry.Rect(7.5f * u, 9.5f * u, 16.5f * u, 18.5f * u), 180f, 180f, false)
            lineTo(16.5f * u, 20f * u); close()
        }
        drawPath(dome, color)
        val stroke = 2.2f * u
        drawLine(color, Offset(12f * u, 3f * u), Offset(12f * u, 7f * u), stroke, StrokeCap.Round)
        drawLine(color, Offset(3.5f * u, 20f * u), Offset(3.5f * u, 10f * u), stroke, StrokeCap.Round)
        drawLine(color, Offset(20.5f * u, 20f * u), Offset(20.5f * u, 10f * u), stroke, StrokeCap.Round)
        drawLine(color, Offset(2f * u, 21f * u), Offset(22f * u, 21f * u), stroke, StrokeCap.Round)
    }
}
