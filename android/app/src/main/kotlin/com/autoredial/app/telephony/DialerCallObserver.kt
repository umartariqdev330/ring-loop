package com.autoredial.app.telephony

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.telecom.Call
import android.telecom.DisconnectCause
import android.util.Log
import com.autoredial.app.dialer.CallRegistry

/**
 * Follows the auto-redial call through Telecom's precise states (available
 * because the app is the default Phone app) and cuts it if it is still not
 * answered after the ring timeout.
 *
 * Emits {"state": "dialing" | "active" | "failed"} and
 * {"state": "disconnected", "outcome": "notConnected", "reason": ...}.
 */
class DialerCallObserver(
    private val emit: (Map<String, Any>) -> Unit,
) : CallRegistry.Listener {

    private val handler = Handler(Looper.getMainLooper())
    private val token = Any()
    private val tracker = DialerCallTracker()
    private var trackedCall: Call? = null
    private var callsBeforePlacing: Set<Call> = emptySet()
    private var ringTimeoutMs = 0L

    val isTracking: Boolean get() = tracker.isTracking

    fun begin(callId: Int, ringTimeoutSeconds: Int) {
        stop()
        ringTimeoutMs = ringTimeoutSeconds * 1000L
        callsBeforePlacing = CallRegistry.calls().toSet()
        tracker.onCallPlaced(callId)
        CallRegistry.addListener(this)
        postDelayed(START_TIMEOUT_MS) { handle(tracker.onStartTimeout(callId)) }
    }

    /** Stops tracking. A tracked call that was not answered yet is hung up. */
    fun stop() {
        if (tracker.isTracking) trackedCall?.disconnect()
        finish()
    }

    override fun onCallsChanged() {
        if (!tracker.isTracking) return
        val call = trackedCall ?: findPlacedCall()?.also { trackedCall = it } ?: return
        val state = mapState(CallRegistry.stateOf(call)) ?: return
        handle(tracker.onCallState(state, disconnectKind(call)))
    }

    private fun handle(action: DialerCallTracker.Action) {
        when (action) {
            is DialerCallTracker.Action.Dialing -> {
                handler.removeCallbacksAndMessages(token)
                postDelayed(ringTimeoutMs) { handle(tracker.onRingTimeout(action.callId)) }
                emit(mapOf("callId" to action.callId, "state" to "dialing"))
            }
            is DialerCallTracker.Action.Answered -> {
                finish()
                emit(mapOf("callId" to action.callId, "state" to "active"))
            }
            is DialerCallTracker.Action.Ended -> {
                finish()
                Log.d(TAG, "call ${action.callId} ended, reason=${action.reason.wireName}")
                emit(
                    mapOf(
                        "callId" to action.callId,
                        "state" to "disconnected",
                        "outcome" to "notConnected",
                        "reason" to action.reason.wireName,
                    ),
                )
            }
            is DialerCallTracker.Action.Cut -> {
                Log.d(TAG, "call ${action.callId} not answered in time, hanging up")
                trackedCall?.disconnect() // "Ended" follows when Telecom reports it.
            }
            is DialerCallTracker.Action.Failed -> {
                trackedCall?.disconnect()
                finish()
                emit(mapOf("callId" to action.callId, "state" to "failed"))
            }
            DialerCallTracker.Action.None -> Unit
        }
    }

    private fun finish() {
        handler.removeCallbacksAndMessages(token)
        CallRegistry.removeListener(this)
        tracker.reset()
        trackedCall = null
    }

    /** The outgoing call that appeared after we placed ours. */
    private fun findPlacedCall(): Call? = CallRegistry.calls().firstOrNull {
        it !in callsBeforePlacing && CallRegistry.stateOf(it) != Call.STATE_RINGING
    }

    private fun mapState(state: Int): DialerCallState? = when (state) {
        Call.STATE_NEW, Call.STATE_CONNECTING, Call.STATE_SELECT_PHONE_ACCOUNT -> DialerCallState.CONNECTING
        Call.STATE_DIALING -> DialerCallState.DIALING
        Call.STATE_ACTIVE, Call.STATE_HOLDING -> DialerCallState.ACTIVE
        Call.STATE_DISCONNECTED -> DialerCallState.DISCONNECTED
        else -> null
    }

    private fun disconnectKind(call: Call): DisconnectKind? =
        when (call.details.disconnectCause?.code) {
            null -> null
            DisconnectCause.BUSY -> DisconnectKind.BUSY
            DisconnectCause.LOCAL -> DisconnectKind.LOCAL
            DisconnectCause.REMOTE, DisconnectCause.REJECTED -> DisconnectKind.REMOTE
            DisconnectCause.ERROR, DisconnectCause.RESTRICTED -> DisconnectKind.ERROR
            else -> DisconnectKind.OTHER
        }

    private fun postDelayed(delayMs: Long, block: () -> Unit) {
        handler.postAtTime(Runnable(block), token, SystemClock.uptimeMillis() + delayMs)
    }

    private companion object {
        const val TAG = "AutoRedial"

        /** Time allowed for the call to start ringing (includes a SIM prompt). */
        const val START_TIMEOUT_MS = 60_000L
    }
}
