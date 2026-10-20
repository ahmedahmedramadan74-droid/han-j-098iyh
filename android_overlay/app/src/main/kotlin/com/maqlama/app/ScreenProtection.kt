package com.maqlama.app

import android.app.Activity
import android.content.Context
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Display
import android.view.WindowManager
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.lang.reflect.InvocationHandler
import java.lang.reflect.Proxy
import java.util.concurrent.Executor
import java.util.function.Consumer

/**
 * حماية الشاشة للمحتوى المحمي:
 *  - enable(): يضيف FLAG_SECURE للنافذة ويتحقق فعلياً أنه طُبّق، ثم يبدأ الرصد.
 *  - disable(): يزيل FLAG_SECURE ويوقف الرصد.
 *  - الرصد (best-effort):
 *      * أندرويد 15+ : WindowManager.addScreenRecordingCallback (إذن DETECT_SCREEN_RECORDING)
 *      * أندرويد 14+ : Activity.ScreenCaptureCallback لمحاولات لقطة الشاشة (إذن DETECT_SCREEN_CAPTURE)
 *    واجهتا API 34/35 تُستدعيان بالانعكاس (reflection) حتى يُترجم الكود مع أي compileSdk
 *    دون الحاجة لـ SDK 35، وتُحمَّلان فقط على الأجهزة التي تدعمهما.
 *      * كل الإصدارات : DisplayManager.DisplayListener لاكتشاف شاشات خارجية/Cast/Presentation.
 *
 * تنبيه: لا حماية مطلقة — انظر docs/SCREEN_PROTECTION_AR.md للقيود.
 */
