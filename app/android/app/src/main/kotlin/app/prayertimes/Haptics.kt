package app.prayertimes

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import org.json.JSONObject

/**
 * The vibration for each sound moment, at full strength and on the alarm usage so it also fires on silent.
 * Each moment has its own shape so it can be told apart in a pocket: the start is long, short, long; the azan
 * is three long pulses; the preferred end is two short; the end is three quick pulses and a long one.
 */
object Haptics {
    private fun timings(moment: String): LongArray = when (moment) {
        "azan" -> longArrayOf(0, 900, 250, 900, 250, 1400)
        "prefBeep" -> longArrayOf(0, 220, 140, 220)
        "endBeep" -> longArrayOf(0, 140, 90, 140, 90, 140, 90, 700)
        else -> longArrayOf(0, 500, 200, 150, 200, 500)
    }

    /** The moment as the vibration sees it: a start that plays the azan itself vibrates as the azan. */
    fun momentOf(data: JSONObject): String {
        val moment = data.optString("moment", "start")
        return if (moment == "start" && data.optString("type") == "adhan") "azan" else moment
    }

    fun play(c: Context, data: JSONObject) {
        val v = if (Build.VERSION.SDK_INT >= 31) {
            c.getSystemService(VibratorManager::class.java).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            c.getSystemService(Vibrator::class.java)
        } ?: return
        val t = timings(momentOf(data))
        val effect = if (v.hasAmplitudeControl()) {
            // Odd places are pauses, even places after the first are pulses at full strength.
            VibrationEffect.createWaveform(t, IntArray(t.size) { if (it % 2 == 1) 255 else 0 }, -1)
        } else {
            VibrationEffect.createWaveform(t, -1)
        }
        if (Build.VERSION.SDK_INT >= 33) {
            v.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_ALARM))
        } else {
            @Suppress("DEPRECATION")
            v.vibrate(effect, AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build())
        }
    }
}
