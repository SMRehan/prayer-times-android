package app.prayertimes

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * Automation hooks (docs/design/data-and-backup.md): `app.prayertimes.MARK`
 * marks a prayer, `app.prayertimes.TIMES` answers with today's times as
 * `app.prayertimes.TIMES_RESULT`. Both do nothing until the user turns
 * automation on, so no other app can mark prayers by default.
 */
class AutomationReceiver : BroadcastReceiver() {
    companion object {
        const val MARK = "app.prayertimes.MARK"
        const val MARKED = "app.prayertimes.MARKED"
        const val TIMES = "app.prayertimes.TIMES"
        const val TIMES_RESULT = "app.prayertimes.TIMES_RESULT"
        private const val TAG = "PrayerAutomation"
        private val fields = listOf("id", "key", "status", "prayed_at", "at", "device")

        fun enabled(c: Context) = AlertStore.prefs(c).getBoolean("automation", false)

        fun setEnabled(c: Context, on: Boolean) = AlertStore.prefs(c).edit().putBoolean("automation", on).apply()

        /** Announces a mark made here, for Tasker, Automate and other automation apps. */
        fun broadcastMarked(c: Context, extras: Map<*, *>) {
            if (!enabled(c)) return
            val i = Intent(MARKED)
            for ((k, v) in extras) if (k is String && v is String) i.putExtra(k, v)
            c.sendBroadcast(i)
            Log.i(TAG, "MARKED ${extras["key"]} ${extras["status"]}")
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val c = context.applicationContext
        if (!enabled(c)) {
            Log.i(TAG, "${intent.action} ignored: automation is off")
            return
        }
        when (intent.action) {
            MARK -> {
                val extras = JSONObject()
                for (f in fields) intent.getStringExtra(f)?.let { extras.put(f, it) }
                if (!extras.has("key") || !extras.has("status")) {
                    Log.w(TAG, "MARK ignored: needs key and status")
                    return
                }
                AlertStore.enqueue(c, JSONObject().put("type", "remote").put("extras", extras).put("at", System.currentTimeMillis()))
                extras.optString("status").takeIf { it != "none" }?.let { AlertStore.setLocalMark(c, extras.optString("key"), it) }
                WidgetUpdater.updateAll(c)
                BackgroundRunner.run(c, goAsync(), "automation")
            }
            TIMES -> c.sendBroadcast(times(c))
        }
    }

    /** Today's times from the widget feed: start, jamaat and end per prayer. */
    private fun times(c: Context): Intent {
        val out = Intent(TIMES_RESULT)
        val feed = WidgetFeed.load(c) ?: return out.putExtra("error", "not ready")
        val now = System.currentTimeMillis()
        val day = feed.today(now) ?: return out.putExtra("error", "not ready")
        fun iso(ms: Long) = java.time.Instant.ofEpochMilli(ms).toString()
        val json = JSONArray()
        out.putExtra("date", day.date).putExtra("place", feed.place)
        for (p in day.prayers) {
            val name = p.key.substringAfter('/')
            out.putExtra("${name}_start", iso(p.start))
            out.putExtra("${name}_end", iso(p.end))
            out.putExtra("${name}_jamaat", p.jamaat?.let(::iso) ?: "")
            out.putExtra("${name}_status", feed.markOf(c, p) ?: "")
            json.put(JSONObject()
                .put("key", p.key)
                .put("start", iso(p.start))
                .put("jamaat", p.jamaat?.let(::iso) ?: JSONObject.NULL)
                .put("end", iso(p.end))
                .put("status", feed.markOf(c, p) ?: JSONObject.NULL))
        }
        Log.i(TAG, "TIMES_RESULT ${day.date} ${feed.place}: ${day.prayers.size} prayers")
        return out.putExtra("json", json.toString())
    }
}
