package app.prayertimes

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log

/**
 * Keeps the app running while it downloads an update and sends it to the watch, so leaving the app mid-way
 * doesn't stall it: a background app is frozen within seconds, and the transfer (written by the app) would stop.
 * A short-lived foreground service with an "Updating" notification that shows the same progress as the update
 * line. The work itself runs on the caller's thread between [begin] and [end].
 */
class UpdateWorkService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val n = notification(this, intent?.getStringExtra("text") ?: "Updating Prayer times", -1)
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(ID, n)
        }
        return START_NOT_STICKY
    }

    companion object {
        private const val CHANNEL = "update_work"
        private const val ID = 4802

        /** Starts holding the app up (call while the app is in front, as when the user taps Update). */
        fun begin(c: Context, text: String) {
            runCatching { c.startForegroundService(Intent(c, UpdateWorkService::class.java).putExtra("text", text)) }
                .onFailure { Log.i("PrayerPhoneUpdate", "update service not started: ${it.message}") }
        }

        /** Shows [text] and, when [percent] is 0 to 100, a progress bar in the notification. */
        fun progress(c: Context, text: String, percent: Int) {
            runCatching { c.getSystemService(NotificationManager::class.java).notify(ID, notification(c, text, percent)) }
        }

        fun end(c: Context) {
            runCatching { c.stopService(Intent(c, UpdateWorkService::class.java)) }
        }

        private fun notification(c: Context, text: String, percent: Int): Notification {
            val nm = c.getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(NotificationChannel(CHANNEL, "Updating the app", NotificationManager.IMPORTANCE_LOW))
            val open = PendingIntent.getActivity(
                c, ID, c.packageManager.getLaunchIntentForPackage(c.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            return Notification.Builder(c, CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_prayer)
                .setContentTitle("Prayer times update")
                .setContentText(text)
                .setContentIntent(open)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .apply { if (percent in 0..100) setProgress(100, percent, false) else setProgress(0, 0, true) }
                .build()
        }
    }
}
