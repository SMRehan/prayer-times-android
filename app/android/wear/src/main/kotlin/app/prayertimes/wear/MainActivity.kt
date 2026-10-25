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
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentHeight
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
import androidx.compose.ui.text.style.LineHeightStyle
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
    WatchRoot(start)
}

fun t(size: Int, color: Color = W.ink, weight: FontWeight = FontWeight.Normal, family: FontFamily = W.plex) =
    TextStyle(fontSize = size.sp, color = color, fontWeight = weight, fontFamily = family)

@Composable
fun Message(text: String) {
    Box(Modifier.fillMaxSize().padding(28.dp), contentAlignment = Alignment.Center) {
        Text(text, style = t(14, W.ink2), textAlign = TextAlign.Center)
    }
}

/** A list that narrows toward the top and bottom of the round screen. */
@Composable
fun RoundList(content: ScalingLazyListScope.() -> Unit) {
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

/** Prayer names: Nastaliq for Urdu, the system's Arabic face for Arabic names, Plex for English. */
@Composable
fun Name(text: String, size: Int, color: Color = W.ink) {
    val arabicScript = text.any { it in '؀'..'ۿ' }
    if (arabicScript && !W.nastaliqNames) {
        Text(text, style = t(size, color, FontWeight.SemiBold, family = FontFamily.Default))
        return
    }
    val urdu = arabicScript
    // Nastaliq reaches well above and below its line: centre the glyphs in a generous
    // line and never trim it, so a name is not cut off or pushed low in a row.
    Text(
        text,
        style = if (urdu) {
            t(size, color, family = W.nastaliq).copy(
                lineHeight = (size * 1.7).sp,
                lineHeightStyle = LineHeightStyle(LineHeightStyle.Alignment.Center, LineHeightStyle.Trim.None),
            )
        } else {
            t(size - 2, color, FontWeight.SemiBold)
        },
        modifier = Modifier.wrapContentHeight(align = Alignment.CenterVertically, unbounded = true)
            .then(if (urdu) Modifier.offset(y = (-(size * 0.1)).dp) else Modifier),
    )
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
