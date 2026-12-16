package legal.p2p.biclou

import android.content.Context
import android.os.PowerManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var rideWake: PowerManager.WakeLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // During a ride, out of the front: keeps the processor running so
        // that the reads of trips/ongoing keep their pace with the screen
        // off (lib/platform/ride_alerts.dart, keepAwake).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "legal.p2p.biclou/ride_wake")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hold" -> {
                        val ms = call.argument<Number>("ms")?.toLong()
                        if (ms == null || ms <= 0) {
                            releaseRideWake()
                        } else {
                            // Not reference counted: each hold replaces the
                            // previous timeout.
                            val lock = rideWake ?: (getSystemService(Context.POWER_SERVICE) as PowerManager)
                                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "biclou:ride")
                                .apply { setReferenceCounted(false) }
                                .also { rideWake = it }
                            lock.acquire(ms)
                        }
                        result.success(null)
                    }
                    "release" -> {
                        releaseRideWake()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // The Dart side that reads the ride goes with the engine.
        releaseRideWake()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun releaseRideWake() {
        rideWake?.takeIf { it.isHeld }?.release()
    }
}
