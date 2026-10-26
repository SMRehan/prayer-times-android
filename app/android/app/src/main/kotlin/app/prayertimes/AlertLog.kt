package app.prayertimes

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * What the alert system did, for the Alert log screen: each event as it fired (or was skipped) with the
 * outcome, newest first, and the events still planned. Kept small: the last [MAX] entries.
 */
object AlertLog {
    private const val KEY = "log"
    private const val MAX = 150

    private fun row(e: JSONObject): JSONObject {
        val d = e.optJSONObject("data")
        return JSONObject()
            .put("at", e.optLong("at"))
            .put("kind", e.optString("kind"))
            .put("id", e.optString("id"))
            .put("title", e.optString("title"))
            // The sound moment (start, azan, prefBeep, endBeep) or the live phase (approach, started, ...).
            .put("detail", d?.optString("moment")?.ifEmpty { null } ?: d?.optString("phase") ?: "")
            .put("type", d?.optString("type") ?: "")
    }

    @Synchronized
    fun record(c: Context, e: JSONObject, outcome: String, replay: Boolean = false) {
        val old = runCatching { JSONArray(AlertStore.prefs(c).getString(KEY, "[]")) }.getOrDefault(JSONArray())
        val next = JSONArray().put(row(e).put("firedAt", System.currentTimeMillis()).put("outcome", outcome).put("replay", replay))
        for (i in 0 until minOf(old.length(), MAX - 1)) next.put(old.get(i))
        AlertStore.prefs(c).edit().putString(KEY, next.toString()).apply()
    }

    fun fired(c: Context): JSONArray =
        runCatching { JSONArray(AlertStore.prefs(c).getString(KEY, "[]")) }.getOrDefault(JSONArray())

    /** The next events in the stored plan, soonest first. */
    fun planned(c: Context, now: Long = System.currentTimeMillis(), limit: Int = 60): JSONArray {
        val out = JSONArray()
        AlertStore.events(c).filter { it.optLong("at") > now }.take(limit).forEach { out.put(row(it)) }
        return out
    }
}
