package xyz.teages.vtablet

import android.view.MotionEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var motionSamples = 0L

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_MOVE) {
            // Historical positions arrive batched with the current position.
            // Count sample times once even when multiple fingers are present.
            motionSamples += event.historySize + 1L
        }
        return super.dispatchTouchEvent(event)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vtablet/input_stats")
            .setMethodCallHandler { call, result ->
                if (call.method == "motionSamples") result.success(motionSamples)
                else result.notImplemented()
            }
    }
}
