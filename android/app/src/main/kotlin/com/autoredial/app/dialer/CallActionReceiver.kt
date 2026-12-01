package com.autoredial.app.dialer

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telecom.Call

/** Handles Decline / Hang up buttons in the call notification. */
class CallActionReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val call = CallRegistry.primaryCall() ?: return
        when (intent.action) {
            ACTION_DECLINE ->
                if (CallRegistry.stateOf(call) == Call.STATE_RINGING) call.reject(false, null)
            ACTION_HANG_UP -> call.disconnect()
        }
    }

    companion object {
        const val ACTION_DECLINE = "com.autoredial.app.DECLINE"
        const val ACTION_HANG_UP = "com.autoredial.app.HANG_UP"
    }
}
