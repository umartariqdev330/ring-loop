package com.autoredial.app.dialer

import android.os.Build
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.InCallService

/**
 * Process-wide list of the device's current calls, fed by
 * [AutoRedialInCallService] while this app is the default Phone app.
 * The in-call screen, notifications and auto-redial all observe it.
 * Accessed on the main thread only.
 */
object CallRegistry {

    fun interface Listener {
        fun onCallsChanged()
    }

    private val calls = mutableListOf<Call>()
    private val listeners = linkedSetOf<Listener>()

    var service: InCallService? = null
        internal set
    var audioState: CallAudioState? = null
        private set

    private val callCallback = object : Call.Callback() {
        override fun onStateChanged(call: Call, state: Int) = notifyChanged()
        override fun onDetailsChanged(call: Call, details: Call.Details) = notifyChanged()
    }

    fun calls(): List<Call> = calls.toList()

    fun addListener(listener: Listener) {
        listeners += listener
    }

    fun removeListener(listener: Listener) {
        listeners -= listener
    }

    internal fun onCallAdded(call: Call) {
        calls += call
        call.registerCallback(callCallback)
        notifyChanged()
    }

    internal fun onCallRemoved(call: Call) {
        call.unregisterCallback(callCallback)
        calls -= call
        notifyChanged()
    }

    internal fun onAudioStateChanged(state: CallAudioState?) {
        audioState = state
        notifyChanged()
    }

    internal fun clear() {
        calls.forEach { it.unregisterCallback(callCallback) }
        calls.clear()
        audioState = null
        notifyChanged()
    }

    /** The call to show: ringing first, then one being set up, active, held, ended. */
    fun primaryCall(): Call? = calls.minByOrNull { displayPriority(stateOf(it)) }

    fun stateOf(call: Call): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            call.details.state
        } else {
            @Suppress("DEPRECATION")
            call.state
        }

    fun setMuted(muted: Boolean) {
        service?.setMuted(muted)
    }

    fun setSpeaker(on: Boolean) {
        val route = if (on) CallAudioState.ROUTE_SPEAKER else CallAudioState.ROUTE_WIRED_OR_EARPIECE
        @Suppress("DEPRECATION")
        service?.setAudioRoute(route)
    }

    private fun displayPriority(state: Int): Int = when (state) {
        Call.STATE_RINGING -> 0
        Call.STATE_SELECT_PHONE_ACCOUNT -> 1
        Call.STATE_CONNECTING, Call.STATE_DIALING -> 2
        Call.STATE_ACTIVE -> 3
        Call.STATE_HOLDING -> 4
        else -> 5
    }

    private fun notifyChanged() = listeners.toList().forEach { it.onCallsChanged() }
}
