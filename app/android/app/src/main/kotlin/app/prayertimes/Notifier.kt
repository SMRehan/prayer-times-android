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

    /** Live Update phases: default importance (Android 16 promotes only from such a channel), still silent. */
    const val CH_LIVE = "live"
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
            if (silent) {
                channel.setSound(null, null)
                channel.enableVibration(false)
            }
            channel.setShowBadge(false)
            m.createNotificationChannel(channel)
        }
        // The adhan channel is silent: AdhanService plays the sound on the stream the user picked.
        ch(CH_ADHAN, "Adhan", NotificationManager.IMPORTANCE_HIGH, silent = true)
        ch(CH_HEADS_UP, "Jamaat heads-up", NotificationManager.IMPORTANCE_HIGH, silent = false)
        ch(CH_PROMPTS, "Did you pray and ending soon", NotificationManager.IMPORTANCE_DEFAULT, silent = false)
        ch(CH_BAR, "Prayer notification", NotificationManager.IMPORTANCE_LOW, silent = true)
        ch(CH_LIVE, "Live prayer notification", NotificationManager.IMPORTANCE_DEFAULT, silent = true)
        ch(CH_SILENT, "Auto-silent", NotificationManager.IMPORTANCE_LOW, silent = true)
        ch(CH_REMINDERS, "Reminders", NotificationManager.IMPORTANCE_HIGH, silent = false)
    }

    fun idFor(e: JSONObject): Int = 2000 + (e.optString("id").hashCode() and 0xFFFF)

    private fun perPrayer(e: JSONObject) = e.optJSONObject("data")?.optBoolean("perPrayer") == true

    /** The one notification a prayer keeps through its phases (live notification on); the single bar otherwise. */
    fun barIdForKey(key: String): Int = 70_000 + (key.hashCode() and 0xFFFF)
    fun barId(e: JSONObject): Int = if (perPrayer(e)) barIdForKey(e.optString("key")) else ID_BAR

    /** Bar states that replace one another: a prayer's own phases, or every state of the single bar. */
    fun barGroup(e: JSONObject): String = if (perPrayer(e)) "bar/" + e.optString("key") else "bar"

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
        cancel(c, barIdForKey(key))
        // The adhan for this prayer, if it is still showing or playing.
        val now = System.currentTimeMillis()
        val adhanShowing = AlertStore.events(c).any {
            it.optString("kind") == "adhan" && it.optString("key") == key && it.optLong("at") in (now - 3_600_000)..now
        }
        if (adhanShowing) {
            cancel(c, ID_ADHAN)
            AdhanService.stop(c)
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

    /**
     * The icon and accent colour for a phase. The live notification's phases, shared with the Raycast menu bar:
     * start = very light green, jamaat = the app's own colour, preferred = yellow, ending = red.
     */
    private fun tone(c: Context, name: String): Int = when (name) {
        "start" -> Color.rgb(0xB4, 0xE0, 0xC6)
        "preferred" -> Color.rgb(0xE8, 0xB4, 0x20)
        "ending" -> Color.rgb(0xC6, 0x3B, 0x2B)
        "green" -> Color.rgb(0x2F, 0x6F, 0x58)
        "blue" -> Color.rgb(0x2F, 0x5F, 0x8F)
        "orange" -> Color.rgb(0xB0, 0x62, 0x10)
        "red" -> Color.rgb(0xB3, 0x40, 0x2F)
        else -> AlertStore.look(c).optInt("brand", Color.rgb(0x22, 0x3A, 0x34))
    }

    /**
     * Re-shows the latest bar state that has begun (after a new plan or a reboot): one per prayer with the
     * live notification on. Bar notifications the plan no longer has a state for (a prayer marked on
     * another device, the setting turned off) are taken down. A prayer's "time has ended" notice is only
     * refreshed while it is still on screen, so a rebuild never brings back one the user swiped away.
     */
    fun applyCurrentBar(c: Context) {
        val now = System.currentTimeMillis()
        val bars = AlertStore.events(c).filter { it.optString("kind") == "bar" && it.optLong("at") <= now }
        val current = bars.associateBy { barGroup(it) }.values
        val active = nm(c).activeNotifications.filter { (it.notification.channelId == CH_BAR || it.notification.channelId == CH_LIVE) || it.id == ID_BAR || it.id in 70_000..135_535 }.map { it.id }.toSet()
        val shown = mutableSetOf<Int>()
        for (e in current) {
            val id = barId(e)
            val ended = e.optJSONObject("data")?.optString("phase") == "ended"
            if (ended && id !in active) continue
            bar(c, e)
            shown += id
        }
        for (id in active - shown) cancel(c, id)
    }

    fun bar(c: Context, e: JSONObject) {
        val data = e.optJSONObject("data") ?: JSONObject()
        val id = barId(e)
        if (data.optBoolean("clear")) {
            cancel(c, id)
            return
        }
        ensureChannels(c)
        if (!data.optBoolean("ongoing", true)) {
            // After the time ends: an ordinary notification the user can swipe away.
            val b = builder(c, CH_PROMPTS)
                .setContentTitle(e.optString("title"))
                .setContentText(e.optString("text"))
                .setStyle(Notification.BigTextStyle().bigText(e.optString("text")))
                .setContentIntent(openApp(c, "/today"))
                .setAutoCancel(true)
                .setOnlyAlertOnce(true)
                .setCategory(Notification.CATEGORY_REMINDER)
            addActions(c, b, e, id)
            nm(c).notify(id, b.build())
            return
        }
        val countTo = data.optLong("countTo")
        val live = data.optBoolean("live")
        val feed = WidgetFeed.load(c)
        val now = System.currentTimeMillis()
        val b = builder(c, if (live && Build.VERSION.SDK_INT >= 36) CH_LIVE else CH_BAR)
            // Its own group, so Android's auto-bundling never hides it (and its buttons) inside a stack.
            .setGroup("prayer/" + e.optString("key"))
            .setColor(tone(c, data.optString("tone")))
            .setContentTitle(e.optString("title"))
            .setContentText(e.optString("text"))
            // Header: the city and the Hijri date (NotifBar board).
            .setSubText(listOfNotNull(feed?.place?.ifEmpty { null }, feed?.today(now)?.hijri?.ifEmpty { null }).joinToString(" · ").ifEmpty { data.optString("chip") })
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setWhen(countTo)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setContentIntent(openApp(c, "/today"))
            .setCategory(Notification.CATEGORY_STATUS)
        addActions(c, b, e, id)
        val strip = data.optJSONObject("strip")
        if (live && Build.VERSION.SDK_INT >= 36 && strip != null) {
            liveUpdate(b, strip)
        } else if (strip != null) {
            // Quiet phases, expanded: the strip and the rest of the day, in a view of our own.
            val big = android.widget.RemoteViews(c.packageName, R.layout.notif_day)
            big.setTextViewText(R.id.title, e.optString("title"))
            big.setTextViewText(R.id.text, e.optString("text"))
            big.setImageViewBitmap(R.id.strip, stripBitmap(strip, now, feed))
            val rest = feed?.restOfDay(e.optString("key"), now).orEmpty()
            big.removeAllViews(R.id.day)
            if (rest.isEmpty()) {
                big.setViewVisibility(R.id.day, android.view.View.GONE)
            } else {
                // A heading row, then one row per prayer: aligned columns, as on Today.
                fun row(name: String, start: String, jamaat: String, ends: String, heading: Boolean) =
                    android.widget.RemoteViews(c.packageName, R.layout.notif_row).apply {
                        setTextViewText(R.id.name, name)
                        setTextViewText(R.id.start, start)
                        setTextViewText(R.id.jamaat, jamaat)
                        setTextViewText(R.id.ends, ends)
                        if (heading) for (id in intArrayOf(R.id.name, R.id.start, R.id.jamaat, R.id.ends)) {
                            setTextViewTextSize(id, android.util.TypedValue.COMPLEX_UNIT_SP, 12f)
                        }
                    }
                big.addView(R.id.day, row(feed!!.s("colPrayer").ifEmpty { "Prayer" }, feed.s("colStart").ifEmpty { "Start" },
                    feed.s("colJamaat").ifEmpty { "Jamaat" }, feed.s("colEnds").ifEmpty { "Ends" }, heading = true))
                for (p in rest) {
                    big.addView(R.id.day, row(if (feed.urduNames) p.name else p.nameEn, feed.digits(p.startLabel),
                        feed.digits(p.jamaatLabel.ifEmpty { "–" }), feed.digits(p.endLabel), heading = false))
                }
            }
            b.setStyle(Notification.DecoratedCustomViewStyle()).setCustomBigContentView(big)
        } else {
            b.setStyle(Notification.BigTextStyle().bigText(e.optString("text")))
        }
        nm(c).notify(id, b.build())
    }

    /**
     * The phase strip as a picture, drawn as Today's header draws it: on the header's colour, the span
     * (a full day, a full night or half and half) with muted "not yet" and "over" stretches around the
     * prayer's own segments (preferred, disliked, ending soon, late), and the marker at now.
     */
    private fun stripBitmap(s: JSONObject, now: Long, feed: WidgetFeed?): android.graphics.Bitmap {
        val w = 1000
        val h = 78
        val pad = 24f
        val bmp = android.graphics.Bitmap.createBitmap(w, h, android.graphics.Bitmap.Config.ARGB_8888)
        val cv = android.graphics.Canvas(bmp)
        val brand = feed?.color("brand", Color.rgb(0x21, 0x3B, 0x34)) ?: Color.rgb(0x21, 0x3B, 0x34)
        val onBrand = feed?.color("onBrand", Color.rgb(0xF0, 0xF7, 0xF4)) ?: Color.rgb(0xF0, 0xF7, 0xF4)
        val onBrand2 = feed?.color("onBrand2", Color.rgb(0xC5, 0xD5, 0xCF)) ?: Color.rgb(0xC5, 0xD5, 0xCF)
        val signal = feed?.color("signal", Color.rgb(0xED, 0xBB, 0x64)) ?: Color.rgb(0xED, 0xBB, 0x64)
        val phaseEnd = feed?.color("phaseEnd", Color.rgb(0xEF, 0x80, 0x6F)) ?: Color.rgb(0xEF, 0x80, 0x6F)
        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
        paint.color = brand
        cv.drawRoundRect(0f, 0f, w.toFloat(), h.toFloat(), 18f, 18f, paint)

        val start = s.optLong("start")
        val end = s.optLong("end").coerceAtLeast(start + 1)
        val from = s.optLong("spanFrom", start).coerceAtMost(start)
        val to = s.optLong("spanTo", end).coerceAtLeast(end)
        val left = pad
        val right = w - pad
        fun x(t: Long) = left + ((t - from).toFloat() / (to - from) * (right - left)).coerceIn(0f, right - left)
        val top = h / 2f - 9f
        val bottom = h / 2f + 9f
        fun seg(a: Long, b: Long, color: Int) {
            if (b <= a) return
            paint.color = color
            cv.drawRoundRect(x(a) + 3, top, x(b) - 3, bottom, 9f, 9f, paint)
        }
        // Not yet and over: the header's text colour at 22%, as on Today.
        val outside = Color.argb(56, Color.red(onBrand2), Color.green(onBrand2), Color.blue(onBrand2))
        seg(from, start, outside)
        val hasLate = s.optBoolean("late")
        val segments = s.optJSONArray("segments")
        if (segments != null && segments.length() > 0) {
            for (i in 0 until segments.length()) {
                val g = segments.optJSONArray(i) ?: continue
                seg(g.optLong(0), g.optLong(1), when (g.optString(2)) {
                    "preferred" -> onBrand2
                    "disliked" -> signal
                    "endingSoon" -> if (hasLate) signal else phaseEnd
                    else -> phaseEnd
                })
            }
        } else {
            val pref = s.optLong("preferred").takeIf { it in (start + 1) until end }
            val ending = s.optLong("endingSoon").coerceIn(start, end)
            seg(start, pref ?: ending, onBrand2)
            if (pref != null) seg(pref, ending, signal)
            seg(ending, end, phaseEnd)
        }
        seg(end, to, outside)
        // The marker: a bar in the header's colour with a lighter core.
        val nx = x(now.coerceIn(from, to))
        paint.color = brand
        cv.drawRoundRect(nx - 12, h / 2f - 27, nx + 12, h / 2f + 27, 12f, 12f, paint)
        paint.color = onBrand
        cv.drawRoundRect(nx - 6, h / 2f - 21, nx + 6, h / 2f + 21, 6f, 6f, paint)
        return bmp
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
