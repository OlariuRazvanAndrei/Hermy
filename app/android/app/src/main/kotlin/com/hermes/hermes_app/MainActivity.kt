package com.hermes.hermes_app

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hermes/scroll_timer")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canDrawOverlays" -> result.success(Settings.canDrawOverlays(this))
                    "openOverlaySettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                        result.success(null)
                    }
                    "start" -> {
                        if (!Settings.canDrawOverlays(this)) {
                            result.error("no_overlay_permission", "Overlay permission missing", null)
                        } else {
                            val packages = call.argument<List<String>>("packages") ?: emptyList()
                            ScrollTimerService.start(this, packages)
                            result.success(null)
                        }
                    }
                    "stop" -> {
                        ScrollTimerService.stop(this)
                        result.success(null)
                    }
                    "isRunning" -> result.success(ScrollTimerService.isRunning)
                    else -> result.notImplemented()
                }
            }
    }
}
