package com.autoredial.app.telephony

import com.autoredial.app.telephony.DialerCallState.ACTIVE
import com.autoredial.app.telephony.DialerCallState.CONNECTING
import com.autoredial.app.telephony.DialerCallState.DIALING
import com.autoredial.app.telephony.DialerCallState.DISCONNECTED
import com.autoredial.app.telephony.DialerCallTracker.Action
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class DialerCallTrackerTest {

    private fun dialingTracker(id: Int = 7): DialerCallTracker {
        val tracker = DialerCallTracker()
        tracker.onCallPlaced(id)
        assertEquals(Action.None, tracker.onCallState(CONNECTING, null))
        assertEquals(Action.Dialing(id), tracker.onCallState(DIALING, null))
        return tracker
    }

    @Test
    fun `answered call is reported as answered`() {
        val tracker = dialingTracker()
        assertEquals(Action.Answered(7), tracker.onCallState(ACTIVE, null))
        assertFalse(tracker.isTracking)
    }

    @Test
    fun `ring timeout cuts the call and reports no answer`() {
        val tracker = dialingTracker()
        assertEquals(Action.Cut(7), tracker.onRingTimeout(7))
        assertEquals(
            Action.Ended(7, EndReason.NO_ANSWER),
            tracker.onCallState(DISCONNECTED, DisconnectKind.LOCAL),
        )
    }

    @Test
    fun `ring timeout after answer does nothing`() {
        val tracker = dialingTracker()
        tracker.onCallState(ACTIVE, null)
        assertEquals(Action.None, tracker.onRingTimeout(7))
    }

    @Test
    fun `busy disconnect is reported as busy`() {
        val tracker = dialingTracker()
        assertEquals(
            Action.Ended(7, EndReason.BUSY),
            tracker.onCallState(DISCONNECTED, DisconnectKind.BUSY),
        )
    }

    @Test
    fun `other disconnect causes map to reasons`() {
        assertEquals(
            Action.Ended(7, EndReason.ENDED_BY_YOU),
            dialingTracker().onCallState(DISCONNECTED, DisconnectKind.LOCAL),
        )
        assertEquals(
            Action.Ended(7, EndReason.ENDED_BY_REMOTE),
            dialingTracker().onCallState(DISCONNECTED, DisconnectKind.REMOTE),
        )
        assertEquals(
            Action.Ended(7, EndReason.ERROR),
            dialingTracker().onCallState(DISCONNECTED, DisconnectKind.ERROR),
        )
        assertEquals(
            Action.Ended(7, EndReason.OTHER),
            dialingTracker().onCallState(DISCONNECTED, null),
        )
    }

    @Test
    fun `call that never rings fails on start timeout`() {
        val tracker = DialerCallTracker()
        tracker.onCallPlaced(3)
        tracker.onCallState(CONNECTING, null)
        assertEquals(Action.Failed(3), tracker.onStartTimeout(3))
        assertEquals(Action.None, tracker.onCallState(DIALING, null))
    }

    @Test
    fun `stale timeouts are ignored`() {
        val tracker = dialingTracker(id = 2)
        assertEquals(Action.None, tracker.onRingTimeout(1))
        assertEquals(Action.None, tracker.onStartTimeout(2))
    }

    @Test
    fun `call failing before ringing is reported as ended`() {
        val tracker = DialerCallTracker()
        tracker.onCallPlaced(4)
        assertEquals(
            Action.Ended(4, EndReason.ERROR),
            tracker.onCallState(DISCONNECTED, DisconnectKind.ERROR),
        )
    }

    @Test
    fun `nothing is reported after reset`() {
        val tracker = dialingTracker()
        tracker.reset()
        assertEquals(Action.None, tracker.onCallState(ACTIVE, null))
        assertEquals(Action.None, tracker.onRingTimeout(7))
    }
}
