package app.prayertimes

import android.app.NotificationManager
import android.content.Context
import android.media.AudioManager

/**
 * Auto-silent for jamaat. Remembers what the phone was set to and puts it
 * back at the end, but only if the user hasn't changed it in between.
 * Do Not Disturb uses the user's own priority settings, so starred contacts
 * and alarms still ring.
 */
object SilentController {
    fun hasAccess(c: Context): Boolean = Notifier.nm(c).isNotificationPolicyAccessGranted

    fun start(c: Context, mode: String, silentId: String): Boolean {
        if (!hasAccess(c)) return false
        val nm = Notifier.nm(c)
        val am = c.getSystemService(AudioManager::class.java)!!
        val p = AlertStore.prefs(c)
        if (p.getString("silentId", null) != null) return true // already silent (overlapping windows)
        val e = p.edit()
            .putString("silentId", silentId)
            .putString("silentMode", mode)
            .putInt("prevFilter", nm.currentInterruptionFilter)
            .putInt("prevRinger", am.ringerMode)
        when (mode) {
            "vibrate" -> {
                am.ringerMode = AudioManager.RINGER_MODE_VIBRATE
                e.putInt("ourRinger", AudioManager.RINGER_MODE_VIBRATE)
            }
            "silent" -> {
                am.ringerMode = AudioManager.RINGER_MODE_SILENT
                e.putInt("ourRinger", am.ringerMode)
            }
            else -> {
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                e.putInt("ourFilter", NotificationManager.INTERRUPTION_FILTER_PRIORITY)
            }
        }
        e.apply()
        return true
    }

    fun active(c: Context): String? = AlertStore.prefs(c).getString("silentId", null)

    /** Ends the window [silentId] (or whatever is active when null). */
    fun end(c: Context, silentId: String?) {
        val p = AlertStore.prefs(c)
        val active = p.getString("silentId", null) ?: return
        if (silentId != null && silentId != active) return
        if (hasAccess(c)) {
            val nm = Notifier.nm(c)
            val am = c.getSystemService(AudioManager::class.java)!!
            when (p.getString("silentMode", "dnd")) {
                "vibrate", "silent" -> if (am.ringerMode == p.getInt("ourRinger", -1)) {
                    am.ringerMode = p.getInt("prevRinger", AudioManager.RINGER_MODE_NORMAL)
                }
                else -> if (nm.currentInterruptionFilter == p.getInt("ourFilter", -1)) {
                    nm.setInterruptionFilter(p.getInt("prevFilter", NotificationManager.INTERRUPTION_FILTER_ALL))
                }
            }
        }
        p.edit().remove("silentId").remove("silentMode").remove("ourRinger").remove("ourFilter").apply()
        Notifier.cancel(c, Notifier.ID_SILENT)
    }
}
