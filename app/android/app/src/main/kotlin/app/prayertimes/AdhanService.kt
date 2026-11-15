package app.prayertimes

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import org.json.JSONObject

/**
 * Plays the adhan (or a beep) on the stream the user picked: alarm (sounds on
 * silent), notification (follows the ringer) or music (media volume,
 * headphones, car). Shows the full-screen alert and stops when the phone is
 * turned face down.
 */
class AdhanService : Service(), SensorEventListener {
    companion object {
        private const val ACTION_STOP = "app.prayertimes.ADHAN_STOP"

        /** Without a recording the phone's alarm sound plays for at most this long. */
        private const val DEFAULT_SOUND_MAX_MS = 30_000L

        @Volatile var current: JSONObject? = null
            private set

        fun start(c: Context, e: JSONObject) {
            val i = Intent(c, AdhanService::class.java).putExtra("event", e.toString())
            c.startForegroundService(i)
        }

        fun stop(c: Context) {
            if (current == null) return
            c.startService(Intent(c, AdhanService::class.java).setAction(ACTION_STOP))
        }
    }

    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private val handler = Handler(Looper.getMainLooper())
    private var faceDownSince = 0L
    private var sensors: SensorManager? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            finishAlert()
            return START_NOT_STICKY
        }
        val e = JSONObject(intent?.getStringExtra("event") ?: run { stopSelf(); return START_NOT_STICKY })
        stopPlayback()
        current = e
        val data = e.optJSONObject("data") ?: JSONObject()
        val beep = data.optString("type") == "beep"
        startForegroundCompat(buildNotification(e, data, beep))
        play(data, beep)
        // Whatever happens, no alert keeps the service and its sensor running for more than 15 minutes.
        handler.postDelayed({ finishAlert(keepNotification = !beep) }, 15 * 60_000L)
        if (!beep && data.optBoolean("flipToStop")) listenForFlip()
        if (!beep && data.optBoolean("fullScreen")) AdhanActivity.showIfPossible(this)
        return START_NOT_STICKY
    }

    private fun startForegroundCompat(n: Notification) {
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(Notifier.ID_ADHAN, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(Notifier.ID_ADHAN, n)
        }
    }

    private fun buildNotification(e: JSONObject, data: JSONObject, beep: Boolean): Notification {
        Notifier.ensureChannels(this)
        val b = Notification.Builder(this, Notifier.CH_ADHAN)
            .setSmallIcon(R.drawable.ic_stat_prayer)
            .setContentTitle(e.optString("title"))
            .setContentText(e.optString("text"))
            .setCategory(Notification.CATEGORY_ALARM)
            .setOngoing(!beep)
            .setContentIntent(PendingIntent.getActivity(
                this, 7, Intent(this, AdhanActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            ))
        if (!beep && data.optBoolean("fullScreen") && canFullScreen()) {
            b.setFullScreenIntent(PendingIntent.getActivity(
                this, 8, Intent(this, AdhanActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            ), true)
        }
        val actions = e.optJSONArray("actions")
        if (actions != null) for (i in 0 until minOf(3, actions.length())) {
            val a = actions.getJSONObject(i)
            b.addAction(Notification.Action.Builder(null, a.optString("label"),
                Notifier.actionIntent(this, e, a.optString("action"), Notifier.ID_ADHAN)).build())
        }
        return b.build()
    }

    private fun canFullScreen(): Boolean =
        Build.VERSION.SDK_INT < 34 || getSystemService(NotificationManager::class.java).canUseFullScreenIntent()

    /** The bundled recording for [style] ("full" or "takbeer"), or null when it was not added to the app. */
    private fun bundledAdhan(style: String, prayer: String): Uri? {
        val names = if (style == "takbeer") listOf("adhan_takbeer") else if (style == "hayya") listOf("adhan_hayya") else listOfNotNull("adhan_fajr".takeIf { prayer == "fajr" }, "adhan_full")
        val id = names.map { resources.getIdentifier(it, "raw", packageName) }.firstOrNull { it != 0 } ?: 0
        return if (id != 0) Uri.parse("android.resource://$packageName/$id") else null
    }

    /** The beep for a moment (beep_start, beep_preferred, beep_end in res/raw), or null. */
    private fun bundledBeep(moment: String): Uri? {
        val name = when (moment) {
            "prefBeep" -> "beep_preferred"
            "endBeep" -> "beep_end"
            else -> "beep_start"
        }
        val id = resources.getIdentifier(name, "raw", packageName)
        return if (id != 0) Uri.parse("android.resource://$packageName/$id") else null
    }

    private fun play(data: JSONObject, beep: Boolean) {
        val stream = data.optString("stream", "alarm")
        val am = getSystemService(AudioManager::class.java)!!
        // "Notification" follows the ringer: quiet on silent or vibrate.
        if (stream == "notification" && am.ringerMode != AudioManager.RINGER_MODE_NORMAL) {
            // On vibrate the moment still vibrates; on silent it is quiet.
            if (am.ringerMode == AudioManager.RINGER_MODE_VIBRATE) Haptics.play(this, data)
            // Nothing will play, so the alert is over: left running, the service stayed in the foreground (with
            // the flip-to-stop sensor on) for hours.
            finishAlert(keepNotification = !beep)
            return
        }
        Haptics.play(this, data)
        val usage = when (stream) {
            "media" -> AudioAttributes.USAGE_MEDIA
            "notification" -> AudioAttributes.USAGE_NOTIFICATION
            else -> AudioAttributes.USAGE_ALARM
        }
        val attrs = AudioAttributes.Builder()
            .setUsage(usage)
            .setContentType(if (beep) AudioAttributes.CONTENT_TYPE_SONIFICATION else AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val picked = data.optString("sound").takeIf { it.isNotEmpty() && it != "null" && !beep }
        // With no file picked, a recording bundled in res/raw plays: adhan_full (adhan_fajr for Fajr), or adhan_takbeer for
        // "Takbeer only" (docs/build/adhan-audio.md). Without one the phone's alarm sound plays, as before.
        val bundled = if (picked == null && !beep) bundledAdhan(data.optString("style", "full"), data.optString("prayer")) else null
        val uri: Uri = picked?.let(Uri::parse)
            ?: bundled
            ?: if (beep) bundledBeep(data.optString("moment", "start")) ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            else RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
        if (stream == "media") {
            focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).setAudioAttributes(attrs).build()
            am.requestAudioFocus(focus!!)
        }
        val mp = MediaPlayer()
        try {
            mp.setAudioAttributes(attrs)
            mp.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
            mp.setDataSource(this, uri)
            // Only the phone's own alarm sound loops; a recording plays once and ends the alert.
            mp.isLooping = picked == null && bundled == null && !beep
            mp.setOnCompletionListener { finishAlert(keepNotification = !beep) }
            mp.setOnErrorListener { _, _, _ -> finishAlert(keepNotification = true); true }
            mp.prepare()
            mp.start()
            player = mp
            if (mp.isLooping) handler.postDelayed({ finishAlert(keepNotification = true) }, DEFAULT_SOUND_MAX_MS)
        } catch (t: Throwable) {
            mp.release()
            // A picked file that's gone: fall back to the phone's alarm sound once.
            if (picked != null) {
                play(JSONObject(data.toString()).put("sound", ""), beep)
            } else {
                finishAlert(keepNotification = true)
            }
        }
    }

    private fun listenForFlip() {
        val sm = getSystemService(SensorManager::class.java) ?: return
        val acc = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
        sensors = sm
        sm.registerListener(this, acc, SensorManager.SENSOR_DELAY_NORMAL)
    }

    override fun onSensorChanged(event: SensorEvent) {
        // Face down: gravity points out of the screen.
        val z = event.values[2]
        val now = System.currentTimeMillis()
        if (z < -8.5f) {
            if (faceDownSince == 0L) faceDownSince = now
            if (now - faceDownSince > 800) finishAlert(keepNotification = true)
        } else {
            faceDownSince = 0
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun stopPlayback() {
        handler.removeCallbacksAndMessages(null)
        sensors?.unregisterListener(this)
        sensors = null
        player?.runCatching { if (isPlaying) stop(); release() }
        player = null
        focus?.let { getSystemService(AudioManager::class.java)?.abandonAudioFocusRequest(it) }
        focus = null
    }

    /** Stops the sound. The notification stays (without the foreground) so Mark is still one tap away. */
    private fun finishAlert(keepNotification: Boolean = false) {
        val e = current
        stopPlayback()
        current = null
        AdhanActivity.finishAll()
        stopForeground(STOP_FOREGROUND_REMOVE)
        if (keepNotification && e != null) {
            val quiet = JSONObject(e.toString())
            val actions = quiet.optJSONArray("actions")
            if (actions != null) {
                val kept = org.json.JSONArray()
                for (i in 0 until actions.length()) {
                    val a = actions.getJSONObject(i)
                    if (a.optString("action").startsWith("mark:")) kept.put(a)
                }
                quiet.put("actions", kept)
            }
            Notifier.post(this, quiet, Notifier.CH_SILENT, Notifier.ID_ADHAN)
        }
        stopSelf()
    }

    override fun onDestroy() {
        stopPlayback()
        current = null
        super.onDestroy()
    }
}
