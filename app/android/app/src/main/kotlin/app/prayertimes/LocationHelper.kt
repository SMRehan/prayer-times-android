package app.prayertimes

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.Executors

/**
 * "Use my current location": asks for coarse location once, takes one fix
 * and names it with the platform geocoder. Times only need the city, so
 * coarse is enough. "Update automatically" also takes a fix with the app
 * closed (30 min before each prayer phase), which needs "Allow all the time".
 */
object LocationHelper {
    const val REQ_LOCATION = 4403
    const val REQ_BACKGROUND = 4404
    private var pending: (() -> Unit)? = null
    private var denied: (() -> Unit)? = null
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun granted(c: Context) =
        c.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    /** Called from MainActivity.onRequestPermissionsResult. */
    fun onPermissionResult(c: Context) {
        val ok = pending
        val no = denied
        pending = null
        denied = null
        if (granted(c)) ok?.invoke() else no?.invoke()
    }

    fun backgroundGranted(c: Context) = Build.VERSION.SDK_INT < 29 ||
        c.checkSelfPermission(Manifest.permission.ACCESS_BACKGROUND_LOCATION) == PackageManager.PERMISSION_GRANTED

    /**
     * For "Update automatically": coarse location first, then "Allow all the time" (Android shows its
     * own settings page for that). Answers whether the background check can run.
     */
    fun requestBackground(c: Context, activity: Activity?, result: MethodChannel.Result) {
        if (granted(c) && backgroundGranted(c)) return result.success(true)
        if (activity == null) return result.success(false)
        if (!granted(c)) {
            pending = { askBackground(activity) }
            denied = {}
            activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), REQ_LOCATION)
        } else {
            askBackground(activity)
        }
        result.success(false)
    }

    private fun askBackground(activity: Activity) {
        if (Build.VERSION.SDK_INT >= 29) activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION), REQ_BACKGROUND)
    }

    fun current(c: Context, activity: Activity?, result: MethodChannel.Result) {
        if (!granted(c)) {
            if (activity == null) return result.success(mapOf("error" to "permission"))
            pending = { fix(c, result) }
            denied = { result.success(mapOf("error" to "permission")) }
            activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), REQ_LOCATION)
            return
        }
        fix(c, result)
    }

    @Suppress("MissingPermission")
    private fun fix(c: Context, result: MethodChannel.Result) {
        val lm = c.getSystemService(LocationManager::class.java)!!
        val provider = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.FUSED_PROVIDER, LocationManager.GPS_PROVIDER)
            .firstOrNull { runCatching { lm.isProviderEnabled(it) }.getOrDefault(false) }
        var answered = false
        fun answer(loc: Location?) {
            if (answered) return
            answered = true
            if (loc == null) return result.success(mapOf("error" to "unavailable"))
            io.execute {
                val named = name(c, loc.latitude, loc.longitude)
                main.post {
                    result.success(
                        mapOf(
                            "lat" to loc.latitude,
                            "lon" to loc.longitude,
                            "zone" to TimeZone.getDefault().id,
                            "name" to named?.first,
                            "region" to named?.second,
                        ),
                    )
                }
            }
        }
        val last = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER, LocationManager.FUSED_PROVIDER)
            .mapNotNull { runCatching { lm.getLastKnownLocation(it) }.getOrNull() }
            .maxByOrNull { it.time }
        if (provider == null) return answer(last)
        if (Build.VERSION.SDK_INT >= 30) {
            lm.getCurrentLocation(provider, CancellationSignal(), c.mainExecutor) { loc -> answer(loc ?: last) }
            // Some devices never call back without a fix: fall back after 10 s.
            main.postDelayed({ answer(last) }, 10_000)
        } else {
            answer(last)
        }
    }

    /** City and region for a point, or null when the geocoder has nothing. */
    @Suppress("DEPRECATION")
    private fun name(c: Context, lat: Double, lon: Double): Pair<String, String>? = runCatching {
        if (!Geocoder.isPresent()) return null
        val a = Geocoder(c, Locale.ENGLISH).getFromLocation(lat, lon, 1)?.firstOrNull() ?: return null
        val city = a.locality ?: a.subAdminArea ?: a.adminArea ?: return null
        city to listOfNotNull(a.adminArea, a.countryName).distinct().joinToString(", ")
    }.getOrNull()
}
