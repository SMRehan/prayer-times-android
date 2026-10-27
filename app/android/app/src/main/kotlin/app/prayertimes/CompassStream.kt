package app.prayertimes

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel

/**
 * The Qibla compass: heading from the rotation vector, corrected from
 * magnetic to true north for the place the app shows. Sends about ten
 * readings a second while the Qibla tab listens, nothing otherwise.
 */
class CompassStream(private val context: Context) : EventChannel.StreamHandler, SensorEventListener {
    companion object {
        const val CHANNEL = "app.prayertimes/compass"
    }

    private val sm = context.getSystemService(SensorManager::class.java)
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f
    private var accuracy = SensorManager.SENSOR_STATUS_UNRELIABLE
    private var last = 0L
    private val matrix = FloatArray(9)
    private val angles = FloatArray(3)

    /** Arguments: `{lat, lon}` of the place, for the declination. */
    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val sensor = sm?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (sensor == null) {
            events.success(mapOf("available" to false))
            events.endOfStream()
            return
        }
        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Number)?.toFloat() ?: 0f
        val lon = (args?.get("lon") as? Number)?.toFloat() ?: 0f
        declination = GeomagneticField(lat, lon, 0f, System.currentTimeMillis()).declination
        sink = events
        sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    /** The app went to the background: stop the sensor, keep the stream for when it comes back. */
    fun pause() {
        sm?.unregisterListener(this)
    }

    fun resume() {
        if (sink == null) return
        val sensor = sm?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: return
        sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        sm?.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(e: SensorEvent) {
        val now = System.currentTimeMillis()
        if (now - last < 90) return
        last = now
        SensorManager.getRotationMatrixFromVector(matrix, e.values)
        SensorManager.getOrientation(matrix, angles)
        val magnetic = Math.toDegrees(angles[0].toDouble())
        val heading = ((magnetic + declination) % 360 + 360) % 360
        sink?.success(
            mapOf(
                "available" to true,
                "heading" to heading,
                "accuracy" to accuracy,
                // Flat within about 25 degrees: pitch and roll both small.
                "flat" to (Math.abs(angles[1]) < 0.45 && Math.abs(angles[2]) < 0.45),
            ),
        )
    }

    override fun onAccuracyChanged(sensor: Sensor, a: Int) {
        accuracy = a
    }
}
