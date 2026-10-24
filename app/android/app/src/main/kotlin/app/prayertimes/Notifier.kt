package app.prayertimes

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/** Channels, notifications and the ongoing prayer notification (NotifBar board). */
object Notifier {
    const val CH_ADHAN = "adhan"
    const val CH_HEADS_UP = "headsUp"
    const val CH_PROMPTS = "prompts"
    const val CH_BAR = "bar"
    const val CH_SILENT = "silent"
    const val CH_REMINDERS = "reminders"

    const val ID_ADHAN = 1001
    const val ID_SILENT = 1003
    const val ID_BAR = 1005

    fun nm(c: Context) = c.getSystemService(NotificationManager::class.java)!!

    fun ensureChannels(c: Context) {
        val m = nm(c)
        fun ch(id: String, fallback: String, importance: Int, silent: Boolean) {
            val channel = NotificationChannel(id, AlertStore.channelName(c, id, fallback), importance)
            if (silent) channel.setSound(null, null)
            channel.setShowBadge(false)
            m.createNotificationChannel(channel)
        }
        // The adhan channel is silent: AdhanService plays the sound on the stream the user picked.
        ch(CH_ADHAN, "Adhan", NotificationManager.IMPORTANCE_HIGH, silent = true)
        ch(CH_HEADS_UP, "Jamaat heads-up", NotificationManager.IMPORTANCE_HIGH, silent = false)
        ch(CH_PROMPTS, "Did you pray and ending soon", NotificationManager.IMPORTANCE_DEFAULT, silent = false)
        ch(CH_BAR, "Prayer notification", NotificationManager.IMPORTANCE_LOW, silent = true)
        ch(CH_SILENT, "Auto-silent", NotificationManager.IMPORTANCE_LOW, silent = true)
        ch(CH_REMINDERS, "Reminders", NotificationManager.IMPORTANCE_HIGH, silent = false)
    }

    fun idFor(e: JSONObject): Int = 2000 + (e.optString("id").hashCode() and 0xFFFF)

    fun cancel(c: Context, id: Int) = nm(c).cancel(id)

    /**
     * Takes down what is on screen for a prayer once it is marked anywhere
     * (the app, a widget, the watch, another device): the jamaat heads-up,
     * "Did you pray?" and "Ending soon". Wear OS then drops the copy it
     * mirrored to the watch.
     */
    fun cancelForKey(c: Context, key: String) {
        for (e in AlertStore.events(c)) {
            if (e.optString("key") != key) continue
            when (e.optString("kind")) {
                "headsUp", "didYouPray", "endingSoon" -> cancel(c, idFor(e))
            }
        }
    }

    /** Every prayer the plan already counts as marked. */
    fun cancelForMarked(c: Context) {
        val marked = AlertStore.plan(c).optJSONArray("marked") ?: return
        for (i in 0 until marked.length()) cancelForKey(c, marked.optString(i))
    }

