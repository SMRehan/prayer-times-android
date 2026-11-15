package app.prayertimes

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.util.Log

/** Plays one sound so the user can hear it in settings: a recording from res/raw, or a file they picked. */
object SoundPreview {
    private const val TAG = "PrayerSoundPreview"
    private var player: MediaPlayer? = null

    /** Starts [raw] (a res/raw name) or [uri], replacing what is playing. Returns its length in ms, or 0 when it can't play. */
    fun play(c: Context, raw: String?, uri: String?): Int {
        stop()
        return runCatching {
            val mp = MediaPlayer()
            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            if (!raw.isNullOrEmpty()) {
                val id = c.resources.getIdentifier(raw, "raw", c.packageName)
                if (id == 0) { mp.release(); return 0 }
                c.resources.openRawResourceFd(id).use { mp.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            } else if (!uri.isNullOrEmpty()) {
                mp.setDataSource(c, Uri.parse(uri))
            } else { mp.release(); return 0 }
            mp.setOnCompletionListener { stop() }
            mp.prepare()
            mp.start()
            player = mp
            mp.duration
        }.getOrElse {
            Log.w(TAG, "preview failed: ${it.message}")
            stop()
            0
        }
    }

    fun stop() {
        player?.let { runCatching { it.stop() }; it.release() }
        player = null
    }
}
