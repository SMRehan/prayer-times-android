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
    override fun onTileRequest(req: RequestBuilders.TileRequest): ListenableFuture<TileBuilders.Tile> {
        val now = System.currentTimeMillis()
        var feed = WatchStore.load(this)
        // Prayed and Undo act right here on the tile (no app to open), then the tile redraws.
        feed?.let { f ->
            when (req.currentState.lastClickableId) {
                "tile_mark" -> f.markTarget(now)?.let { p -> WatchStore.mark(this, p.key, f.decide(p, now)) }
                "tile_undo" -> f.hero(now)?.let { p -> WatchStore.mark(this, p.key, "none") }
            }
            if (req.currentState.lastClickableId.startsWith("tile_")) feed = WatchStore.load(this)
        }
        val root = feed?.let { layout(this, it, now) } ?: text("Prayer times", 14, W_INK2)
        return Futures.immediateFuture(
            TileBuilders.Tile.Builder()
                .setResourcesVersion(RES)
                .setFreshnessIntervalMillis(60_000)
                .setTileTimeline(TimelineBuilders.Timeline.fromLayoutElement(root))
                .build(),
        )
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
        private const val W_INK2 = 0xFFA8B4AF.toInt()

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
                .setWidth(dp(124f)).setHeight(dp(46f))
                .setModifiers(
                    ModifiersBuilders.Modifiers.Builder()
                        .setClickable(click)
                        .setBackground(
                            ModifiersBuilders.Background.Builder().setColor(argb(bg))
                                .setCorner(ModifiersBuilders.Corner.Builder().setRadius(dp(23f)).build()).build(),
                        )
                        .apply {
                            if (outline != null) setBorder(ModifiersBuilders.Border.Builder().setWidth(dp(1.5f)).setColor(argb(outline)).build())
                        }
                        .setSemantics(ModifiersBuilders.Semantics.Builder().setContentDescription(label).build())
                        .build(),
                )
                .addContent(text(label, 16, ink, bold = true))
                .build()

        /** The edge ring: the prayer's time passing (amber), or full green once marked (WatchTile board). */
        private fun ring(fraction: Float, colour: Int, track: Int): LayoutElementBuilders.LayoutElement =
            LayoutElementBuilders.Arc.Builder()
                .setAnchorAngle(DimensionBuilders.degrees(0f))
                .setAnchorType(LayoutElementBuilders.ARC_ANCHOR_START)
                .addContent(
                    LayoutElementBuilders.ArcLine.Builder().setLength(DimensionBuilders.degrees(360f * fraction.coerceIn(0f, 1f)))
                        .setThickness(dp(6f)).setColor(argb(colour)).build(),
                )
                .addContent(
                    LayoutElementBuilders.ArcLine.Builder().setLength(DimensionBuilders.degrees(360f * (1f - fraction.coerceIn(0f, 1f))))
                        .setThickness(dp(6f)).setColor(argb(track)).build(),
                )
                .build()

        fun layout(c: Context, f: Feed, now: Long): LayoutElementBuilders.LayoutElement {
            // The phone's theme colours (the watch app follows them too).
            val ink = W.ink.toArgb()
            val ink2 = W.ink2.toArgb()
            val signal = W.signal.toArgb()
            val jamaatC = W.jamaat.toArgb()
            val onJamaat = W.onJamaat.toArgb()
            val track = W.track.toArgb()
            val col = Column.Builder().setWidth(expand()).setHorizontalAlignment(LayoutElementBuilders.HORIZONTAL_ALIGN_CENTER)
            val hero = f.hero(now) ?: return text(f.s("noPhone"), 13, ink2)
            val mark = f.markOf(hero)
            val fraction: Float
            if (mark == null) {
                fraction = ((now - hero.start).toFloat() / (hero.end - hero.start).coerceAtLeast(1)).coerceIn(0f, 1f)
                col.addContent(text(hero.name, 24, ink))
                col.addContent(text(f.digits("${f.s("adhanAt").replace("{time}", hero.startLabel)} · ${hero.jamaatLabel}"), 12, ink2))
                col.addContent(gap(4f))
                val at = if (hero.jamaat != null && hero.jamaat > now) hero.jamaat else hero.start.takeIf { it > now }
                if (at != null) {
                    col.addContent(text(f.minutes(at - now), 30, signal, bold = true))
                    val sub = if (at == hero.jamaat) f.s("toJamaat") else f.s("toStart").ifEmpty { null }?.replace("{name}", hero.name) ?: hero.toStart
                    col.addContent(text(sub, 12, ink2))
                }
                if (hero.silentFrom != null && hero.silentFrom > now) {
                    col.addContent(text(f.s("silentFrom").replace("{time}", f.digits(hero.silentFromLabel)), 11, ink2))
                }
                if (f.markTarget(now) != null) {
                    col.addContent(gap(6f))
                    // One tap marks it by the clock, like the app; with "ask" chosen it opens the choices.
                    col.addContent(button(f.s("prayed"), if (f.oneTap) here("tile_mark") else open(c, "mark"), jamaatC, onJamaat))
                }
            } else {
                fraction = 1f
                col.addContent(
                    LayoutElementBuilders.Image.Builder().setResourceId("masjid").setWidth(dp(30f)).setHeight(dp(30f))
                        .setColorFilter(LayoutElementBuilders.ColorFilter.Builder().setTint(argb(jamaatC)).build()).build(),
                )
                col.addContent(gap(4f))
                col.addContent(text("\u2068${hero.name}\u2069 ${f.label(mark).lowercase()}", 16, ink, bold = true))
                col.addContent(text(if (f.pending(hero)) f.s("savedHere") else f.s("synced"), 11, ink2))
                f.after(hero, 1).firstOrNull()?.let { n ->
                    col.addContent(gap(6f))
                    col.addContent(text("${f.s("next")} · \u2068${n.name}\u2069 ${f.digits(n.jamaatLabel.ifEmpty { n.startLabel })}", 13, ink))
                }
                col.addContent(gap(6f))
                col.addContent(button(f.s("undo").ifEmpty { "Undo" }, here("tile_undo"), 0, ink, outline = ink2))
            }
            return LayoutElementBuilders.Box.Builder()
                .setWidth(expand()).setHeight(expand())
                .setModifiers(ModifiersBuilders.Modifiers.Builder().setClickable(open(c, "home")).build())
                .addContent(ring(fraction, if (mark == null) signal else jamaatC, track))
                .addContent(col.build())
                .build()
        }
    }
}
