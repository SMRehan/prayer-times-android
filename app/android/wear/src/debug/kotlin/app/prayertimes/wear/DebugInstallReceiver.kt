package app.prayertimes.wear

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.io.File

/**
 * Debug builds only: installs files/update.apk, to try the installer without the phone.
 * `adb shell am broadcast -n app.prayertimes/.wear.DebugInstallReceiver`
 */
class DebugInstallReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val apk = File(c.filesDir, "update.apk")
        if (apk.exists()) WatchInstaller.install(c, apk, fromUser = intent.getBooleanExtra("fromUser", false))
    }
}
