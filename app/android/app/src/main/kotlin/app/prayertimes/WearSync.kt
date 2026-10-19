package app.prayertimes

import android.content.Context
import android.util.Log
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.WearableListenerService
import org.json.JSONObject

/**
 * The phone's half of the watch link (Wear Data Layer). The phone sends the
 * same feed the widgets draw from as `/feed`; the watch sends marks back as
 * `/mark` messages, applied like a notification's mark.
 */
object WearSync {
    private const val TAG = "PrayerWear"
    const val FEED = "/feed"
    const val MARK = "/mark"

    fun pushFeed(c: Context, json: String) {
        runCatching {
            val req = PutDataMapRequest.create(FEED).apply {
                dataMap.putString("json", json)
                dataMap.putLong("at", System.currentTimeMillis())
            }.asPutDataRequest().setUrgent()
            Wearable.getDataClient(c).putDataItem(req)
                .addOnFailureListener { Log.i(TAG, "no watch: ${it.message}") }
        }.onFailure { Log.i(TAG, "Data Layer unavailable: ${it.message}") }
    }
}

class PhoneWearListener : WearableListenerService() {
    override fun onMessageReceived(e: MessageEvent) {
        if (e.path != WearSync.MARK) return
        val m = runCatching { JSONObject(String(e.data)) }.getOrNull() ?: return
        val key = m.optString("key")
        val status = m.optString("status")
        if (key.isEmpty() || status.isEmpty()) return
        ActionReceiver.queueMark(applicationContext, key, status, "watch")
        BackgroundRunner.run(applicationContext, null, "watch")
    }
}
