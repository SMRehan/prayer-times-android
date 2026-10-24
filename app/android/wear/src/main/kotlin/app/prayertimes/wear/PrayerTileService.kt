package app.prayertimes.wear

import android.content.Context
import androidx.wear.protolayout.ActionBuilders
import androidx.wear.protolayout.ColorBuilders.argb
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
        val feed = WatchStore.load(this)
        val root = if (feed == null) text("Prayer times", 14, W_INK2) else layout(this, feed, now)
        return Futures.immediateFuture(
            TileBuilders.Tile.Builder()
                .setResourcesVersion("1")
                .setFreshnessIntervalMillis(60_000)
                .setTileTimeline(TimelineBuilders.Timeline.fromLayoutElement(root))
                .build(),
        )
    }

    override fun onTileResourcesRequest(req: RequestBuilders.ResourcesRequest): ListenableFuture<ResourceBuilders.Resources> =
        Futures.immediateFuture(ResourceBuilders.Resources.Builder().setVersion("1").build())

    companion object {
        private const val W_INK = 0xFFE3EAE7.toInt()
        private const val W_INK2 = 0xFFA8B4AF.toInt()
        private const val W_SIGNAL = 0xFFEDBB64.toInt()
        private const val W_JAMAAT = 0xFF71BD9D.toInt()
        private const val W_ON_JAMAAT = 0xFF0C1915.toInt()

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

        private fun button(c: Context, label: String, screen: String): LayoutElementBuilders.LayoutElement =
            LayoutElementBuilders.Box.Builder()
                .setWidth(dp(120f)).setHeight(dp(44f))
                .setModifiers(
                    ModifiersBuilders.Modifiers.Builder()
                        .setClickable(open(c, screen))
                        .setBackground(
                            ModifiersBuilders.Background.Builder().setColor(argb(W_JAMAAT))
                                .setCorner(ModifiersBuilders.Corner.Builder().setRadius(dp(22f)).build()).build(),
                        )
                        .setSemantics(ModifiersBuilders.Semantics.Builder().setContentDescription(label).build())
                        .build(),
                )
                .addContent(text(label, 15, W_ON_JAMAAT, bold = true))
                .build()

        fun layout(c: Context, f: Feed, now: Long): LayoutElementBuilders.LayoutElement {
            val col = Column.Builder().setWidth(expand()).setHorizontalAlignment(LayoutElementBuilders.HORIZONTAL_ALIGN_CENTER)
            val hero = f.hero(now) ?: return text(f.s("noPhone"), 13, W_INK2)
            val mark = f.markOf(hero)
            col.addContent(text(hero.name, 24, W_INK))
            if (mark == null) {
                col.addContent(text(f.digits("${f.s("adhanAt").replace("{time}", hero.startLabel)} · ${hero.jamaatLabel}"), 12, W_INK2))
                col.addContent(gap(4f))
                val at = if (hero.jamaat != null && hero.jamaat > now) hero.jamaat else hero.start.takeIf { it > now }
                if (at != null) {
                    col.addContent(text(f.minutes(at - now), 28, W_SIGNAL, bold = true))
                    val sub = if (at == hero.jamaat) f.s("toJamaat") else f.s("toStart").ifEmpty { null }?.replace("{name}", hero.name) ?: hero.toStart
                    col.addContent(text(sub, 12, W_INK2))
                }
                if (hero.silentFrom != null && hero.silentFrom > now) {
                    col.addContent(text(f.s("silentFrom").replace("{time}", f.digits(hero.silentFromLabel)), 11, W_INK2))
                }
                if (f.markTarget(now) != null) {
                    col.addContent(gap(6f))
                    col.addContent(button(c, f.s("prayed"), "mark"))
                }
            } else {
                col.addContent(text(f.label(mark), 16, W_JAMAAT, bold = true))
                col.addContent(text(if (f.pending(hero)) f.s("savedHere") else f.s("synced"), 11, W_INK2))
                f.after(hero, 1).firstOrNull()?.let { n ->
                    col.addContent(gap(8f))
                    // First-strong isolates keep an Urdu name from reordering the line.
                    col.addContent(text("${f.s("next")} · \u2068${n.name}\u2069 ${f.digits(n.jamaatLabel.ifEmpty { n.startLabel })}", 13, W_INK))
                }
            }
            return LayoutElementBuilders.Box.Builder()
                .setWidth(expand()).setHeight(expand())
                .setModifiers(ModifiersBuilders.Modifiers.Builder().setClickable(open(c, "home")).build())
                .addContent(col.build())
                .build()
        }
    }
}
