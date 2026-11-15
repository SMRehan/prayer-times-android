package app.prayertimes.wear

import android.content.Context
import androidx.wear.protolayout.ActionBuilders
import androidx.compose.ui.graphics.toArgb
import androidx.wear.protolayout.ColorBuilders.argb
import androidx.wear.protolayout.DimensionBuilders
import androidx.wear.protolayout.DimensionBuilders.dp
import androidx.wear.protolayout.DimensionBuilders.expand
import androidx.wear.protolayout.DimensionBuilders.sp
import androidx.wear.protolayout.LayoutElementBuilders
import androidx.wear.protolayout.LayoutElementBuilders.Column
import androidx.wear.protolayout.LayoutElementBuilders.FontStyle
import androidx.wear.protolayout.LayoutElementBuilders.Spacer
import androidx.wear.protolayout.LayoutElementBuilders.Text
import androidx.wear.protolayout.ModifiersBuilders
import androidx.wear.protolayout.ResourceBuilders
import androidx.wear.protolayout.TimelineBuilders
import androidx.wear.tiles.RequestBuilders
import androidx.wear.tiles.TileBuilders
import androidx.wear.tiles.TileService
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture

/**
 * The Tile (WatchTile board). Before marking: the prayer, adhan and jamaat,
 * minutes to jamaat and when silence starts, and Prayed. After: how it was
 * marked and the next jamaat. Redrawn each minute and whenever data changes.
 */
class PrayerTileService : TileService() {
    /** The tile's thirty layouts are built here, not on the main thread (the app may be open and animating). */
    private val builder = com.google.common.util.concurrent.MoreExecutors.listeningDecorator(java.util.concurrent.Executors.newSingleThreadExecutor())

    override fun onDestroy() {
        builder.shutdown()
        super.onDestroy()
    }

    override fun onTileRequest(req: RequestBuilders.TileRequest): ListenableFuture<TileBuilders.Tile> =
        builder.submit<TileBuilders.Tile> { buildTile(req) }

    private fun buildTile(req: RequestBuilders.TileRequest): TileBuilders.Tile {
        val now = System.currentTimeMillis()
        var feed = WatchStore.load(this)
        // Prayed and Undo act right here on the tile (no app to open), then the tile redraws. The tile
        // host keeps reporting the last click on every refresh, so each click id is acted on once.
        val click = req.currentState.lastClickableId
        val seen = getSharedPreferences("tile", MODE_PRIVATE)
        if (feed != null && click.startsWith("tile_") && seen.getString("handled", null) != click) {
            seen.edit().putString("handled", click).apply()
            val f = feed
            when {
                click.startsWith("tile_mark") -> f.markTarget(now)?.let { p -> WatchStore.mark(this, p.key, f.decide(p, now)) }
                click.startsWith("tile_undo") -> f.lastMarked(now)?.takeIf { now < it.end }?.let { p -> WatchStore.mark(this, p.key, "none") }
            }
            feed = WatchStore.load(this)
        }
        // One layout per minute for the next half hour: the countdown stays right with no wake-ups.
        val stamp = now.toString()
        val minute = 60_000L
        val entries = feed?.let { f ->
            (0 until 30).map { i ->
                val from = if (i == 0) now else (now / minute + i) * minute
                val to = (now / minute + i + 1) * minute
                TimelineBuilders.TimelineEntry.Builder()
                    .setLayout(LayoutElementBuilders.Layout.fromLayoutElement(layout(this, f, from, stamp)))
                    .setValidity(TimelineBuilders.TimeInterval.Builder().setStartMillis(from).setEndMillis(to).build())
                    .build()
            }
        } ?: listOf(
            TimelineBuilders.TimelineEntry.Builder()
                .setLayout(LayoutElementBuilders.Layout.fromLayoutElement(text("Open Prayer times on your phone once to send the times to the watch.", 13, T.INK2)))
                .build(),
        )
        return TileBuilders.Tile.Builder()
            .setResourcesVersion(RES)
            .setFreshnessIntervalMillis(20 * minute)
            .setTileTimeline(TimelineBuilders.Timeline.Builder().apply { entries.forEach { addTimelineEntry(it) } }.build())
            .build()
    }