class ScreenProtection(private val activity: Activity) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "maqlama/screen_protection"
        const val EVENT_CHANNEL = "maqlama/screen_protection/events"
        private const val API_UPSIDE_DOWN_CAKE = 34
        private const val API_VANILLA_ICE_CREAM = 35
    }

    private var sink: EventChannel.EventSink? = null
    private var secure = false
    private var monitoring = false
    private val tracker = ThreatTracker()

    private val displayManager: DisplayManager =
        activity.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager

    // منفّذ على خيط الواجهة (بدل Context.getMainExecutor الذي يحتاج API 28)
    private val uiHandler = Handler(Looper.getMainLooper())
    private val mainExecutor = Executor { r -> uiHandler.post(r) }

    // مخزّنة كـ Any? حتى لا تُحمَّل أصناف API 34/35 على الأجهزة الأقدم.
    private var screenCaptureCallback: Any? = null
    private var recordingCallback: Any? = null

    private val displayListener = object : DisplayManager.DisplayListener {
        override fun onDisplayAdded(displayId: Int) = refreshDisplays()
        override fun onDisplayRemoved(displayId: Int) = refreshDisplays()
        override fun onDisplayChanged(displayId: Int) = refreshDisplays()
    }

    // ---------------- MethodChannel ----------------
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "enable" -> result.success(enable())
            "disable" -> { disable(); result.success(true) }
            "status" -> result.success(
                mapOf(
                    "secure" to isFlagSet(),
                    "recording" to tracker.recording,
                    "externalDisplay" to tracker.externalDisplay,
                    "sdk" to Build.VERSION.SDK_INT,
                    "recordingCallbackSupported" to (Build.VERSION.SDK_INT >= API_VANILLA_ICE_CREAM),
                    "screenshotCallbackSupported" to (Build.VERSION.SDK_INT >= API_UPSIDE_DOWN_CAKE)
                )
            )
            else -> result.notImplemented()
        }
    }

    private fun isFlagSet(): Boolean =
        (activity.window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE) != 0

    /** يُنفَّذ على خيط الواجهة (MethodChannel يعمل عليه أصلاً). يُرجع true فقط إن تأكد وجود العلم. */
    fun enable(): Boolean {
        return try {
            activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            secure = isFlagSet()
            if (secure) startMonitoring() else { /* فشل: Dart سيرفض التشغيل (fail-closed) */ }
            secure
        } catch (e: Exception) {
            false
        }
    }

    fun disable() {
        stopMonitoring()
        try {
            activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } catch (_: Exception) {
        }
        secure = false
        tracker.reset()
    }

    /** يُستدعى من onResume: يعيد تثبيت العلم إن كانت الحماية مطلوبة (احتياط). */
    fun onResume() {
        if (secure && !isFlagSet()) {
            activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        if (secure) refreshDisplays()
    }

    fun dispose() {
        disable()
        sink = null
    }

    // ---------------- EventChannel ----------------
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        // الحالة الحالية فور الاشتراك
        if (tracker.recording) emit("recording", true)
        if (tracker.externalDisplay) emit("externalDisplay", true)
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private fun emit(type: String, active: Boolean) {
        sink?.success(mapOf("type" to type, "active" to active))
    }

    private fun emit(change: Pair<String, Boolean>?) {
        if (change != null) emit(change.first, change.second)
    }

    // ---------------- الرصد ----------------
    private fun startMonitoring() {
        if (monitoring) return
        monitoring = true
        refreshDisplays()
        displayManager.registerDisplayListener(displayListener, null)

        if (Build.VERSION.SDK_INT >= API_UPSIDE_DOWN_CAKE) {
            try {
                val cbClass = Class.forName("android.app.Activity\$ScreenCaptureCallback")
                val handler = InvocationHandler { proxy, method, args ->
                    when (method.name) {
                        "onScreenCaptured" -> { emit("screenshot", true); null }
                        "hashCode" -> System.identityHashCode(proxy)
                        "equals" -> proxy === args?.getOrNull(0)
                        "toString" -> "MaqlamaScreenCaptureCallback"
                        else -> null
                    }
                }
                val cb = Proxy.newProxyInstance(cbClass.classLoader, arrayOf(cbClass), handler)
                Activity::class.java
                    .getMethod("registerScreenCaptureCallback", Executor::class.java, cbClass)
                    .invoke(activity, mainExecutor, cb)
                screenCaptureCallback = cb
            } catch (_: Throwable) {
                // الإذن غير ممنوح أو غير مدعوم — نكمل بدون هذه الطبقة
            }
        }
        if (Build.VERSION.SDK_INT >= API_VANILLA_ICE_CREAM) {
            try {
                // SCREEN_RECORDING_STATE_VISIBLE = 1 , SCREEN_RECORDING_STATE_NOT_VISIBLE = 0
                val consumer = Consumer<Int> { state -> emit(tracker.setRecording(state == 1)) }
                val initial = WindowManager::class.java
                    .getMethod("addScreenRecordingCallback", Executor::class.java, Consumer::class.java)
                    .invoke(activity.windowManager, mainExecutor, consumer)
                recordingCallback = consumer
                emit(tracker.setRecording((initial as? Int) == 1))
            } catch (_: Throwable) {
            }
        }
    }

    private fun stopMonitoring() {
        if (!monitoring) return
        monitoring = false
        try { displayManager.unregisterDisplayListener(displayListener) } catch (_: Exception) {}
        val capture = screenCaptureCallback
        if (capture != null && Build.VERSION.SDK_INT >= API_UPSIDE_DOWN_CAKE) {
            try {
                val cbClass = Class.forName("android.app.Activity\$ScreenCaptureCallback")
                Activity::class.java
                    .getMethod("unregisterScreenCaptureCallback", cbClass)
                    .invoke(activity, capture)
            } catch (_: Throwable) {}
        }
        val rec = recordingCallback
        if (rec != null && Build.VERSION.SDK_INT >= API_VANILLA_ICE_CREAM) {
            try {
                WindowManager::class.java
                    .getMethod("removeScreenRecordingCallback", Consumer::class.java)
                    .invoke(activity.windowManager, rec)
            } catch (_: Throwable) {}
        }
        screenCaptureCallback = null
        recordingCallback = null
    }

    /** أي شاشة غير الرئيسية وغير الخاصة بالنظام تُعدّ شاشة خارجية/عرض متزامن. */
    private fun refreshDisplays() {
        val external = displayManager.displays.any {
            it.displayId != Display.DEFAULT_DISPLAY && (it.flags and Display.FLAG_PRIVATE) == 0
        }
        emit(tracker.setExternalDisplay(external))
    }
}