    private fun openApp(c: Context, route: String?): PendingIntent = PendingIntent.getActivity(
        c, (route ?: "today").hashCode(),
        Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra("route", route ?: "/today"),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /** A button's intent: `qibla` and `open` open the app, the rest go to ActionReceiver. */
    fun actionIntent(c: Context, e: JSONObject, action: String, notificationId: Int): PendingIntent = when (action) {
        "qibla" -> openApp(c, "/qibla")
        "open" -> openApp(c, "/today")
        else -> PendingIntent.getBroadcast(
            c, (e.optString("id") + action).hashCode(),
            Intent(c, ActionReceiver::class.java).setAction(ActionReceiver.ACTION)
                .putExtra("action", action)
                .putExtra("event", e.toString())
                .putExtra("notificationId", notificationId),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun builder(c: Context, channel: String): Notification.Builder =
        Notification.Builder(c, channel).setSmallIcon(R.drawable.ic_stat_prayer)
            .setColor(AlertStore.look(c).optInt("brand", Color.rgb(0x22, 0x3A, 0x34)))

    private fun addActions(c: Context, b: Notification.Builder, e: JSONObject, id: Int) {
        val actions = e.optJSONArray("actions") ?: JSONArray()
        for (i in 0 until minOf(actions.length(), 3)) {
            val a = actions.getJSONObject(i)
            b.addAction(Notification.Action.Builder(null, a.optString("label"), actionIntent(c, e, a.optString("action"), id)).build())
        }
    }

    fun post(c: Context, e: JSONObject, channel: String, id: Int) {
        ensureChannels(c)
        val b = builder(c, channel)
            .setContentTitle(e.optString("title"))
            .setContentText(e.optString("text"))
            .setStyle(Notification.BigTextStyle().bigText(e.optString("text")))
            .setContentIntent(openApp(c, "/today"))
            .setAutoCancel(true)
            .setCategory(if (channel == CH_HEADS_UP || channel == CH_REMINDERS) Notification.CATEGORY_REMINDER else Notification.CATEGORY_STATUS)
        addActions(c, b, e, id)
        nm(c).notify(id, b.build())
    }

    fun postSilent(c: Context, e: JSONObject) {
        ensureChannels(c)
        val until = e.optJSONObject("data")?.optLong("until") ?: 0L
        val b = builder(c, CH_SILENT)
            .setContentTitle(e.optString("title"))
            .setOngoing(true)
            .setContentIntent(openApp(c, "/more/auto-silent"))
            .setCategory(Notification.CATEGORY_STATUS)
        if (until > 0) b.setTimeoutAfter(until - System.currentTimeMillis() + 60_000)
        nm(c).notify(ID_SILENT, b.build())
    }

    /** The chip and accent colour for a phase (dark enough for white text): the Raycast menu bar's tones. */
    private fun tone(c: Context, name: String): Int = when (name) {
        "green" -> Color.rgb(0x2F, 0x6F, 0x58)
        "blue" -> Color.rgb(0x2F, 0x5F, 0x8F)
        "orange" -> Color.rgb(0xB0, 0x62, 0x10)
        "red" -> Color.rgb(0xB3, 0x40, 0x2F)
        else -> AlertStore.look(c).optInt("brand", Color.rgb(0x22, 0x3A, 0x34))
    }

    /** Re-shows the latest bar state that has begun (after a new plan or a reboot). */
    fun applyCurrentBar(c: Context) {
        val now = System.currentTimeMillis()
        val current = AlertStore.events(c).lastOrNull { it.optString("kind") == "bar" && it.optLong("at") <= now }
        if (current == null) cancel(c, ID_BAR) else bar(c, current)
    }

    fun bar(c: Context, e: JSONObject) {
        val data = e.optJSONObject("data") ?: JSONObject()
        if (data.optBoolean("clear")) {
            cancel(c, ID_BAR)
            return
        }
        ensureChannels(c)
        val countTo = data.optLong("countTo")
        val live = data.optBoolean("live")
        val b = builder(c, CH_BAR)
            .setColor(tone(c, data.optString("tone")))
            .setContentTitle(e.optString("title"))
            .setContentText(e.optString("text"))
            .setSubText(data.optString("chip"))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setWhen(countTo)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setContentIntent(openApp(c, "/today"))
            .setCategory(Notification.CATEGORY_STATUS)
        addActions(c, b, e, ID_BAR)
        val strip = data.optJSONObject("strip")
        if (live && Build.VERSION.SDK_INT >= 36 && strip != null) {
            liveUpdate(b, strip)
        } else {
            b.setStyle(Notification.BigTextStyle().bigText(e.optString("text")))
        }
        nm(c).notify(ID_BAR, b.build())
    }

    /** Android 16 Live Update: the phase strip as a progress bar with the jamaat as a point. */
    private fun liveUpdate(b: Notification.Builder, s: JSONObject) {
        if (Build.VERSION.SDK_INT < 36) return
        val start = s.optLong("start")
        val end = s.optLong("end")
        val pref = s.optLong("preferred").takeIf { it in (start + 1) until end }
        val ending = s.optLong("endingSoon").coerceIn(start, end)
        val jamaat = s.optLong("jamaat").takeIf { it in start..end }
        fun min(a: Long, b: Long) = ((b - a) / 60_000).toInt().coerceAtLeast(1)
        val segments = buildList {
            val okEnd = pref ?: ending
            add(Notification.ProgressStyle.Segment(min(start, okEnd)).setColor(Color.rgb(0x8F, 0xB8, 0xAA)))
            if (pref != null && ending > pref) add(Notification.ProgressStyle.Segment(min(pref, ending)).setColor(Color.rgb(0xED, 0xBB, 0x64)))
            if (end > ending) add(Notification.ProgressStyle.Segment(min(ending, end)).setColor(Color.rgb(0xEF, 0x80, 0x6F)))
        }
        val now = System.currentTimeMillis().coerceIn(start, end)
        val style = Notification.ProgressStyle()
            .setProgressSegments(segments)
            .setStyledByProgress(false)
            .setProgress(((now - start) / 60_000).toInt())
        if (jamaat != null) {
            style.setProgressPoints(listOf(Notification.ProgressStyle.Point(((jamaat - start) / 60_000).toInt()).setColor(Color.rgb(0x3E, 0x7A, 0x63))))
        }
        b.setStyle(style)
        b.extras.putBoolean("android.requestPromotedOngoing", true)
    }
}
