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

    /** The one notification that is always there, beside each prayer's own (default importance, silent). */
    const val CH_ALWAYS = "always"

    const val ID_ADHAN = 1001
    const val ID_SILENT = 1003
    const val ID_BAR = 1005
    const val ID_ALWAYS = 1006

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
        ch(CH_ALWAYS, "Always-on prayer notification", NotificationManager.IMPORTANCE_DEFAULT, silent = true)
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
    fun applyCurrentBar(c: Context, onlyShown: Boolean = false) {
        val now = System.currentTimeMillis()
        val bars = AlertStore.events(c).filter { it.optString("kind") == "bar" && it.optLong("at") <= now }
        val current = bars.associateBy { barGroup(it) }.values
        val active = nm(c).activeNotifications.filter { (it.notification.channelId == CH_BAR || it.notification.channelId == CH_LIVE) || it.id == ID_BAR || it.id in 70_000..135_535 }.map { it.id }.toSet()
        val shown = mutableSetOf<Int>()
        for (e in current) {
            val id = barId(e)
            val ended = e.optJSONObject("data")?.optString("phase") == "ended"
            // The minute refresh only redraws what is on screen, so a swiped-away one stays away.
            if ((ended || onlyShown) && id !in active) continue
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
        // The single bar (no per-prayer notifications) is the always-on notification's job now.
        if (!perPrayer(e) && WidgetFeed.load(c)?.alwaysOn == true) {
            cancel(c, id)
            return
        }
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
        val strip = data.optJSONObject("strip")
        // The moment the countdown aims at (start, jamaat, preferred end or end) decides the line under the
        // title, the block's word and its colour: one time at a time, not all of them.
        val moment = momentOf(strip, countTo)
        val prayer = feed?.all?.firstOrNull { it.key == e.optString("key") }
        // Every phase on the live channel (default importance, silent): on the low one Android files it under
        // Silent and can fold it into the icon row at the bottom, where it looks missing.
        val b = builder(c, CH_LIVE)
            // Its own group, so Android's auto-bundling never hides it (and its buttons) inside a stack.
            .setGroup("prayer/" + e.optString("key"))
            .setColor(momentColor(c, moment))
            .setContentTitle(e.optString("title"))
            .setContentText(e.optString("text"))
            // Header: the time left to the next moment in whole minutes (no ticking seconds; redrawn each
            // minute, see WidgetUpdater.schedule), then the city and the Hijri date (NotifBar board).
            .setSubText(listOfNotNull(
                feed?.takeIf { countTo > now }?.let { it.s("in").replace("{duration}", it.duration(countTo - now)) },
                feed?.place?.ifEmpty { null },
                feed?.today(now)?.hijri?.ifEmpty { null },
            ).joinToString(" · ").ifEmpty { data.optString("chip") })
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setContentIntent(openApp(c, "/today"))
            .setCategory(Notification.CATEGORY_STATUS)
        addActions(c, b, e, id)
        // While the phone is silenced for this prayer, the notification says so (no second notification).
        val silentLine = silentLineFor(c, e.optString("key"))
        val momentLine = if (feed != null && prayer != null && countTo > now) momentLine(feed, prayer, moment) else null
        val text = listOfNotNull(momentLine ?: e.optString("text").ifEmpty { null }, silentLine).joinToString("\n")
        b.setContentText(text)
        val marks = feed?.let { stripMarks(it, e.optString("key")) }
        // Android 16: the prayer's own notification is a plain card with its progress bar in every phase,
        // promoted (the status-bar chip) only in its live windows; the day overview with the table is the
        // always-on notification's, so the two don't look alike.
        if (Build.VERSION.SDK_INT >= 36 && strip != null) {
            liveUpdate(b, strip, promote = live)
            // The status-bar chip (and pill apps such as MT Capsule that show it): the moment's word and the
            // minutes left, "Jamaat 4m".
            // The chip shows about seven characters and drops the text altogether past that, so the word goes
            // whenever the line would be longer ("1h 5m" alone).
            if (live && countTo > now) {
                val left = shortLeft(countTo - now, feed)
                val withWord = listOfNotNull(feed?.let { chipWord(it, moment) }?.ifEmpty { null }, left).joinToString(" ")
                b.setShortCriticalText(if (withWord.length <= 7) withWord else left)
            }
            // The timer box, as the large icon (a promoted card can't have a layout of its own): the minutes
            // left over the moment's word, in the moment's colour; pill apps draw this icon too.
            val box = if (feed != null && countTo > now) timerBox(c, moment, shortLeft(countTo - now, feed), momentWord(feed, moment), chipWord(feed, moment)) else momentIcon(c, moment)
            b.setLargeIcon(box).setColor(momentAccent(c, moment))
        } else if (strip != null) {
            // Quiet phases: our own views. Collapsed, the main row with the countdown block; expanded, that
            // row, this prayer's strip (zoomed to the prayer, not the whole day) with where its preferred
            // time and its time end, then the rest of the day.
            val collapsedText = silentLine ?: momentLine ?: e.optString("text")
            fun head(collapsed: Boolean) = headView(c, e.optString("title"), if (collapsed) collapsedText else text, moment, feed, countTo, now, collapsed)
            val big = android.widget.RemoteViews(c.packageName, R.layout.notif_day)
            big.removeAllViews(R.id.head)
            big.addView(R.id.head, head(collapsed = false))
            val zoomed = JSONObject(strip.toString()).apply {
                remove("spanFrom")
                remove("spanTo")
            }
            big.setImageViewBitmap(R.id.strip, PhaseStripPainter.bitmap(zoomed, now, feed, 1000, 78, background = true))
            if (marks == null) {
                big.setViewVisibility(R.id.marks, android.view.View.GONE)
            } else {
                big.setTextViewText(R.id.prefMark, marks.first())
                big.setTextViewText(R.id.endMark, marks.last())
            }
            // This prayer first, highlighted, then the ones after it.
            if (feed != null) fillDay(c, big, feed, feed.dayFrom(e.optString("key")), moment) else big.setViewVisibility(R.id.day, android.view.View.GONE)
            b.setStyle(Notification.DecoratedCustomViewStyle()).setCustomContentView(head(collapsed = true)).setCustomBigContentView(big)
        } else {
            b.setStyle(Notification.BigTextStyle().bigText(e.optString("text")))
        }
        nm(c).notify(id, b.build())
        WidgetUpdater.schedule(c)
    }

    /** The expanded table: a heading row, then [rows] with the first highlighted in [moment]'s colour. */
    private fun fillDay(c: Context, big: android.widget.RemoteViews, feed: WidgetFeed, rows: List<WPrayer>, moment: String) {
        big.removeAllViews(R.id.day)
        if (rows.isEmpty()) {
            big.setViewVisibility(R.id.day, android.view.View.GONE)
            return
        }
        val ids = intArrayOf(R.id.name, R.id.start, R.id.jamaat, R.id.ends)
        fun bold(t: CharSequence) = android.text.SpannableString(t).apply {
            setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, length, 0)
        }
        fun row(name: CharSequence, start: String, jamaat: String, ends: String, heading: Boolean, current: Boolean = false) =
            android.widget.RemoteViews(c.packageName, R.layout.notif_row).apply {
                setTextViewText(R.id.name, if (current) bold(name) else name)
                setTextViewText(R.id.start, if (current) bold(start) else start)
                setTextViewText(R.id.jamaat, jamaat)
                setTextViewText(R.id.ends, if (current) bold(ends) else ends)
                if (heading) for (v in ids) setTextViewTextSize(v, android.util.TypedValue.COMPLEX_UNIT_SP, 12f)
                if (current) {
                    // Highlighted: a band in the moment's colour, as Today marks the prayer on now.
                    val band = momentColor(c, moment)
                    setInt(R.id.row, "setBackgroundColor", Color.argb(56, Color.red(band), Color.green(band), Color.blue(band)))
                }
            }
        big.addView(R.id.day, row(feed.s("colPrayer").ifEmpty { "Prayer" }, feed.s("colStart").ifEmpty { "Start" },
            feed.s("colJamaat").ifEmpty { "Jamaat" }, feed.s("colEnds").ifEmpty { "Ends" }, heading = true))
        rows.forEachIndexed { i, p ->
            big.addView(R.id.day, row(if (feed.urduNames) p.name else p.nameEn, feed.digits(p.startLabel),
                feed.digits(p.jamaatLabel.ifEmpty { "–" }), feed.digits(p.endLabel), heading = false, current = i == 0))
        }
    }

    /**
     * The always-on notification, beside each prayer's own: the prayer on now (until it is marked) or the
     * next one, the moment its countdown aims at, the block in that moment's colour, this prayer's strip
     * and the day's table. Drawn from the widget feed and redrawn each minute with the widgets, so it is
     * there whatever the plan's notifications are doing.
     */
    fun alwaysOn(c: Context, feed: WidgetFeed? = WidgetFeed.load(c), now: Long = System.currentTimeMillis()) {
        if (feed == null || !feed.alwaysOn) {
            cancel(c, ID_ALWAYS)
            return
        }
        val m = feed.smart(c, now) ?: run {
            cancel(c, ID_ALWAYS)
            return
        }
        ensureChannels(c)
        // The prayer on now has a notification of its own; this one is about what's coming and the day:
        // the next prayer's start, the count so far, and the day's table from the prayer on now.
        val p = m.prayer
        val next = feed.nextStart(now) ?: p
        val nextName = "\u2068${if (feed.urduNames) next.name else next.nameEn}\u2069"
        val title = feed.digits(feed.s("nextAt").ifEmpty { "Next: {prayer} at {time}" }.replace("{prayer}", nextName).replace("{time}", next.startAt))
        val day = feed.today(now)
        val done = day?.prayers?.count { feed.markOf(c, it) in setOf("jamaat", "ontime", "late", "madeup") } ?: 0
        val line = feed.digits(feed.s("prayedCount").ifEmpty { "{n} of 5 prayed today" }.replace("{n}", done.toString()))
        val text = line
        fun head(collapsed: Boolean) = headView(c, title, line, "start", feed, next.start, now, collapsed)
        val big = android.widget.RemoteViews(c.packageName, R.layout.notif_day)
        big.removeAllViews(R.id.head)
        big.addView(R.id.head, head(collapsed = false))
        // The strip of the prayer on now (or next), as on Today.
        val strip = p.strip
        if (strip == null) {
            big.setViewVisibility(R.id.strip, android.view.View.GONE)
            big.setViewVisibility(R.id.marks, android.view.View.GONE)
        } else {
            val zoomed = JSONObject(strip.toString()).apply {
                remove("spanFrom")
                remove("spanTo")
            }
            big.setImageViewBitmap(R.id.strip, PhaseStripPainter.bitmap(zoomed, now, feed, 1000, 78, background = true))
            val marks = stripMarks(feed, p.key)
            if (marks == null) big.setViewVisibility(R.id.marks, android.view.View.GONE) else {
                big.setTextViewText(R.id.prefMark, marks.first())
                big.setTextViewText(R.id.endMark, marks.last())
            }
        }
        fillDay(c, big, feed, feed.dayFrom(p.key), m.kind)
        val markIntent = PendingIntent.getBroadcast(
            c, 7201, Intent(c, ActionReceiver::class.java).putExtra("action", "markClock"),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val b = builder(c, CH_ALWAYS)
            .setGroup("always")
            .setColor(momentColor(c, "start"))
            .setContentTitle(title)
            .setContentText(text)
            .setSubText(listOfNotNull(
                feed.s("in").replace("{duration}", feed.duration(next.start - now)),
                feed.place.ifEmpty { null },
                feed.today(now)?.hijri?.ifEmpty { null },
            ).joinToString(" · "))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setContentIntent(openApp(c, "/today"))
            .setCategory(Notification.CATEGORY_STATUS)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(head(collapsed = true))
            .setCustomBigContentView(big)
        // Prayed while the prayer is on and not yet marked; Qibla always.
        if (now >= p.start && feed.markOf(c, p) == null) {
            b.addAction(Notification.Action.Builder(null, feed.s("prayed").ifEmpty { "Prayed" }, markIntent).build())
        }
        b.addAction(Notification.Action.Builder(null, feed.s("qibla").ifEmpty { "Qibla" }, openApp(c, "/qibla")).build())
        nm(c).notify(ID_ALWAYS, b.build())
    }

    /**
     * The main row: title and detail on the left, the countdown on the right in a block of the phase's
     * colour ("25 min" over "to jamaat").
     */
    private fun headView(c: Context, title: String, text: String, moment: String, feed: WidgetFeed?, countTo: Long, now: Long, collapsed: Boolean) =
        android.widget.RemoteViews(c.packageName, R.layout.notif_head).apply {
            setTextViewText(R.id.title, title)
            setTextViewText(R.id.text, text)
            // Collapsed has room for one line under the title.
            setInt(R.id.text, "setMaxLines", if (collapsed) 1 else 3)
            val showBlock = feed != null && countTo > now
            setViewVisibility(R.id.block, if (showBlock) android.view.View.VISIBLE else android.view.View.GONE)
            if (showBlock) {
                val tone = momentColor(c, moment)
                // Dark text on the light phases (start, preferred), white on the rest.
                val ink = if (android.graphics.Color.luminance(tone) > 0.5f) Color.rgb(0x15, 0x22, 0x1F) else Color.WHITE
                setTextViewText(R.id.left, feed!!.duration(countTo - now))
                setTextColor(R.id.left, ink)
                // The moment's word only ("Ends", "Jamaat"): the title already names the prayer, and a name this
                // small doesn't render well in Arabic script.
                setTextViewText(R.id.leftLabel, momentWord(feed, moment))
                setTextColor(R.id.leftLabel, ink)
                if (Build.VERSION.SDK_INT >= 31) {
                    setColorStateList(R.id.block, "setBackgroundTintList", android.content.res.ColorStateList.valueOf(tone))
                } else {
                    setInt(R.id.block, "setBackgroundColor", tone)
                }
            }
        }

    /** "Preferred until 03:00" and "Ends 04:32" for a prayer, as under Today's strip. */
    private fun stripMarks(feed: WidgetFeed, key: String): List<String>? {
        val p = feed.all.firstOrNull { it.key == key } ?: return null
        val first = if (p.prefAt.isNotEmpty()) "${feed.s("preferredUntil")} ${p.prefAt}" else "${feed.s("onTimeUntil")} ${p.endAt}"
        return listOf(feed.digits(first), feed.digits("${feed.s("ends")} ${p.endAt}"))
    }

    /** Which moment [countTo] is in the prayer's strip: start, jamaat, preferred or end. */
    private fun momentOf(strip: JSONObject?, countTo: Long): String = when {
        strip == null -> "end"
        countTo == strip.optLong("start") -> "start"
        !strip.isNull("jamaat") && countTo == strip.optLong("jamaat") -> "jamaat"
        !strip.isNull("preferred") && countTo == strip.optLong("preferred") -> "preferred"
        countTo <= strip.optLong("start") -> "start"
        else -> "end"
    }

    /**
     * The moment's colour, the scheme shared with the Raycast menu bar and the watch: start very light green,
     * jamaat the app's own colour, the preferred end yellow, the end red.
     */
    private fun momentColor(c: Context, moment: String): Int = when (moment) {
        "start" -> tone(c, "start")
        "jamaat" -> AlertStore.look(c).optInt("brand", Color.rgb(0x22, 0x3A, 0x34))
        "preferred" -> tone(c, "preferred")
        else -> tone(c, "ending")
    }

    /** The moment's colour on a dark pill or chip: the jamaat green brightened (the app's own is too dark there). */
    private fun momentAccent(c: Context, moment: String): Int = if (moment == "jamaat") Color.rgb(0x4E, 0x9C, 0x7E) else momentColor(c, moment)

    /** The masjid on a circle of the moment's colour, for the large icon. */
    private fun momentIcon(c: Context, moment: String): android.graphics.drawable.Icon {
        val size = 192
        val bmp = android.graphics.Bitmap.createBitmap(size, size, android.graphics.Bitmap.Config.ARGB_8888)
        val cv = android.graphics.Canvas(bmp)
        val fill = momentAccent(c, moment)
        cv.drawCircle(size / 2f, size / 2f, size / 2f, android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { color = fill })
        c.getDrawable(R.drawable.ic_stat_prayer)?.mutate()?.let { d ->
            d.setTint(if (Color.luminance(fill) > 0.5f) Color.rgb(0x15, 0x22, 0x1F) else Color.WHITE)
            val pad = size / 5
            d.setBounds(pad, pad, size - pad, size - pad)
            d.draw(cv)
        }
        return android.graphics.drawable.Icon.createWithBitmap(bmp)
    }

    /** A rounded box in the moment's colour with the time left ("56m") over the moment's word. */
    private fun timerBox(c: Context, moment: String, left: String, word: String, shortWord: String): android.graphics.drawable.Icon {
        val size = 256
        val bmp = android.graphics.Bitmap.createBitmap(size, size, android.graphics.Bitmap.Config.ARGB_8888)
        val cv = android.graphics.Canvas(bmp)
        val fill = momentAccent(c, moment)
        // Dark text on the light colours (start green, preferred yellow), white on jamaat green and red.
        val ink = if (Color.luminance(fill) > 0.35f) Color.rgb(0x15, 0x22, 0x1F) else Color.WHITE
        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { color = fill }
        cv.drawRoundRect(0f, 0f, size.toFloat(), size.toFloat(), size * 0.24f, size * 0.24f, paint)
        val text = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
            color = ink
            textAlign = android.graphics.Paint.Align.CENTER
            typeface = android.graphics.Typeface.create("sans-serif-medium", android.graphics.Typeface.NORMAL)
        }
        // The time as large as fits the box's width, the word below it smaller.
        text.textSize = size * 0.36f
        val w = text.measureText(left)
        if (w > size * 0.86f) text.textSize *= size * 0.86f / w
        cv.drawText(left, size / 2f, size * 0.52f, text)
        // The word at a readable size: the short one ("Pref") when the full one would have to shrink.
        text.typeface = android.graphics.Typeface.create("sans-serif-medium", android.graphics.Typeface.NORMAL)
        text.textSize = size * 0.17f
        val label = if (text.measureText(word) > size * 0.86f && shortWord.isNotEmpty()) shortWord else word
        val ww = text.measureText(label)
        if (ww > size * 0.86f) text.textSize *= size * 0.86f / ww
        cv.drawText(label, size / 2f, size * 0.8f, text)
        return android.graphics.drawable.Icon.createWithBitmap(bmp)
    }

    private fun chipWord(feed: WidgetFeed, moment: String): String = when (moment) {
        "start" -> feed.s("chipStart")
        "jamaat" -> feed.s("chipJamaat")
        "preferred" -> feed.s("chipPreferred")
        else -> feed.s("chipEnds")
    }

    private fun momentWord(feed: WidgetFeed, moment: String): String = when (moment) {
        "start" -> feed.s("smartStarts")
        "jamaat" -> feed.s("smartJamaat")
        "preferred" -> feed.s("smartPreferred")
        else -> feed.s("smartEnds")
    }

    /** "Starts 15:44", "Jamaat 15:55", "Preferred until 14:58" or "Ends 15:44": the one time that matters now. */
    private fun momentLine(feed: WidgetFeed, p: WPrayer, moment: String): String = feed.digits(when (moment) {
        "start" -> "${feed.s("smartStarts")} ${p.startAt}"
        "jamaat" -> "${feed.s("smartJamaat")} ${p.jamaatAt}"
        "preferred" -> "${feed.s("preferredUntil")} ${p.prefAt}"
        else -> "${feed.s("ends")} ${p.endAt}"
    })

    /** "Preferred 14:58 · Ends 15:44": the strip's times in one short line for the collapsed view. */
    private fun shortMarks(feed: WidgetFeed, key: String): String? {
        val p = feed.all.firstOrNull { it.key == key } ?: return null
        val ends = "${feed.s("ends")} ${p.endAt}"
        val first = if (p.prefAt.isNotEmpty()) "${feed.s("preferred").ifEmpty { "Preferred" }} ${p.prefAt} · " else ""
        return feed.digits(first + ends)
    }

    /** "Silent 01:28 to 01:58" while auto-silent is on for this prayer. */
    private fun silentLineFor(c: Context, key: String): String? {
        val sid = SilentController.active(c) ?: return null
        return AlertStore.events(c).firstOrNull {
            it.optString("kind") == "silentStart" && it.optString("key") == key && it.optJSONObject("data")?.optString("silentId") == sid
        }?.optString("title")?.ifEmpty { null }
    }

    private fun shortLeft(ms: Long, feed: WidgetFeed?): String {
        val m = ((ms + 59_999) / 60_000).coerceAtLeast(0)
        val text = if (m < 60) "${m}m" else "${m / 60}h ${m % 60}m"
        return feed?.digits(text) ?: text
    }

    /** Whether an always-on prayer notification is on screen (it counts down, so it is redrawn each minute). */
    fun barShowing(c: Context): Boolean =
        nm(c).activeNotifications.any { it.id == ID_BAR || it.id in 70_000..135_535 }

    /**
     * Android 16 Live Update: this prayer's strip as a progress bar, Today's segments and colours
     * (preferred, disliked, ending soon, late), filled up to now and faded after it. No points: Android
     * draws them as blocks that break the bar up and make it hard to read.
     */
    private fun liveUpdate(b: Notification.Builder, s: JSONObject, promote: Boolean = true) {
        if (Build.VERSION.SDK_INT < 36) return
        val start = s.optLong("start")
        val end = s.optLong("end").coerceAtLeast(start + 60_000)
        fun min(a: Long, b: Long) = ((b - a) / 60_000).toInt().coerceAtLeast(1)
        val pale = Color.rgb(0x8F, 0xB8, 0xAA)
        val yellow = Color.rgb(0xED, 0xBB, 0x64)
        val red = Color.rgb(0xEF, 0x80, 0x6F)
        val hasLate = s.optBoolean("late")
        val fromToday = s.optJSONArray("segments")
        val segments = if (fromToday != null && fromToday.length() > 0) {
            (0 until fromToday.length()).mapNotNull { fromToday.optJSONArray(it) }.map { g ->
                Notification.ProgressStyle.Segment(min(g.optLong(0), g.optLong(1))).setColor(when (g.optString(2)) {
                    "preferred" -> pale
                    "disliked" -> yellow
                    "endingSoon" -> if (hasLate) yellow else red
                    else -> red
                })
            }
        } else {
            val pref = s.optLong("preferred").takeIf { it in (start + 1) until end }
            val ending = s.optLong("endingSoon").coerceIn(start, end)
            buildList {
                add(Notification.ProgressStyle.Segment(min(start, pref ?: ending)).setColor(pale))
                if (pref != null && ending > pref) add(Notification.ProgressStyle.Segment(min(pref, ending)).setColor(yellow))
                if (end > ending) add(Notification.ProgressStyle.Segment(min(ending, end)).setColor(red))
            }
        }
        val now = System.currentTimeMillis().coerceIn(start, end)
        val style = Notification.ProgressStyle()
            .setProgressSegments(segments)
            .setStyledByProgress(true)
            .setProgress(((now - start) / 60_000).toInt())
        b.setStyle(style)
        if (promote) b.extras.putBoolean("android.requestPromotedOngoing", true)
    }
}
