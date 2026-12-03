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
                "claimPendingDelta" -> {
                    result.success(
                        ImameWidgetProvider.claimPendingDelta(applicationContext),
                    )
                }
                "ackPendingDelta" -> {
                    val txn = (call.argument<Number>("txn"))?.toInt() ?: 0
                    ImameWidgetProvider.ackPendingDelta(applicationContext, txn)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
