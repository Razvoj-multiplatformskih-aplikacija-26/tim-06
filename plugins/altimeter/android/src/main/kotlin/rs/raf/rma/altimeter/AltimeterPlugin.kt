package rs.raf.rma.altimeter

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin

/// Jedini kod u projektu koji zna za Android.
///
/// Senzor pritiska (TYPE_PRESSURE) ne trazi nijednu dozvolu, ali ga nema na
/// svakom telefonu. Svaka provera koja ne prodje vraca „nije podrzano“, pa Dart
/// uvek dobije odgovor i korisnik tacnu poruku umesto praznog ekrana.
class AltimeterPlugin : FlutterPlugin, AltimeterApi {
    private var sensors: SensorManager? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        sensors = binding.applicationContext.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        AltimeterApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        AltimeterApi.setUp(binding.binaryMessenger, null)
        sensors = null
    }

    override fun measure(callback: (Result<ReadingMessage>) -> Unit) {
        val manager = sensors
        val sensor = manager?.getDefaultSensor(Sensor.TYPE_PRESSURE)
        if (manager == null || sensor == null) {
            callback(Result.success(ReadingMessage(status = ReadingStatus.NOT_SUPPORTED)))
            return
        }

        val handler = Handler(Looper.getMainLooper())
        var answered = false
        var listener: SensorEventListener? = null

        // Odgovor ide tacno jednom: senzor javlja vrednost vise puta, a cekanje
        // ima svoj rok, pa prvi od to dvoje zatvara merenje.
        val finish = { reading: ReadingMessage ->
            if (!answered) {
                answered = true
                listener?.let { manager.unregisterListener(it) }
                callback(Result.success(reading))
            }
        }

        listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                val pressure = event.values.firstOrNull() ?: return
                // Visina iz pritiska, prema standardnoj atmosferi. Stvarni pritisak na
                // nivou mora menja se sa vremenom, pa je i visina priblizna: zato
                // poredjenje sa vrhom ima toleranciju (packages/use_cases).
                val altitude = SensorManager.getAltitude(SensorManager.PRESSURE_STANDARD_ATMOSPHERE, pressure)
                finish(
                    ReadingMessage(
                        status = ReadingStatus.MEASURED,
                        altitudeM = altitude.toDouble(),
                        pressureHpa = pressure.toDouble(),
                    )
                )
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
        }

        handler.postDelayed({ finish(ReadingMessage(status = ReadingStatus.UNAVAILABLE)) }, READING_TIMEOUT_MS)
        // Handler na glavnoj petlji: Pigeon odgovor mora da se posalje sa glavne
        // niti, a senzor inace javlja sa svoje.
        manager.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI, handler)
    }

    private companion object {
        const val READING_TIMEOUT_MS = 3000L
    }
}
