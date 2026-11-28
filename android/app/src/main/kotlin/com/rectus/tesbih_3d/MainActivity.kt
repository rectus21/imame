package com.rectus.tesbih_3d

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.rectus.tesbih_3d/home_widget",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as? Map<String, Any?> ?: emptyMap()
                    ImameWidgetProvider.saveSnapshotAndRefresh(applicationContext, args)
                    result.success(null)
                }
                "consumePendingDelta" -> {
                    result.success(
                        ImameWidgetProvider.consumePendingDelta(applicationContext),
                    )
                }
                else -> result.notImplemented()
            }
        }
    }
}
