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
    enum class Start { SILENCED, ALREADY, NO_ACCESS }

    fun hasAccess(c: Context): Boolean = Notifier.nm(c).isNotificationPolicyAccessGranted

    /**
     * Do Not Disturb and Silent need Do Not Disturb access; Vibrate doesn't, unless the phone is on Silent
     * already (leaving Silent needs it too).
     */
    fun canSilence(c: Context, mode: String): Boolean = hasAccess(c) ||
        mode == "vibrate" && c.getSystemService(AudioManager::class.java)?.ringerMode != AudioManager.RINGER_MODE_SILENT

    fun start(c: Context, mode: String, silentId: String, until: Long = 0L): Start {
        if (!canSilence(c, mode)) return Start.NO_ACCESS
        val nm = Notifier.nm(c)
        val am = c.getSystemService(AudioManager::class.java)!!
        val p = AlertStore.prefs(c)
        // Already silent for an overlapping window. A window whose end has passed was left behind (its end
        // alarm was lost): forget it, or it would block every window after it.
        if (p.getString("silentId", null) != null) {
            val left = p.getLong("silentUntil", 0L)
            if (left == 0L || left > System.currentTimeMillis()) return Start.ALREADY
            p.edit().remove("silentId").remove("silentMode").remove("ourRinger").remove("ourFilter").remove("silentUntil").apply()
        }
        val e = p.edit()
            .putString("silentId", silentId)
            .putLong("silentUntil", until)
            .putString("silentMode", mode)
            .putInt("prevFilter", nm.currentInterruptionFilter)
            .putInt("prevRinger", am.ringerMode)
        val ok = runCatching {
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
        }.isSuccess
        if (!ok) return Start.NO_ACCESS
        e.apply()
        return Start.SILENCED
    }

    fun active(c: Context): String? = AlertStore.prefs(c).getString("silentId", null)

    /** Ends the window [silentId] (or whatever is active when null). */
    fun end(c: Context, silentId: String?) {
        val p = AlertStore.prefs(c)
        val active = p.getString("silentId", null) ?: return
        if (silentId != null && silentId != active) return
        runCatching {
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
        p.edit().remove("silentId").remove("silentMode").remove("ourRinger").remove("ourFilter").remove("silentUntil").apply()
        Notifier.cancel(c, Notifier.ID_SILENT)
    }
}
