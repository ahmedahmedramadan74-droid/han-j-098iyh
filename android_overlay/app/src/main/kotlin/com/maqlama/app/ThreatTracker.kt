package com.maqlama.app

/**
 * منطق نقي (بدون أي اعتماد على أندرويد) لتتبّع حالة التهديدات وإصدار أحداث التغيّر فقط.
 * فُصل ليُختبر بـ JUnit دون جهاز.
 */
class ThreatTracker {
    var recording: Boolean = false
        private set
    var externalDisplay: Boolean = false
        private set

    /** يُرجع حدثاً (type, active) إذا تغيّرت الحالة، وإلا null. */
    fun setRecording(active: Boolean): Pair<String, Boolean>? {
        if (recording == active) return null
        recording = active
        return "recording" to active
    }

    fun setExternalDisplay(active: Boolean): Pair<String, Boolean>? {
        if (externalDisplay == active) return null
        externalDisplay = active
        return "externalDisplay" to active
    }

    fun reset() {
        recording = false
        externalDisplay = false
    }
}
