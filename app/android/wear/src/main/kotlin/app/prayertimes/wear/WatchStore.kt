package app.prayertimes.wear

import android.content.ComponentName
import android.content.Context
import android.util.Log
import androidx.wear.tiles.TileService
import androidx.wear.watchface.complications.datasource.ComplicationDataSourceUpdateRequester
import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.WearableListenerService
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import org.json.JSONObject
import java.io.File

/**
 * The feed on the watch: the latest from the phone, plus marks made here
 * until the phone confirms them. Everything on the watch reads this.
 */
object WatchStore {
    private const val TAG = "PrayerWatch"
    private val state = MutableStateFlow<Feed?>(null)
    val feed: StateFlow<Feed?> get() = state

    private fun file(c: Context) = File(c.filesDir, "feed.json")
    private fun prefs(c: Context) = c.getSharedPreferences("watch_marks", Context.MODE_PRIVATE)

    fun load(c: Context): Feed? {
        state.value?.let { return it }
        val f = file(c)
        if (!f.exists()) return null
        return runCatching { Feed(JSONObject(f.readText()), localMarks(c)) }.getOrNull()?.also { state.value = it }
    }

    @Synchronized
    fun save(c: Context, json: String) {
        val tmp = File(c.filesDir, "feed.json.tmp")
        tmp.writeText(json)
        tmp.renameTo(file(c))
        val feed = runCatching { JSONObject(json) }.getOrNull() ?: return
        // The phone's feed now carries every mark it applied; drop the ones it confirms.
        val confirmed = Feed(feed).days.flatMap { it.prayers }.filter { it.mark != null }.map { it.key }.toSet()
        val local = localMarks(c).filterKeys { it !in confirmed }
        prefs(c).edit().clear().apply { local.forEach { (k, v) -> putString(k, v) } }.apply()
        state.value = Feed(feed, local)
        WatchAlerts.arm(c, state.value)
        refreshSurfaces(c)
    }

    private fun localMarks(c: Context): Map<String, String> =
        prefs(c).all.mapNotNull { (k, v) -> (v as? String)?.let { k to it } }.toMap()

    /** Marks here at once, then tells the phone. */
    fun mark(c: Context, key: String, status: String) {
        prefs(c).edit().putString(key, status).apply()
        val f = file(c)
        if (f.exists()) state.value = Feed(JSONObject(f.readText()), localMarks(c))
        refreshSurfaces(c)
        sendPending(c)
    }

    /**
     * Sends every mark the phone hasn't confirmed yet. Called after a mark,
     * when the app opens and when the phone sends data, so a mark made away
     * from the phone arrives once they reconnect.
     */
    fun sendPending(c: Context) {
        val pending = localMarks(c)
        if (pending.isEmpty()) return
        Wearable.getNodeClient(c).connectedNodes.addOnSuccessListener { nodes ->
            if (nodes.isEmpty()) Log.i(TAG, "no phone connected; ${pending.size} mark(s) wait on the watch")
            for (n in nodes) for ((key, status) in pending) {
                val msg = JSONObject().put("key", key).put("status", status).toString().toByteArray()
                Wearable.getMessageClient(c).sendMessage(n.id, "/mark", msg)
            }
        }
    }

    /** Tile and complications redraw from the new data. */
    fun refreshSurfaces(c: Context) {
        runCatching { TileService.getUpdater(c).requestUpdate(PrayerTileService::class.java) }
        for (cls in Complications.services) {
            runCatching { ComplicationDataSourceUpdateRequester.create(c, ComponentName(c, cls)).requestUpdateAll() }
        }
    }
}

/** Receives the feed from the phone. */
class WatchListener : WearableListenerService() {
    override fun onDataChanged(events: DataEventBuffer) {
        for (e in events) {
            if (e.type != DataEvent.TYPE_CHANGED || e.dataItem.uri.path != "/feed") continue
            val json = DataMapItem.fromDataItem(e.dataItem).dataMap.getString("json") ?: continue
            WatchStore.save(applicationContext, json)
            WatchStore.sendPending(applicationContext)
        }
    }
}