    override fun onTileResourcesRequest(req: RequestBuilders.ResourcesRequest): ListenableFuture<ResourceBuilders.Resources> =
        Futures.immediateFuture(
            ResourceBuilders.Resources.Builder().setVersion(RES)
                .addIdToImageMapping(
                    "masjid",
                    ResourceBuilders.ImageResource.Builder()
                        .setAndroidResourceByResId(ResourceBuilders.AndroidImageResourceByResId.Builder().setResourceId(R.drawable.ic_masjid).build())
                        .build(),
                )
                .build(),
        )

    companion object {
        private const val RES = "2"

        private fun text(s: String, size: Int, color: Int, bold: Boolean = false): LayoutElementBuilders.LayoutElement =
            Text.Builder().setText(s).setMaxLines(2)
                .setFontStyle(
                    FontStyle.Builder().setSize(sp(size.toFloat())).setColor(argb(color))
                        .setWeight(if (bold) LayoutElementBuilders.FONT_WEIGHT_BOLD else LayoutElementBuilders.FONT_WEIGHT_NORMAL)
                        .build(),
                ).build()

        private fun gap(h: Float) = Spacer.Builder().setHeight(dp(h)).build()

        private fun open(c: Context, screen: String) = ModifiersBuilders.Clickable.Builder()
            .setId(screen)
            .setOnClick(
                ActionBuilders.LaunchAction.Builder().setAndroidActivity(
                    ActionBuilders.AndroidActivity.Builder()
                        .setPackageName(c.packageName)
                        .setClassName(MainActivity::class.java.name)
                        .addKeyToExtraMapping("screen", ActionBuilders.stringExtra(screen))
                        .build(),
                ).build(),
            ).build()

        /** A click the tile handles itself: the tile is asked again with this id. */
        private fun here(id: String) = ModifiersBuilders.Clickable.Builder()
            .setId(id)
            .setOnClick(ActionBuilders.LoadAction.Builder().build())
            .build()

        private fun button(label: String, click: ModifiersBuilders.Clickable, bg: Int, ink: Int, outline: Int? = null): LayoutElementBuilders.LayoutElement =
            LayoutElementBuilders.Box.Builder()
                .setWidth(dp(96f)).setHeight(dp(40f))
                .setModifiers(
                    ModifiersBuilders.Modifiers.Builder()
                        .setClickable(click)
                        .setBackground(
                            ModifiersBuilders.Background.Builder().setColor(argb(bg))
                                .setCorner(ModifiersBuilders.Corner.Builder().setRadius(dp(20f)).build()).build(),
                        )
                        .apply {
                            if (outline != null) setBorder(ModifiersBuilders.Border.Builder().setWidth(dp(1.5f)).setColor(argb(outline)).build())
                        }
                        .setSemantics(ModifiersBuilders.Semantics.Builder().setContentDescription(label).build())
                        .build(),
                )
                .addContent(text(label, 14, ink, bold = true))
                .build()

        private fun withAlpha(colour: Int, alpha: Int) = (alpha shl 24) or (colour and 0xFFFFFF)

        /** The ring's colours, as on Home (dark green, light green, yellow, red) on the tile's black. */
        private fun phaseArgb(phase: String) = when (phase) {
            "green" -> T.GREEN
            "light" -> T.LIGHT
            "yellow" -> T.YELLOW
            "red" -> T.RED
            else -> T.INK2
        }

        /**
         * The edge ring is the prayer's timeline (the same as Home's): dark green, light green before the end of
         * the preferred time, yellow after it, red in the last stretch; lit up to now and dim beyond. A masjid
         * marks jamaat.
         */
        private fun ring(f: Feed, p: Prayer, now: Long): LayoutElementBuilders.LayoutElement {
            val done = f.progress(p, now)
            val gap = 3f / 360f
            val jamaat = f.jamaatAt(p, now)
            var masjidDone = jamaat == null
            val arc = LayoutElementBuilders.Arc.Builder()
                .setAnchorAngle(DimensionBuilders.degrees(0f))
                .setAnchorType(LayoutElementBuilders.ARC_ANCHOR_START)
            fun line(from: Float, to: Float, colour: Int) {
                if (to - from <= 0.0005f) return
                arc.addContent(
                    LayoutElementBuilders.ArcLine.Builder().setLength(DimensionBuilders.degrees(360f * (to - from)))
                        .setThickness(dp(8f)).setColor(argb(colour)).build(),
                )
            }
            fun masjid() {
                masjidDone = true
                arc.addContent(
                    LayoutElementBuilders.ArcAdapter.Builder().setRotateContents(false)
                        .setContent(
                            LayoutElementBuilders.Image.Builder().setResourceId("masjid").setWidth(dp(14f)).setHeight(dp(14f))
                                .setColorFilter(LayoutElementBuilders.ColorFilter.Builder().setTint(argb(if (jamaat != null && jamaat <= done) T.INK else T.INK2)).build())
                                .build(),
                        ).build(),
                )
            }
            for ((from, to, phase) in f.phases(p, now)) {
                val colour = if (phase == "wait") T.LATER else phaseArgb(phase)
                val end = to - gap
                if (end <= from) continue
                // Split the stretch where jamaat falls, to put the masjid there.
                val cut = if (!masjidDone && jamaat != null && jamaat > from && jamaat < end) jamaat else null
                val parts = if (cut != null) listOf(from to cut, cut to end) else listOf(from to end)
                for ((i, part) in parts.withIndex()) {
                    val litTo = minOf(part.second, maxOf(done, part.first))
                    line(part.first, litTo, colour)
                    line(litTo, part.second, withAlpha(colour, 0x73))
                    if (i == 0 && cut != null) masjid()
                }
                line(end, to, 0)
            }
            return arc.build()
        }

        /** The prayer's times (start, jamaat, preferred end, ending soon, end); the one the countdown runs to is highlighted and bold (as on Home). */
        private fun periodRow(f: Feed, p: Prayer, m: Moment, tone: Int): LayoutElementBuilders.LayoutElement {
            val row = LayoutElementBuilders.Row.Builder()
            for (cell in f.rows(p)) {
                val here = cell == m
                val box = LayoutElementBuilders.Column.Builder()
                    .setHorizontalAlignment(LayoutElementBuilders.HORIZONTAL_ALIGN_CENTER)
                    .addContent(text(cellLabel(cell.kind), 9, if (here) tone else T.INK2, bold = here))
                    .addContent(text(f.digits(f.label24(cell.at).substringBefore(' ')), 12, if (here) T.INK else T.INK2, bold = here))
                    .build()
                row.addContent(
                    LayoutElementBuilders.Box.Builder()
                        .setModifiers(
                            ModifiersBuilders.Modifiers.Builder()
                                .setPadding(ModifiersBuilders.Padding.Builder().setAll(dp(2.5f)).build())
                                .apply {
                                    if (here) setBackground(
                                        ModifiersBuilders.Background.Builder().setColor(argb((0x3D shl 24) or (tone and 0xFFFFFF)))
                                            .setCorner(ModifiersBuilders.Corner.Builder().setRadius(dp(7f)).build()).build(),
                                    )
                                }.build(),
                        )
                        .addContent(box).build(),
                )
            }
            return row.build()
        }

        fun layout(c: Context, f: Feed, now: Long, stamp: String): LayoutElementBuilders.LayoutElement {
            // The phone's theme colours (the watch app follows them too).
            val ink = T.INK
            val ink2 = T.INK2
            val signal = T.SIGNAL
            val jamaatC = T.JAMAAT
            val onJamaat = T.ON_JAMAAT
            val track = T.TRACK
            val col = Column.Builder().setWidth(expand()).setModifiers(ModifiersBuilders.Modifiers.Builder().setPadding(ModifiersBuilders.Padding.Builder().setStart(dp(22f)).setEnd(dp(22f)).build()).build()).setHorizontalAlignment(LayoutElementBuilders.HORIZONTAL_ALIGN_CENTER)
            // The prayer on now until it is marked, then the next: marking moves the tile on.
            val p = f.focus(now) ?: return text(f.s("noPhone"), 13, ink2)
            // A prayer whose time ended unmarked, before the next starts: it stays on the tile to be marked.
            f.markTarget(now)?.takeIf { it.end <= now && now < p.start }?.let { e ->
                col.addContent(text(e.name, 20, ink))
                // The same words as Home: "Time has ended", "Not marked", the action "Made up", "Next: … at …".
                col.addContent(text(f.s("timeHasEnded").ifEmpty { "Time has ended" }, 12, T.MISSED, bold = true))
                col.addContent(text(f.s("notMarked").ifEmpty { "Not marked" }, 11, ink2))
                col.addContent(gap(8f))
                col.addContent(button(f.s("madeUpAction").ifEmpty { "Made up" }, open(c, "home"), T.CARD, ink))
                col.addContent(gap(6f))
                col.addContent(text(f.nextAt(p), 11, ink2))
                return LayoutElementBuilders.Box.Builder()
                    .setWidth(expand()).setHeight(expand())
                    .setModifiers(ModifiersBuilders.Modifiers.Builder().setClickable(open(c, "home")).build())
                    .addContent(ring(f, e, now))
                    .addContent(col.build())
                    .build()
            }
            val target = f.markTarget(now)
            val m = f.moment(p, now)
            // The same order as Home: the name, what it counts to, the countdown, the four times.
            val phase = f.phaseNow(p, now)
            val tone = if (phase == "wait") ink2 else phaseArgb(phase)
            val word = momentWord(m.kind)
            col.addContent(text(p.name, 22, ink))
            col.addContent(text(word, 12, tone, bold = true))
            col.addContent(text(f.minutes(m.at - now), 28, ink, bold = true))
            col.addContent(gap(2f))
            col.addContent(periodRow(f, p, m, tone))
            if (target != null) {
                col.addContent(gap(6f))
                val label = if (target.key == p.key) f.s("prayed") else "${f.s("prayed")} \u00b7 \u2068${target.name}\u2069"
                // One tap marks it by the clock, whatever the app's Prayed setting is: the tile has no room to ask, and
                // the "marked, Undo" line that follows takes it back.
                col.addContent(button(label, here("tile_mark:$stamp"), jamaatC, onJamaat))
                col.addContent(gap(18f))
            }
            return LayoutElementBuilders.Box.Builder()
                .setWidth(expand()).setHeight(expand())
                .setModifiers(ModifiersBuilders.Modifiers.Builder().setClickable(open(c, "home")).build())
                .addContent(ring(f, p, now))
                .addContent(col.build())
                .build()
        }
    }
}

/**
 * The tile sits on the system's black, whatever theme the phone is in, so its colours are the dark set
 * (the phone's Black theme). Reading the phone's light palette here left dark text on black.
 */
private object T {
    const val INK = 0xFFE3EAE7.toInt()
    const val INK2 = 0xFFA8B4AF.toInt()
    const val JAMAAT = 0xFF71BD9D.toInt()
    const val ON_JAMAAT = 0xFF0C1915.toInt()
    const val SIGNAL = 0xFFEDBB64.toInt()
    const val LATER = 0xFF7A7A7A.toInt()
    const val TRACK = 0xFF374D47.toInt()
    const val MISSED = 0xFFEF806F.toInt()
    const val LIGHT = 0xFFC6EFD6.toInt()
    const val YELLOW = 0xFFF2D13B.toInt()
    const val RED = 0xFFE5484D.toInt()
    const val GREEN = 0xFF4E9C7E.toInt()
    const val CARD = 0xFF1D2624.toInt()
}
