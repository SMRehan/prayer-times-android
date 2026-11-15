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
 * `app.prayertimes.TIMES_RESULT`, and `app.prayertimes.MARKS` answers with
 * this phone's own recent marks as `app.prayertimes.MARKS_RESULT`. All do
 * nothing until the user turns automation on, so no other app can mark
 * prayers or read them by default.
 */
class AutomationReceiver : BroadcastReceiver() {
    companion object {
        const val MARK = "app.prayertimes.MARK"
        const val MARKED = "app.prayertimes.MARKED"
        const val TIMES = "app.prayertimes.TIMES"
        const val TIMES_RESULT = "app.prayertimes.TIMES_RESULT"
        const val TIMES_CHANGED = "app.prayertimes.TIMES_CHANGED"
        const val MARKS = "app.prayertimes.MARKS"
        const val MARKS_RESULT = "app.prayertimes.MARKS_RESULT"
        private const val TAG = "PrayerAutomation"
        private val fields = listOf("id", "key", "status", "prayed_at", "at", "device")

        /**
         * After the feed is rebuilt: if a day that was in the last feed now
         * has different start, jamaat, end or late times, announce
         * `app.prayertimes.TIMES_CHANGED` (extras `from` and `to`, the dates
         * that changed) so Tasker can forward the new times. A day newly
         * entering the window, as the date rolls over, is not a change.
         */
        fun timesChanged(c: Context, feed: WidgetFeed) {
            val now = System.currentTimeMillis()
            val today = feed.today(now) ?: return
            val days = feed.days.filter { it.date >= today.date }.take(14)
            val sigs = JSONObject()
            for (d in days) {
                sigs.put(d.date, d.prayers.joinToString(",") { "${it.start}/${it.jamaat}/${it.end}/${it.lateAt}" }.hashCode())
            }
            val prefs = AlertStore.prefs(c)
            val last = runCatching { JSONObject(prefs.getString("timesSigs", null) ?: "") }.getOrNull()
            prefs.edit().putString("timesSigs", sigs.toString()).apply()
            if (last == null || !enabled(c)) return
            val changed = days.map { it.date }.filter { last.has(it) && last.getInt(it) != sigs.getInt(it) }
            if (changed.isEmpty()) return
            c.sendBroadcast(Intent(TIMES_CHANGED).putExtra("from", changed.first()).putExtra("to", changed.last()))
            Log.i(TAG, "TIMES_CHANGED ${changed.first()} to ${changed.last()}")
        }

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

        /**
         * Dart's answer to `MARKS`: `json` is the hub's catch-up request body
         * as is, or `error` says why there is none.
         */
        fun broadcastMarks(c: Context, args: Map<*, *>) {
            if (!enabled(c)) return
            val i = Intent(MARKS_RESULT)
            (args["json"] as? String)?.let { i.putExtra("json", it) }
            (args["error"] as? String)?.let { i.putExtra("error", it) }
            c.sendBroadcast(i)
            Log.i(TAG, "MARKS_RESULT ${if (i.hasExtra("error")) "error ${args["error"]}" else "sent"}")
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
                val status = extras.optString("status")
                if (status == "none") AlertStore.removeMarkedLocal(c, extras.optString("key"))
                AlertStore.setLocalMark(c, extras.optString("key"), status)
                WidgetUpdater.updateAll(c)
                BackgroundRunner.run(c, goAsync(), "automation")
            }
            TIMES -> c.sendBroadcast(times(c, intent.getStringExtra("days")?.toIntOrNull() ?: intent.getIntExtra("days", 1)))
            // The marks live in Dart's database, so Dart answers, after the
            // queue's other items.
            MARKS -> {
                val item = JSONObject().put("type", "marks_request").put("at", System.currentTimeMillis())
                intent.getStringExtra("from")?.let { item.put("from", it) }
                intent.getStringExtra("to")?.let { item.put("to", it) }
                AlertStore.enqueue(c, item)
                BackgroundRunner.run(c, goAsync(), "automation")
            }
        }
    }

    /**
     * Today's times from the widget feed: start, jamaat and end per prayer.
     * With `days` (1 to 14) the `json` extra is `{"days": [{date, prayers:
     * [{key, start, jamaat, end, late, status}]}]}`, all ISO UTC, jamaat null
     * when there is none; `late` is where the prayer starts counting as late.
     * Jumu'ah is `YYYY-MM-DD/dhuhr`, like marks.
     */
    private fun times(c: Context, days: Int): Intent {
        val out = Intent(TIMES_RESULT)
        val feed = WidgetFeed.load(c) ?: return out.putExtra("error", "not ready")
        val now = System.currentTimeMillis()
        val today = feed.today(now) ?: return out.putExtra("error", "not ready")
        out.putExtra("date", today.date).putExtra("place", feed.place)
        for (p in today.prayers) {
            val name = p.key.substringAfter('/')
            out.putExtra("${name}_start", iso(p.start))
            out.putExtra("${name}_end", iso(p.end))
            out.putExtra("${name}_late", iso(p.lateAt))
            out.putExtra("${name}_jamaat", p.jamaat?.let(::iso) ?: "")
            out.putExtra("${name}_status", feed.markOf(c, p) ?: "")
        }
        out.putExtra("json", daysJson(c, feed, today.date, days.coerceIn(1, 14)).toString())
        Log.i(TAG, "TIMES_RESULT ${today.date} ${feed.place}: ${days.coerceIn(1, 14)} day(s)")
        return out
    }

    private fun iso(ms: Long) = java.time.Instant.ofEpochMilli(ms).toString()

    private fun daysJson(c: Context, feed: WidgetFeed, from: String, n: Int): JSONObject {
        val arr = JSONArray()
        for (d in feed.days.filter { it.date >= from }.take(n)) {
            val ps = JSONArray()
            for (p in d.prayers) {
                ps.put(JSONObject()
                    .put("key", p.key)
                    .put("start", iso(p.start))
                    .put("jamaat", p.jamaat?.let(::iso) ?: JSONObject.NULL)
                    .put("end", iso(p.end))
                    .put("late", iso(p.lateAt))
                    .put("status", feed.markOf(c, p) ?: JSONObject.NULL))
            }
            arr.put(JSONObject().put("date", d.date).put("prayers", ps))
        }
        return JSONObject().put("days", arr)
    }
}
