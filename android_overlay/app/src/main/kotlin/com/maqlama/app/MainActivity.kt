package com.maqlama.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var protection: ScreenProtection? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val p = ScreenProtection(this)
        protection = p
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, ScreenProtection.METHOD_CHANNEL).setMethodCallHandler(p)
        EventChannel(messenger, ScreenProtection.EVENT_CHANNEL).setStreamHandler(p)
    }

    override fun onResume() {
        super.onResume()
        protection?.onResume()
    }

    override fun onDestroy() {
        // أمان إضافي: لا يبقى FLAG_SECURE ولا مستمعون بعد إغلاق النشاط.
        protection?.dispose()
        protection = null
        super.onDestroy()
    }
}
