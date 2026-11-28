package app.prayertimes.wear

import android.content.ComponentName
import android.content.Context
import android.net.Uri
import android.util.Log
import androidx.wear.tiles.TileService
import androidx.wear.watchface.complications.datasource.ComplicationDataSourceUpdateRequester
import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.PutDataMapRequest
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
    /** A mark the phone has not confirmed within this long is dropped (it was applied and overridden, or lost). */
    private const val MARK_TTL_MS = 36 * 3_600_000L
    /** A feed built this long after a mark that still disagrees with it means the phone chose otherwise. */
    private const val GRACE_MS = 120_000L

    private val state = MutableStateFlow<Feed?>(null)
    val feed: StateFlow<Feed?> get() = state

    /** True once the stored feed has been read (or found missing): until then the app draws a blank page. */
    private val loadedState = MutableStateFlow(false)
    val loaded: StateFlow<Boolean> get() = loadedState

    /** The parsed feed JSON, kept so a mark rebuilds the Feed without reading and parsing the file again. */
    @Volatile private var raw: JSONObject? = null

    /** Slow work off the main thread: tile and complication refreshes, and sending marks to the phone. */
    private val background = java.util.concurrent.Executors.newSingleThreadExecutor()

    /** Feed fields the watch never reads, dropped before saving so every load parses less. */
    private val unusedPrayerKeys = listOf("strip", "endLabel", "jamaatFull", "startFull", "markLabel", "startAt", "jamaatAt", "prefAt", "endAt")

    private fun file(c: Context) = File(c.filesDir, "feed.json")
    private fun prefs(c: Context) = c.getSharedPreferences("watch_marks", Context.MODE_PRIVATE)

    @Synchronized
    fun load(c: Context): Feed? {
        state.value?.let { loadedState.value = true; return it }
        val f = file(c)
        if (!f.exists()) {
            loadedState.value = true
            return null
        }
        return runCatching {
            val json = JSONObject(f.readText())
            raw = json
            Feed(json, localMarks(c))
        }.getOrNull().also {
            if (it != null) state.value = it
            loadedState.value = true
        }
    }

    /** Drops the fields no watch screen reads (the phone's strip, labels for its own screens). */
    private fun trim(json: JSONObject): JSONObject {
        val days = json.optJSONArray("days") ?: return json
        for (i in 0 until days.length()) {
            val ps = days.optJSONObject(i)?.optJSONArray("prayers") ?: continue
            for (j in 0 until ps.length()) ps.optJSONObject(j)?.let { p -> unusedPrayerKeys.forEach { p.remove(it) } }
        }
        return json
    }

    @Synchronized
    fun save(c: Context, json: String) {
        // Parse first: a broken feed must not replace the good one on disk.
        val parsed = runCatching { trim(JSONObject(json)) }.getOrNull() ?: return
        val tmp = File(c.filesDir, "feed.json.tmp")
        tmp.writeText(parsed.toString())
        tmp.renameTo(file(c))
        raw = parsed
        val builtAt = parsed.optLong("builtAt")
        val fromPhone = Feed(parsed)
        val phoneMarks = fromPhone.days.flatMap { it.prayers }.associate { it.key to it.mark }
        val firstDay = fromPhone.days.firstOrNull()?.date.orEmpty()
        val now = System.currentTimeMillis()
        val kept = entries(c).filter { (key, e) ->
            val (status, madeAt) = e
            val theirs = phoneMarks[key]
            val matches = (theirs ?: "none") == status
            val settled = builtAt >= madeAt && (matches || builtAt - madeAt > GRACE_MS)
            val expired = now - madeAt > MARK_TTL_MS || (firstDay.isNotEmpty() && key.substringBefore('/') < firstDay)
            !settled && !expired
        }
        for (key in entries(c).keys - kept.keys) forget(c, key)
        prefs(c).edit().clear().apply { kept.forEach { (k, v) -> putString(k, "${v.first}|${v.second}") } }.apply()
        state.value = Feed(parsed, kept.mapValues { it.value.first })
        loadedState.value = true
        WatchAlerts.arm(c, state.value)
        refreshSurfaces(c)
    }

    private fun entries(c: Context): Map<String, Pair<String, Long>> =
        prefs(c).all.mapNotNull { (k, v) ->
            (v as? String)?.let { k to (it.substringBefore('|') to (it.substringAfter('|', "").toLongOrNull() ?: 0L)) }
        }.toMap()

    private fun localMarks(c: Context): Map<String, String> = entries(c).mapValues { it.value.first }

    /**
     * Marks here at once, then tells the phone. The screen updates from the feed already in memory (no file
     * read, no parse of the text); the tile, complications and the phone are told off the main thread.
     */
    @Synchronized
    fun mark(c: Context, key: String, status: String) {
        val app = c.applicationContext
        prefs(app).edit().putString(key, "$status|${System.currentTimeMillis()}").apply()
        val json = raw ?: runCatching { JSONObject(file(app).readText()) }.getOrNull()?.also { raw = it }
        if (json != null) runCatching { state.value = Feed(json, localMarks(app)) }
        background.execute {
            refreshSurfaces(app)
            sendPending(app)
        }
    }

    /** Reads the stored feed and sends waiting marks, off the main thread (the app's start). */
    fun loadInBackground(c: Context) {
        val app = c.applicationContext
        background.execute {
            load(app)
            sendPending(app)
        }
    }

    /**
     * Hands every mark the phone hasn't confirmed to the Data Layer as a
     * `/mark/<key>` item. The Data Layer keeps it and delivers it when the
     * phone is next in reach; an unchanged item is not sent twice. Called
     * after a mark, when the app opens and when the phone sends data.
     */
    fun sendPending(c: Context) {
        for ((key, e) in entries(c)) {
            val req = PutDataMapRequest.create("/mark/$key").apply {
                dataMap.putString("status", e.first)
                dataMap.putLong("madeAt", e.second)
            }.asPutDataRequest().setUrgent()
            Wearable.getDataClient(c).putDataItem(req)
                .addOnFailureListener { Log.i(TAG, "mark $key not queued: ${it.message}") }
        }
        // Also as a message to a phone in reach: a phone app from before the data items only listens for messages.
        val pending = entries(c)
        if (pending.isEmpty()) return
        Wearable.getNodeClient(c).connectedNodes.addOnSuccessListener { nodes ->
            for (n in nodes) for ((key, e) in pending) {
                val msg = JSONObject().put("key", key).put("status", e.first).put("madeAt", e.second).toString().toByteArray()
                Wearable.getMessageClient(c).sendMessage(n.id, "/mark", msg)
            }
        }
    }

    /** The phone has the mark: the queued item can go. */
    private fun forget(c: Context, key: String) {
        runCatching { Wearable.getDataClient(c).deleteDataItems(Uri.parse("wear://*/mark/$key")) }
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
    /** A newer watch app from the phone (More › Send to watch): Play services writes it to a file... */
    override fun onChannelOpened(channel: com.google.android.gms.wearable.ChannelClient.Channel) {
        if (channel.path.startsWith("/update-apk/")) WatchInstaller.receiveStart(applicationContext, channel)
    }

    /** ...and this runs once it is complete: staged for "Tap to install". */
    override fun onInputClosed(channel: com.google.android.gms.wearable.ChannelClient.Channel, closeReason: Int, appSpecificErrorCode: Int) {
        if (channel.path.startsWith("/update-apk/")) WatchInstaller.received(applicationContext, channel, closeReason)
    }

    override fun onDataChanged(events: DataEventBuffer) {
        for (e in events) {
            if (e.type != DataEvent.TYPE_CHANGED || e.dataItem.uri.path != "/feed") continue
            val json = DataMapItem.fromDataItem(e.dataItem).dataMap.getString("json") ?: continue
            WatchStore.save(applicationContext, json)
            WatchStore.sendPending(applicationContext)
            WatchInstaller.reportVersion(applicationContext)
        }
    }
}
