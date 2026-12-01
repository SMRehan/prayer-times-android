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
        cancelIds(c, idsForKey(c, key))
        cancelAdhanForKey(c, key)
    }

    /** The notifications a prayer can have up (heads-up, "Did you pray?", Ending soon, its bar). */
    private fun idsForKey(c: Context, key: String): Set<Int> {
        val ids = mutableSetOf<Int>()
        for (e in AlertStore.events(c)) {
            if (e.optString("key") != key) continue
            when (e.optString("kind")) {
                "headsUp", "didYouPray", "endingSoon" -> ids += idFor(e)
            }
        }
        ids += barIdForKey(key)
        return ids
    }

    /**
     * Each id once, the ones on screen first: Android sheds repeated cancels past five a second, so a burst
     * must not repeat ids or let ones long gone push out those that matter. Ones not on screen are still
     * cancelled (a snoozed notification isn't listed as active, and would come back).
     */
    private fun cancelIds(c: Context, ids: Set<Int>) {
        val shown = activeIds(c)
        for (id in ids.sortedBy { if (it in shown) 0 else 1 }) cancel(c, id)
    }

    private fun cancelAdhanForKey(c: Context, key: String) {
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
        val keys = (0 until marked.length()).map { marked.optString(it) }
        cancelIds(c, keys.flatMap { idsForKey(c, it) }.toSet())
        keys.forEach { cancelAdhanForKey(c, it) }
    }

    /** The ids of this app's notifications on screen now. */
    fun activeIds(c: Context): Set<Int> = runCatching { nm(c).activeNotifications.map { it.id }.toSet() }.getOrDefault(emptySet())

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
            // The app's own icons (Android draws the label on a phone; a watch or car draws the icon).
            val icon = when (a.optString("action")) {
                "mark:clock" -> R.drawable.ic_act_prayed
                "mark:jamaat" -> R.drawable.ic_act_jamaat
                "mark:late", "mark:madeup", "mark:missed" -> R.drawable.ic_act_late
                "qibla" -> R.drawable.ic_act_qibla
                else -> null
            }?.let { android.graphics.drawable.Icon.createWithResource(c, it) }
            b.addAction(Notification.Action.Builder(icon, a.optString("label"), actionIntent(c, e, a.optString("action"), id)).build())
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

    /** Auto-silent couldn't silence the phone: no Do Not Disturb access. A tap opens that setting. */
    fun postSilentNoAccess(c: Context, e: JSONObject) {
        ensureChannels(c)
        val data = e.optJSONObject("data") ?: JSONObject()
        val settings = PendingIntent.getActivity(
            c, 7301, Intent(android.provider.Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val until = data.optLong("until")
        val b = builder(c, CH_SILENT)
            .setContentTitle(data.optString("noAccessTitle").ifEmpty { e.optString("title") })
            .setContentText(data.optString("noAccessText"))
            .setStyle(Notification.BigTextStyle().bigText(data.optString("noAccessText")))
            .setContentIntent(settings)
            .setAutoCancel(true)
            .setCategory(Notification.CATEGORY_STATUS)
        if (until > 0) b.setTimeoutAfter(until - System.currentTimeMillis() + 60_000)
        nm(c).notify(ID_SILENT, b.build())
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
            // The "time has ended" notice never changes after it is posted, so it is left as it is: posting it
            // again each minute made its time read "now" for as long as it stayed on screen.
            if (ended && id in active) {
                shown += id
                continue
            }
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
                // Its time is when the prayer's time ended, so it reads "9m" and not "now".
                .setWhen(e.optLong("at").takeIf { it > 0 } ?: System.currentTimeMillis())
                .setShowWhen(true)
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
        // The colour is the period's (dark green, light green, yellow, red), whatever the countdown aims at.
        val period = if (feed != null && prayer != null) feed.period(prayer, now) else periodOf(strip, now)
        val fill = feed?.periodColor(period) ?: fallbackPeriod(period)
        val onFill = feed?.onPeriod() ?: Color.BLACK
        // Every phase on the live channel (default importance, silent): on the low one Android files it under
        // Silent and can fold it into the icon row at the bottom, where it looks missing.
        val b = builder(c, CH_LIVE)
            // Its own group, so Android's auto-bundling never hides it (and its buttons) inside a stack.
            .setGroup("prayer/" + e.optString("key"))
            .setColor(fill)
            .setContentTitle(e.optString("title"))
            .setContentText(e.optString("text"))
            // Header: the city and the Hijri date; the countdown is in the line below the title.
            .setSubText(listOfNotNull(
                feed?.place?.ifEmpty { null },
                feed?.today(now)?.hijriAt(now)?.ifEmpty { null },
            ).joinToString(" · ").ifEmpty { data.optString("chip") })
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setContentIntent(openApp(c, "/today"))
            .setCategory(Notification.CATEGORY_STATUS)
            // Prayer times are not sensitive: public, so the lock screen and the always-on display show the
            // Live Update's text, progress and chip even when "hide sensitive content" is on (private shows
            // only the app name there).
            .setVisibility(Notification.VISIBILITY_PUBLIC)
        addActions(c, b, e, id)
        // While the phone is silenced for this prayer, the notification says so (no second notification).
        val silentLine = silentLineFor(c, e.optString("key"))
        val momentLine = if (feed != null && prayer != null && countTo > now) momentLine(feed, prayer, moment) else null
        val text = listOfNotNull(momentLine ?: e.optString("text").ifEmpty { null }, silentLine).joinToString("\n")
        b.setContentText(text)
        val marks = feed?.let { stripMarks(it, e.optString("key")) }
        // In its live windows (Android 16): the promoted progress card with the status-bar chip. Outside them:
        // a normal notification ("عصر started"), its times when expanded, and the same buttons; it turns
        // back into the live card when the next live window begins.
        if (live && Build.VERSION.SDK_INT >= 36 && strip != null) {
            liveUpdate(c, b, strip, feed)
            // The status-bar chip (and pill apps such as MT Capsule that show it): the moment's word and the
            // minutes left, "Pref 13m"; the chip fits eight characters and drops the text past that,
            // so the word goes whenever the line would be longer.
            if (countTo > now) {
                val left = shortLeft(countTo - now, feed)
                val withWord = listOfNotNull(feed?.let { chipWord(it, moment) }?.ifEmpty { null }, left).joinToString(" ")
                b.setShortCriticalText(if (withWord.length <= 8) withWord else left)
            }
        } else {
            val started = strip != null && now >= strip.optLong("start")
            if (started && feed != null && prayer != null) {
                val name = "\u2068${if (feed.urduNames) prayer.name else prayer.nameEn}\u2069"
                b.setContentTitle(feed.s("prayerStarted").ifEmpty { "{prayer} started" }.replace("{prayer}", name))
            }
            // Expanded: jamaat, preferred until, ends (and the silent window while it is on).
            val details = if (feed != null && prayer != null) listOfNotNull(
                momentLine,
                timesLine(feed, prayer),
                silentLine,
            ).joinToString("\n").let { feed.digits(it) } else text
            b.setStyle(Notification.BigTextStyle().bigText(details))
        }
        // The timer box as the large icon: the minutes left over the moment's word, in the moment's colour.
        if (feed != null && countTo > now) {
            b.setLargeIcon(timerBox(fill, onFill, shortLeft(countTo - now, feed), momentWord(feed, moment), chipWord(feed, moment)))
        }
        b.setColor(fill)
        nm(c).notify(id, b.build())
        WidgetUpdater.schedule(c)
    }

    /** The expanded table: a heading row, then [rows] with the first highlighted in [moment]'s colour. */
    private fun fillDay(c: Context, big: android.widget.RemoteViews, feed: WidgetFeed, rows: List<WPrayer>, band: Int) {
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
        val p = m.prayer
        val name = "\u2068${if (feed.urduNames) p.name else p.nameEn}\u2069"
        val line = momentLine(feed, p, m.kind)
        val fill = feed.periodColor(feed.period(p, now))
        val silentLine = silentLineFor(c, p.key)
        val text = listOfNotNull(line, silentLine).joinToString("\n")
        fun head(collapsed: Boolean) = headView(c, name, if (collapsed) (silentLine ?: line) else text, m.kind, fill, feed, m.at, now, collapsed)
        val big = android.widget.RemoteViews(c.packageName, R.layout.notif_day)
        big.removeAllViews(R.id.head)
        big.addView(R.id.head, head(collapsed = false))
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
        fillDay(c, big, feed, feed.dayFrom(p.key), fill)
        val markIntent = PendingIntent.getBroadcast(
            c, 7201, Intent(c, ActionReceiver::class.java).putExtra("action", "markClock"),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val b = builder(c, CH_ALWAYS)
            .setGroup("always")
            .setColor(fill)
            .setContentTitle(name)
            .setContentText(text)
            .setSubText(listOfNotNull(
                feed.place.ifEmpty { null },
                feed.today(now)?.hijriAt(now)?.ifEmpty { null },
            ).joinToString(" · "))
            .setOngoing(true)
            // Android lets a swipe dismiss an ongoing notification: when it does, it comes straight back.
            .setDeleteIntent(PendingIntent.getBroadcast(c, 7202, Intent(c, WidgetTickReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setContentIntent(openApp(c, "/today"))
            .setCategory(Notification.CATEGORY_STATUS)
            // Public like the live notification, so the lock screen shows the bar instead of just the app name.
            .setVisibility(Notification.VISIBILITY_PUBLIC)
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
    private fun headView(c: Context, title: String, text: String, moment: String, fill: Int, feed: WidgetFeed?, countTo: Long, now: Long, collapsed: Boolean) =
        android.widget.RemoteViews(c.packageName, R.layout.notif_head).apply {
            setTextViewText(R.id.title, title)
            setTextViewText(R.id.text, text)
            // Collapsed has room for one line under the title.
            setInt(R.id.text, "setMaxLines", if (collapsed) 1 else 3)
            val showBlock = feed != null && countTo > now
            setViewVisibility(R.id.block, if (showBlock) android.view.View.VISIBLE else android.view.View.GONE)
            if (showBlock) {
                val tone = fill
                // The text colour made for the period colours (dark on the dark theme's, white on the light's).
                val ink = feed!!.onPeriod()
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

    /** Which moment [countTo] is in the prayer's strip: start, jamaat, pref, soon or end. */
    private fun momentOf(strip: JSONObject?, countTo: Long): String {
        if (strip == null) return "end"
        val start = strip.optLong("start")
        val soon = strip.optLong("soon")
        val prefEnd = strip.optLong("prefEnd")
        return when {
            countTo <= start -> "start"
            !strip.isNull("jamaat") && countTo == strip.optLong("jamaat") -> "jamaat"
            !strip.isNull("preferred") && prefEnd > start && prefEnd < strip.optLong("end") && countTo == prefEnd -> "pref"
            soon > start && soon < strip.optLong("end") && countTo == soon -> "soon"
            else -> "end"
        }
    }

    /** The period [now] is in, from a strip's boundaries: dark, light, yellow or red. */
    private fun periodOf(strip: JSONObject?, now: Long): String = when {
        strip == null || strip.optLong("soon") == 0L -> "dark"
        strip.optLong("soon") < strip.optLong("end") && now >= strip.optLong("soon") -> "red"
        now >= strip.optLong("prefEnd") && strip.optLong("prefEnd") > strip.optLong("start") -> "yellow"
        now >= strip.optLong("warn") -> "light"
        else -> "dark"
    }

    /** The period colours when the feed is missing (dark theme values, DESIGN.md §3.2). */
    private fun fallbackPeriod(period: String): Int = when (period) {
        "light" -> Color.rgb(0xC6, 0xEF, 0xD6)
        "yellow" -> Color.rgb(0xF2, 0xD1, 0x3B)
        "red" -> Color.rgb(0xE5, 0x48, 0x4D)
        else -> Color.rgb(0x4E, 0x9C, 0x7E)
    }

    /** A rounded box in the period's colour with the time left ("56m") over the moment's word. */
    private fun timerBox(fill: Int, ink: Int, left: String, word: String, shortWord: String): android.graphics.drawable.Icon {
        val size = 256
        val bmp = android.graphics.Bitmap.createBitmap(size, size, android.graphics.Bitmap.Config.ARGB_8888)
        val cv = android.graphics.Canvas(bmp)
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
        "pref" -> feed.s("chipPreferred")
        "soon" -> feed.s("chipSoon")
        else -> feed.s("chipEnds")
    }

    private fun momentWord(feed: WidgetFeed, moment: String): String = when (moment) {
        "start" -> feed.s("smartStarts")
        "jamaat" -> feed.s("smartJamaat")
        "pref" -> feed.s("tgtPref")
        "soon" -> feed.s("tgtSoon")
        else -> feed.s("smartEnds")
    }

    /**
     * "Jamaat 13:30", "Ends 15:56" or "Ending soon": what the countdown aims at and when. The time left is in
     * the block and the chip, so it is not repeated here.
     */
    private fun momentLine(feed: WidgetFeed, p: WPrayer, moment: String): String {
        val at = when (moment) {
            "start" -> p.startAt
            "jamaat" -> p.jamaatAt
            "pref" -> p.prefAt
            // Ending soon is a setting, not a time: no clock time is printed for it.
            "soon" -> ""
            else -> p.endAt
        }
        return feed.digits("${momentWord(feed, moment)} $at".trim())
    }

    /** "Start 12:05 · Jamaat 13:30 · Pref. 14:58 · End 15:56": the prayer's times in one line (never Ending soon's). */
    private fun timesLine(feed: WidgetFeed, p: WPrayer): String = feed.digits(listOfNotNull(
        p.startAt.takeIf { it.isNotEmpty() }?.let { "${feed.s("timeStart")} $it" },
        p.jamaatAt.takeIf { it.isNotEmpty() }?.let { "${feed.s("timeJamaat")} $it" },
        p.prefAt.takeIf { it.isNotEmpty() }?.let { "${feed.s("timePref")} $it" },
        p.endAt.takeIf { it.isNotEmpty() }?.let { "${feed.s("timeEnd")} $it" },
    ).joinToString(" · "))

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
     * Android 16 Live Update: this prayer's strip as a progress bar in the period colours (dark green, light
     * green, yellow, red), bright up to now and faded after it. Before the prayer starts the bar runs from
     * now, with a grey stretch up to the start that shrinks each minute, as on Today.
     *
     * Android draws an icon only at the progress position (and the bar's ends); other markers can only be
     * its points (small squares). So now is the progress, its icon a tall white tick, and jamaat is a green
     * point. The fade after now is mixed here (Android drops segment alpha).
     */
    private fun liveUpdate(c: Context, b: Notification.Builder, s: JSONObject, feed: WidgetFeed?) {
        if (Build.VERSION.SDK_INT < 36) return
        val start = s.optLong("start")
        val end = s.optLong("end").coerceAtLeast(start + 60_000)
        val clock = System.currentTimeMillis()
        // Within a minute of the start the grey would be a sliver: start the bar at the prayer then.
        val from = if (clock < start - 60_000) clock else start
        val now = clock.coerceIn(from, end)
        fun colour(period: String) = feed?.periodColor(period) ?: fallbackPeriod(period)
        // The bar as time ranges first, so the now dash can be cut into whichever stretch it falls in.
        var ranges = mutableListOf<Triple<Long, Long, Int>>()
        if (from < start) {
            val grey = feed?.color("onBrand2", Color.GRAY) ?: Color.GRAY
            ranges += Triple(from, start, Color.argb(110, Color.red(grey), Color.green(grey), Color.blue(grey)))
        }
        val periods = s.optJSONArray("periods")
        if (periods != null && periods.length() > 0) {
            for (g in (0 until periods.length()).mapNotNull { periods.optJSONArray(it) }) ranges += Triple(g.optLong(0), g.optLong(1), colour(g.optString(2)))
        } else {
            ranges += Triple(start, end, colour("dark"))
        }
        val jamaat = if (s.isNull("jamaat")) null else s.optLong("jamaat").takeIf { it > start && it < end }
        // Lengths from whole minutes since the bar's start, so the cuts never add up to more than the bar.
        fun at(t: Long) = ((t - from) / 60_000).toInt()
        val style = Notification.ProgressStyle()
        // After now: faded, as Android would fade past the progress. Android draws segment colours opaque (it
        // drops alpha), so the fade is mixed with the notification's own surface here: the system's dynamic
        // neutral (dark or light, after the wallpaper), 35% of the colour over it. Mixed here rather than left
        // to Android so it matches the widget and the always-on strip.
        val night = (c.resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK) ==
            android.content.res.Configuration.UI_MODE_NIGHT_YES
        val card = runCatching {
            c.getColor(if (night) android.R.color.system_neutral1_900 else android.R.color.system_neutral1_50)
        }.getOrDefault(if (night) Color.rgb(0x16, 0x1C, 0x28) else Color.rgb(0xF4, 0xF6, 0xFA))
        fun faded(col: Int) = androidx.core.graphics.ColorUtils.blendARGB(card, col, 0.35f)
        val cut = mutableListOf<Triple<Long, Long, Int>>()
        for ((r0, r1, col) in ranges) {
            // The grey before the start is already muted.
            if (r1 <= now || r0 < start) { cut += Triple(r0, r1, col); continue }
            if (r0 >= now) { cut += Triple(r0, r1, faded(col)); continue }
            cut += Triple(r0, now, col)
            cut += Triple(now, r1, faded(col))
        }
        ranges = cut
        // Now: the tracker, a tall white tick (Android draws an icon only at the progress). Jamaat: Android's
        // point, in the jamaat green.
        style.setStyledByProgress(false)
            .setProgressTrackerIcon(android.graphics.drawable.Icon.createWithResource(c, R.drawable.notif_progress_now))
            .setProgress(at(now))
        if (jamaat != null) style.setProgressPoints(listOf(Notification.ProgressStyle.Point(at(jamaat)).setColor(Color.rgb(0x71, 0xBD, 0x9D))))
        style.setProgressSegments(ranges.filter { it.second > it.first }.map { (r0, r1, col) ->
            Notification.ProgressStyle.Segment((at(r1) - at(r0)).coerceAtLeast(1)).setColor(col)
        })
        b.setStyle(style)
        b.extras.putBoolean("android.requestPromotedOngoing", true)
    }
}
