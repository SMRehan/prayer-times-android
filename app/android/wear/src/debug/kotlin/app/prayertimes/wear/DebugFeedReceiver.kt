package app.prayertimes.wear

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import java.io.File

/**
 * Debug builds only: loads a feed without a paired phone.
 *   adb push feed.json /data/local/tmp/feed.json && adb shell chmod 644 /data/local/tmp/feed.json
 *   adb shell am broadcast -n app.prayertimes/app.prayertimes.wear.DebugFeedReceiver
 */
class DebugFeedReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val f = File(intent.getStringExtra("path") ?: "/data/local/tmp/feed.json")
        val text = runCatching { f.readText() }.getOrElse {
            Log.w("PrayerWatch", "can't read $f: ${it.message}")
            return
        }
        WatchStore.save(c.applicationContext, text)
        Log.i("PrayerWatch", "feed loaded from $f (${text.length} chars)")
    }
}
