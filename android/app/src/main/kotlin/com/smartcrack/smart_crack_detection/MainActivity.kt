package com.smartcrack.smart_crack_detection

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val analyzer by lazy { OnDeviceCrackAnalyzer(applicationContext) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.smartcrack/on_device_analysis",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkModel" -> runInBackground(result) {
                    analyzer.checkModel()
                    true
                }

                "analyzeImage" -> {
                    val imagePath = call.argument<String>("imagePath")
                    if (imagePath.isNullOrBlank()) {
                        result.error("INVALID_IMAGE_PATH", "مسار الصورة غير صالح.", null)
                    } else {
                        runInBackground(result) { analyzer.analyze(imagePath) }
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun <T> runInBackground(
        result: MethodChannel.Result,
        operation: () -> T,
    ) {
        worker.execute {
            try {
                val value = operation()
                mainHandler.post { result.success(value) }
            } catch (error: Exception) {
                mainHandler.post {
                    result.error(
                        "ON_DEVICE_ANALYSIS_FAILED",
                        error.message ?: "فشل تشغيل نموذج التحليل على الهاتف.",
                        null,
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        worker.execute { analyzer.close() }
        worker.shutdown()
        super.onDestroy()
    }
}
