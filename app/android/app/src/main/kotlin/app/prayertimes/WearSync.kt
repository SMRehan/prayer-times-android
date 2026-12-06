package app.prayertimes

import android.content.Context
import android.util.Log
import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.WearableListenerService
import org.json.JSONObject
import java.security.MessageDigest

/**
 * The phone's half of the watch link (Wear Data Layer). The phone sends the
 * feed the widgets draw from, cut to a few days ([forWatch]), as `/feed`; the watch sends marks back as
 * `/mark/<key>` data items (kept by the Data Layer until the phone is in
 * reach), applied like a notification's mark.
 */
object WearSync {
    private const val TAG = "PrayerWear"
    const val FEED = "/feed"
    const val MARK = "/mark"
    private const val PREFS = "wear_sync"

    /**
     * Days of times the watch gets: yesterday (last night's Isha until Fajr), today and two more, so it keeps
     * working for a couple of days out of reach. The widgets' full fortnight is about 5 KB a day and brought the
     * feed near the Data Layer's 100 KB item limit.
     */
    private const val WATCH_DAYS = 4

    /** The widget feed cut to what the watch shows: [WATCH_DAYS] days from yesterday, everything else as is. */
    internal fun forWatch(json: String): String = runCatching {
        val o = JSONObject(json)
        val days = o.optJSONArray("days") ?: return json
        val kept = org.json.JSONArray()
        for (i in 0 until minOf(WATCH_DAYS, days.length())) kept.put(days.get(i))
        o.put("days", kept).toString()
    }.getOrDefault(json)

    /** Sends the watch its feed unless nothing but its build time changed since the last one. */
    fun pushFeed(c: Context, widgetJson: String) {
        runCatching {
            val json = forWatch(widgetJson)
            val digest = fingerprint(json)
            val prefs = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            // Unchanged feeds are still resent every few hours, in case the watch lost its copy.
            if (prefs.getString("feed", null) == digest && System.currentTimeMillis() - prefs.getLong("feedAt", 0L) < 6 * 3_600_000L) return
            // A Data Layer item holds at most 100 KB; a bigger feed is refused and the watch stops updating.
            val bytes = json.toByteArray().size
            val req = PutDataMapRequest.create(FEED).apply {
                dataMap.putString("json", json)
                dataMap.putLong("at", System.currentTimeMillis())
            }.asPutDataRequest().setUrgent()
            Wearable.getDataClient(c).putDataItem(req)
                .addOnSuccessListener {
                    prefs.edit().putString("feed", digest).putLong("feedAt", System.currentTimeMillis()).apply()
                    Log.i(TAG, "feed sent, $bytes bytes")
                }
                .addOnFailureListener { Log.w(TAG, "feed not sent ($bytes bytes): $it") }
        }.onFailure { Log.w(TAG, "feed not sent (${widgetJson.length} chars): $it") }
    }

    /** The feed without its build time, hashed: the same times, marks and strings give the same value. */
    private fun fingerprint(json: String): String {
        val body = runCatching { JSONObject(json).apply { remove("builtAt") }.toString() }.getOrDefault(json)
        return MessageDigest.getInstance("SHA-256").digest(body.toByteArray()).joinToString("") { "%02x".format(it) }
    }

    /** Applies a mark from the watch once: [madeAt] is when it was made there. */
    internal fun applyMark(c: Context, key: String, status: String, madeAt: Long) {
        if (key.isEmpty() || status.isEmpty()) return
        val prefs = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (madeAt > 0 && prefs.getLong("mark:$key", 0L) >= madeAt) return
        if (madeAt > 0) prefs.edit().putLong("mark:$key", madeAt).apply()
        ActionReceiver.queueMark(c, key, status, "watch")
        // A job holds the process open until the rebuild is written; the listener returns at once.
        BackgroundJob.start(c, "watch")
    }
}

class PhoneWearListener : WearableListenerService() {
    override fun onMessageReceived(e: MessageEvent) {
        if (e.path != WearSync.MARK) return
        val m = runCatching { JSONObject(String(e.data)) }.getOrNull() ?: return
        WearSync.applyMark(applicationContext, m.optString("key"), m.optString("status"), m.optLong("madeAt"))
    }

    override fun onDataChanged(events: DataEventBuffer) {
        for (e in events) {
            val path = e.dataItem.uri.path ?: continue
            if (e.type != DataEvent.TYPE_CHANGED || !path.startsWith("${WearSync.MARK}/")) continue
            val map = DataMapItem.fromDataItem(e.dataItem).dataMap
            WearSync.applyMark(applicationContext, path.removePrefix("${WearSync.MARK}/"), map.getString("status") ?: "", map.getLong("madeAt"))
        }
    }
}
