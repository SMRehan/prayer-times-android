package app.prayertimes

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * The alert plan Dart computed (lib/core/alerts/alert_plan.dart), plus the
 * small state the native side keeps between alarms: which prayers are
 * marked, actions waiting for Dart, skipped silent windows and what
 * auto-silent changed.
 */
object AlertStore {
    private const val PREFS = "prayer_alerts"

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun planFile(c: Context) = File(c.filesDir, "alert_plan.json")

    @Synchronized
    fun savePlan(c: Context, json: String) {
        val tmp = File(c.filesDir, "alert_plan.json.tmp")
        tmp.writeText(json)
        tmp.renameTo(planFile(c))
        cachedPlan = null
    }

    private var cachedPlan: JSONObject? = null

    @Synchronized
    fun plan(c: Context): JSONObject {
        cachedPlan?.let { return it }
        val f = planFile(c)
        val p = if (f.exists()) runCatching { JSONObject(f.readText()) }.getOrNull() ?: JSONObject() else JSONObject()
        cachedPlan = p
        return p
    }

    /** Events in time order. */
    fun events(c: Context): List<JSONObject> {
        val arr = plan(c).optJSONArray("events") ?: return emptyList()
        return (0 until arr.length()).map { arr.getJSONObject(it) }.sortedBy { it.optLong("at") }
    }

    fun event(c: Context, id: String): JSONObject? = events(c).firstOrNull { it.optString("id") == id }

    /** Notification channel names, in the interface language. */
    fun channelName(c: Context, id: String, fallback: String): String =
        plan(c).optJSONObject("channels")?.optString(id)?.takeIf { it.isNotEmpty() } ?: fallback

    fun look(c: Context): JSONObject = plan(c).optJSONObject("look") ?: JSONObject()

    fun lastHandled(c: Context): Long = prefs(c).getLong("lastHandled", 0)

    fun setLastHandled(c: Context, at: Long) = prefs(c).edit().putLong("lastHandled", at).apply()

    // Marked prayers, so "Did you pray?" and "Ending soon" stay quiet once a
    // prayer is marked, even before Dart rebuilds the plan.
    fun isMarked(c: Context, key: String?): Boolean {
        if (key == null) return false
        // Unmarked here (a notification, the watch, automation) since Dart last rebuilt: not marked.
        if (localMark(c, key) == "none") return false
        if (prefs(c).getStringSet("markedLocal", emptySet())!!.contains(key)) return true
        val arr = plan(c).optJSONArray("marked") ?: return false
        return (0 until arr.length()).any { arr.optString(it) == key }
    }

    fun addMarkedLocal(c: Context, key: String) {
        val s = prefs(c).getStringSet("markedLocal", emptySet())!!.toMutableSet()
        s.add(key)
        prefs(c).edit().putStringSet("markedLocal", s).apply()
    }

    fun removeMarkedLocal(c: Context, key: String) {
        val s = prefs(c).getStringSet("markedLocal", emptySet())!!.toMutableSet()
        if (s.remove(key)) prefs(c).edit().putStringSet("markedLocal", s).apply()
    }

    fun clearMarkedLocal(c: Context) = prefs(c).edit().remove("markedLocal").remove("markedLocalStatus").apply()

    /**
     * After a new widget feed: forgets the local marks it already shows (the same status, or unmarked for a
     * local "none") and those for prayers it no longer has; keeps any made after the feed was built.
     */
    fun reconcileLocal(c: Context, feed: WidgetFeed) {
        val p = prefs(c)
        val status = runCatching { JSONObject(p.getString("markedLocalStatus", "{}")!!) }.getOrDefault(JSONObject())
        val byKey = feed.all.associateBy { it.key }
        val keep = JSONObject()
        val keepSet = mutableSetOf<String>()
        for (key in status.keys()) {
            val local = status.optString(key)
            val inFeed = byKey[key] ?: continue
            val shown = if (local == "none") inFeed.mark == null else inFeed.mark == local
            if (!shown) {
                keep.put(key, local)
                if (local != "none") keepSet += key
            }
        }
        p.edit().putString("markedLocalStatus", keep.toString()).putStringSet("markedLocal", keepSet).apply()
    }

    /**
     * The status of a mark made here (widget, notification, watch, automation) that Dart hasn't applied to
     * the feed yet; "none" for one taken back here.
     */
    fun localMark(c: Context, key: String): String? =
        runCatching { JSONObject(prefs(c).getString("markedLocalStatus", "{}")!!).optString(key).ifEmpty { null } }.getOrNull()

    fun setLocalMark(c: Context, key: String, status: String) {
        val o = runCatching { JSONObject(prefs(c).getString("markedLocalStatus", "{}")!!) }.getOrDefault(JSONObject())
        o.put(key, status)
        prefs(c).edit().putString("markedLocalStatus", o.toString()).apply()
    }

    // Actions for Dart (marks from notifications, MARK broadcasts).
    @Synchronized
    fun enqueue(c: Context, item: JSONObject) {
        val arr = JSONArray(prefs(c).getString("queue", "[]"))
        arr.put(item)
        prefs(c).edit().putString("queue", arr.toString()).apply()
    }

    @Synchronized
    fun takeQueue(c: Context): String {
        val q = prefs(c).getString("queue", "[]")!!
        prefs(c).edit().putString("queue", "[]").apply()
        return q
    }

    fun queueSize(c: Context): Int = JSONArray(prefs(c).getString("queue", "[]")).length()

    // Silent windows the user skipped ("Skip silence today").
    fun skipSilence(c: Context, silentId: String) {
        val s = prefs(c).getStringSet("skipped", emptySet())!!.toMutableSet()
        s.add(silentId)
        // Keep the last few days only.
        val keep = s.sorted().takeLast(40).toSet()
        prefs(c).edit().putStringSet("skipped", keep).apply()
    }

    fun isSkipped(c: Context, silentId: String?): Boolean =
        silentId != null && prefs(c).getStringSet("skipped", emptySet())!!.contains(silentId)

    fun toJsonArray(list: List<String>): JSONArray = JSONArray().apply { list.forEach { put(it) } }
}
