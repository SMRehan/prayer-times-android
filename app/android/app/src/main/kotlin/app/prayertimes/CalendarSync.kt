package app.prayertimes

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.provider.CalendarContract.Calendars
import android.provider.CalendarContract.Events
import android.util.Log
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.TimeZone

/**
 * "Add to calendar" (docs/design/data-and-backup.md, Calendar events):
 * writes the prayers as events in a calendar the user picks, or in a local
 * "Prayer times" calendar on this phone. The app keeps the ids of events
 * it wrote and only ever edits or deletes those.
 */
object CalendarSync {
    private const val TAG = "PrayerCalendar"
    const val REQ_CALENDAR = 4404
    private const val LOCAL_NAME = "Prayer times"
    private var pending: MethodChannel.Result? = null

    private fun prefs(c: Context) = c.getSharedPreferences("prayer_calendar", Context.MODE_PRIVATE)

    fun granted(c: Context) =
        c.checkSelfPermission(Manifest.permission.WRITE_CALENDAR) == PackageManager.PERMISSION_GRANTED &&
            c.checkSelfPermission(Manifest.permission.READ_CALENDAR) == PackageManager.PERMISSION_GRANTED

    fun requestPermission(c: Context, activity: Activity?, result: MethodChannel.Result) {
        if (granted(c) || activity == null) return result.success(granted(c))
        pending = result
        activity.requestPermissions(arrayOf(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR), REQ_CALENDAR)
    }

    fun onPermissionResult(c: Context) {
        pending?.success(granted(c))
        pending = null
    }

    /** Calendars the user can add events to: `[{id, name, account}]`. */
    fun calendars(c: Context): List<Map<String, Any?>> {
        if (!granted(c)) return emptyList()
        val out = mutableListOf<Map<String, Any?>>()
        c.contentResolver.query(
            Calendars.CONTENT_URI,
            arrayOf(Calendars._ID, Calendars.CALENDAR_DISPLAY_NAME, Calendars.ACCOUNT_NAME, Calendars.ACCOUNT_TYPE),
            "${Calendars.CALENDAR_ACCESS_LEVEL} >= ? AND ${Calendars.VISIBLE} = 1",
            arrayOf("${Calendars.CAL_ACCESS_CONTRIBUTOR}"),
            null,
        )?.use { cur ->
            while (cur.moveToNext()) {
                out.add(mapOf("id" to cur.getLong(0), "name" to cur.getString(1), "account" to cur.getString(2), "local" to (cur.getString(3) == "LOCAL")))
            }
        }
        return out
    }

    private fun localCalendar(c: Context): Long {
        c.contentResolver.query(
            Calendars.CONTENT_URI, arrayOf(Calendars._ID),
            "${Calendars.ACCOUNT_TYPE} = ? AND ${Calendars.CALENDAR_DISPLAY_NAME} = ?",
            arrayOf("LOCAL", LOCAL_NAME), null,
        )?.use { if (it.moveToFirst()) return it.getLong(0) }
        val uri = Calendars.CONTENT_URI.buildUpon()
            .appendQueryParameter(android.provider.CalendarContract.CALLER_IS_SYNCADAPTER, "true")
            .appendQueryParameter(Calendars.ACCOUNT_NAME, LOCAL_NAME)
            .appendQueryParameter(Calendars.ACCOUNT_TYPE, "LOCAL").build()
        val v = ContentValues().apply {
            put(Calendars.ACCOUNT_NAME, LOCAL_NAME)
            put(Calendars.ACCOUNT_TYPE, "LOCAL")
            put(Calendars.NAME, LOCAL_NAME)
            put(Calendars.CALENDAR_DISPLAY_NAME, LOCAL_NAME)
            put(Calendars.CALENDAR_COLOR, 0xFF213B34.toInt())
            put(Calendars.CALENDAR_ACCESS_LEVEL, Calendars.CAL_ACCESS_OWNER)
            put(Calendars.OWNER_ACCOUNT, LOCAL_NAME)
            put(Calendars.VISIBLE, 1)
            put(Calendars.SYNC_EVENTS, 1)
            put(Calendars.CALENDAR_TIME_ZONE, TimeZone.getDefault().id)
        }
        return ContentUris.parseId(c.contentResolver.insert(uri, v)!!)
    }

    /**
     * Makes the calendar match [json]: `{calendar (id, or -1 for this phone
     * only), busy, events: [{key, title, description, start, end}]}`.
     * Events whose key is gone are deleted; only our own ids are touched.
     */
    fun sync(c: Context, json: String) {
        if (!granted(c)) return
        val o = JSONObject(json)
        val wanted = o.optLong("calendar", -1).let { if (it < 0) localCalendar(c) else it }
        val busy = o.optBoolean("busy", true)
        val ids = known(c)
        // A different calendar than last time: clear the old one first.
        if (prefs(c).getLong("calendar", wanted) != wanted) {
            clear(c)
            ids.clear()
        }
        val events = o.optJSONArray("events") ?: JSONArray()
        val keep = mutableSetOf<String>()
        for (i in 0 until events.length()) {
            val e = events.getJSONObject(i)
            val key = e.getString("key")
            keep.add(key)
            val v = ContentValues().apply {
                put(Events.CALENDAR_ID, wanted)
                put(Events.TITLE, e.optString("title"))
                put(Events.DESCRIPTION, e.optString("description"))
                put(Events.DTSTART, e.getLong("start"))
                put(Events.DTEND, e.getLong("end"))
                put(Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
                put(Events.AVAILABILITY, if (busy) Events.AVAILABILITY_BUSY else Events.AVAILABILITY_FREE)
                put(Events.HAS_ALARM, 0)
            }
            val existing = ids[key]
            val updated = existing != null &&
                c.contentResolver.update(ContentUris.withAppendedId(Events.CONTENT_URI, existing), v, null, null) > 0
            if (!updated) {
                c.contentResolver.insert(Events.CONTENT_URI, v)?.let { ids[key] = ContentUris.parseId(it) }
            }
        }
        for ((key, id) in ids.toMap()) {
            if (key !in keep) {
                c.contentResolver.delete(ContentUris.withAppendedId(Events.CONTENT_URI, id), null, null)
                ids.remove(key)
            }
        }
        save(c, ids, wanted)
        Log.i(TAG, "calendar $wanted: ${ids.size} events")
    }

    /** Removes every event the app added, and nothing else. */
    fun clear(c: Context) {
        val ids = known(c)
        if (ids.isEmpty()) return
        if (granted(c)) {
            for (id in ids.values) c.contentResolver.delete(ContentUris.withAppendedId(Events.CONTENT_URI, id), null, null)
        }
        prefs(c).edit().remove("ids").apply()
    }

    private fun known(c: Context): MutableMap<String, Long> {
        val o = runCatching { JSONObject(prefs(c).getString("ids", "{}")!!) }.getOrDefault(JSONObject())
        return o.keys().asSequence().associateWith { o.getLong(it) }.toMutableMap()
    }

    private fun save(c: Context, ids: Map<String, Long>, calendar: Long) {
        prefs(c).edit().putString("ids", JSONObject(ids).toString()).putLong("calendar", calendar).apply()
    }
}
