package com.autoredial.app.telephony

/** Telecom call states that matter for auto-redial (when the app is the default Phone app). */
enum class DialerCallState { CONNECTING, DIALING, ACTIVE, DISCONNECTED }

/** Simplified Telecom DisconnectCause codes. */
enum class DisconnectKind { BUSY, LOCAL, REMOTE, ERROR, OTHER }

/** Why an unanswered outgoing call ended. Names match the Dart enum. */
enum class EndReason(val wireName: String) {
    BUSY("busy"),
    NO_ANSWER("noAnswer"),
    ENDED_BY_YOU("endedByYou"),
    ENDED_BY_REMOTE("endedByRemote"),
    ERROR("error"),
    OTHER("other"),
}

/**
 * Tracks one auto-redial call using the precise Telecom states that only the
 * default Phone app receives. Plain Kotlin so it can be unit tested.
 *
 * DIALING covers ringing and any network announcement ("number is busy",
 * "cannot be reached"), which is played before the call is answered. Only
 * ACTIVE means the other side really answered, so the app can safely cut a
 * call that is still DIALING after the ring timeout.
 */
class DialerCallTracker {

    sealed interface Action {
        data object None : Action
        /** The call is ringing: start the ring timeout. */
        data class Dialing(val callId: Int) : Action
        data class Answered(val callId: Int) : Action
        data class Ended(val callId: Int, val reason: EndReason) : Action
        /** Hang the call up (ring timeout passed without an answer). */
        data class Cut(val callId: Int) : Action
        /** The call never started ringing in time. */
        data class Failed(val callId: Int) : Action
    }

    private enum class Phase { NONE, WAITING, DIALING }

    private var phase = Phase.NONE
    private var callId: Int? = null
    private var cutByApp = false

    val isTracking: Boolean get() = phase != Phase.NONE

    fun onCallPlaced(id: Int) {
        callId = id
        phase = Phase.WAITING
        cutByApp = false
    }

    fun onCallState(state: DialerCallState, disconnect: DisconnectKind?): Action {
        val id = callId ?: return Action.None
        return when (state) {
            DialerCallState.CONNECTING -> Action.None
            DialerCallState.DIALING -> {
                if (phase != Phase.WAITING) return Action.None
                phase = Phase.DIALING
                Action.Dialing(id)
            }
            DialerCallState.ACTIVE -> {
                reset()
                Action.Answered(id)
            }
            DialerCallState.DISCONNECTED -> {
                val reason = reasonFor(disconnect)
                reset()
                Action.Ended(id, reason)
            }
        }
    }

    fun onRingTimeout(id: Int): Action {
        if (phase != Phase.DIALING || callId != id) return Action.None
        cutByApp = true
        return Action.Cut(id)
    }

    fun onStartTimeout(id: Int): Action {
        if (phase != Phase.WAITING || callId != id) return Action.None
        reset()
        return Action.Failed(id)
    }

    fun reset() {
        phase = Phase.NONE
        callId = null
        cutByApp = false
    }

    private fun reasonFor(kind: DisconnectKind?): EndReason = when {
        cutByApp -> EndReason.NO_ANSWER
        kind == DisconnectKind.BUSY -> EndReason.BUSY
        kind == DisconnectKind.LOCAL -> EndReason.ENDED_BY_YOU
        kind == DisconnectKind.REMOTE -> EndReason.ENDED_BY_REMOTE
        kind == DisconnectKind.ERROR -> EndReason.ERROR
        else -> EndReason.OTHER
    }
}
