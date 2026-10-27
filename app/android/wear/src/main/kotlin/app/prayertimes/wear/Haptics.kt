package app.prayertimes.wear

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * The watch's buzzes. Taps in the app are short and light; a mark is firm; the alerts at each period are
 * patterns you can tell apart by feel with the screen off: start (three long), jamaat heads-up (one tap),
 * preferred-end heads-up (two short), preferred end (one medium), ending soon (three quick), end (one long).
 */
object Haptics {
    enum class Alert(val timings: LongArray) {
        START(longArrayOf(0, 600, 300, 600, 300, 600)),
        JAMAAT_SOON(longArrayOf(0, 200)),
        PREFERRED_SOON(longArrayOf(0, 140, 120, 140)),
        PREFERRED_END(longArrayOf(0, 420)),
        ENDING_SOON(longArrayOf(0, 150, 100, 150, 100, 150)),
        END(longArrayOf(0, 900)),
    }

    private fun vibrator(c: Context): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) c.getSystemService(VibratorManager::class.java)?.defaultVibrator
        else @Suppress("DEPRECATION") c.getSystemService(Vibrator::class.java)

    private fun play(c: Context, effect: VibrationEffect) {
        runCatching { vibrator(c)?.vibrate(effect) }
    }

    /** A light click for a tap on a button or a choice. */
    fun click(c: Context) = play(c, VibrationEffect.createPredefined(VibrationEffect.EFFECT_CLICK))

    /** A firm double pulse when a mark is saved. */
    fun confirm(c: Context) = play(c, VibrationEffect.createWaveform(longArrayOf(0, 40, 60, 90), intArrayOf(0, 200, 0, 255), -1))

    /** A single soft tick for Undo and Unmark. */
    fun undo(c: Context) = play(c, VibrationEffect.createPredefined(VibrationEffect.EFFECT_TICK))

    /** One buzz as the ring moves into the next period while the app is open. */
    fun period(c: Context) = play(c, VibrationEffect.createWaveform(longArrayOf(0, 120, 80, 120), intArrayOf(0, 255, 0, 255), -1))

    /** The Qibla alignment: two firm pulses. */
    fun qibla(c: Context) = play(c, VibrationEffect.createWaveform(longArrayOf(0, 70, 80, 110), intArrayOf(0, 255, 0, 255), -1))

    /** An alert for a moment, with the screen on or off. */
    fun alert(c: Context, kind: Alert) {
        val amps = IntArray(kind.timings.size) { if (it % 2 == 1) 255 else 0 }
        play(c, VibrationEffect.createWaveform(kind.timings, amps, -1))
    }
}
