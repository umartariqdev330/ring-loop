package com.autoredial.app.dialer

import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.InCallService

/**
 * Bound by Android's Telecom service while this app is the default Phone app.
 * It receives every call on the device (incoming and outgoing) and must show
 * a UI for them, which [InCallActivity] and [CallNotifications] provide.
 * Telecom itself plays the ringtone and writes the call log.
 */
class AutoRedialInCallService : InCallService() {

    private val notificationUpdater = CallRegistry.Listener { CallNotifications.update(this) }

    override fun onCreate() {
        super.onCreate()
        CallRegistry.service = this
        CallRegistry.addListener(notificationUpdater)
    }

    override fun onDestroy() {
        CallRegistry.removeListener(notificationUpdater)
        CallRegistry.service = null
        CallRegistry.clear()
        CallNotifications.cancel(this)
        super.onDestroy()
    }

    override fun onCallAdded(call: Call) {
        CallRegistry.onCallAdded(call)
        // InCallService is exempt from background activity-start limits.
        startActivity(InCallActivity.intent(this))
    }

    override fun onCallRemoved(call: Call) {
        CallRegistry.onCallRemoved(call)
    }

    @Deprecated("Deprecated in Java")
    override fun onCallAudioStateChanged(audioState: CallAudioState?) {
        CallRegistry.onAudioStateChanged(audioState)
    }
}
