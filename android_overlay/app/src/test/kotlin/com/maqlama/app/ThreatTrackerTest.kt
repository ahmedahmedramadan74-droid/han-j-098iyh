package com.maqlama.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ThreatTrackerTest {
    @Test fun emitsOnlyOnChange() {
        val t = ThreatTracker()
        assertNull(t.setRecording(false))
        assertEquals("recording" to true, t.setRecording(true))
        assertNull(t.setRecording(true))
        assertEquals("recording" to false, t.setRecording(false))
    }

    @Test fun displayAndRecordingAreIndependent() {
        val t = ThreatTracker()
        t.setRecording(true)
        assertEquals("externalDisplay" to true, t.setExternalDisplay(true))
        assertTrue(t.recording && t.externalDisplay)
        t.reset()
        assertFalse(t.recording || t.externalDisplay)
    }
}
