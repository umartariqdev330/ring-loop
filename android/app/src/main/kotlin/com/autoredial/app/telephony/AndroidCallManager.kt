package com.autoredial.app.telephony

import android.content.Context
import android.net.Uri
import android.os.Bundle
import android.telecom.TelecomManager
import android.util.Log
import com.autoredial.app.R
import com.autoredial.app.dialer.DefaultDialer

/**
 * Places one outgoing cellular call at a time and reports its lifecycle via
 * [DialerCallObserver]:
 *
 *   startCall -> {"state": "dialing"}       ringing / not answered yet
 *             -> {"state": "active"}        the other side answered
 *             -> {"state": "disconnected",  ended unanswered (or cut after
 *                 "outcome": "notConnected", the ring timeout)
 *                 "reason": busy|noAnswer|endedByYou|endedByRemote|error|other}
 *             -> {"state": "failed"}        the call never started ringing
 *
 * Auto-redial requires the app to be the default Phone app: only then does
 * Android report whether a call was answered (Telecom ACTIVE state), so no
 * call-log access is needed. Every event carries the "callId" returned by
 * startCall. All work runs on the main thread.
 */
class AndroidCallManager(
    private val context: Context,
    emit: (Map<String, Any>) -> Unit,
) {
    private val telecomManager = context.getSystemService(TelecomManager::class.java)
    private val capabilityChecker = TelephonyCapabilityChecker(context)
    private val dialerObserver = DialerCallObserver(emit)
    private var nextCallId = 1

    fun capabilities(): TelephonyCapability = capabilityChecker.check()

    fun startCall(phoneNumber: String, ringTimeoutSeconds: Int): Map<String, Any> {
        if (!DefaultDialer.isHeld(context)) {
            val appName = context.getString(R.string.app_name)
            return error(ErrorCodes.NOT_DEFAULT_PHONE_APP, "Set $appName as the default Phone app")
        }
        if (!PhonePermissions.allGranted(context)) {
            return error(ErrorCodes.PERMISSION_DENIED, "Phone permission is required")
        }
        val capability = capabilityChecker.check()
        if (!capability.canPlaceCalls) {
            return error(ErrorCodes.NO_CELLULAR, capability.message ?: "Calls are not supported")
        }
        try {
            if (dialerObserver.isTracking || telecomManager.isInCall) {
                return error(ErrorCodes.INITIATION_FAILED, "Another call is in progress")
            }
        } catch (e: SecurityException) {
            return error(ErrorCodes.PERMISSION_DENIED, "Phone permission is required")
        }

        val callId = nextCallId++
        dialerObserver.begin(callId, ringTimeoutSeconds)
        return try {
            telecomManager.placeCall(Uri.fromParts("tel", phoneNumber, null), Bundle())
            Log.d(TAG, "call $callId placed")
            mapOf("success" to true, "callId" to callId)
        } catch (e: SecurityException) {
            stopMonitoring()
            error(ErrorCodes.PERMISSION_DENIED, "Phone permission is required")
        } catch (e: Exception) {
            stopMonitoring()
            Log.w(TAG, "placeCall failed: ${e.javaClass.simpleName}")
            error(ErrorCodes.INITIATION_FAILED, "The call could not be started")
        }
    }

    /** Stops tracking; an auto-redial call that is still ringing is hung up. */
    fun stopMonitoring() {
        dialerObserver.stop()
    }

    private fun error(code: String, message: String): Map<String, Any> =
        mapOf("success" to false, "code" to code, "message" to message)

    object ErrorCodes {
        const val PERMISSION_DENIED = "CALL_PERMISSION_DENIED"
        const val NO_CELLULAR = "NO_CELLULAR_CAPABILITY"
        const val INITIATION_FAILED = "CALL_INITIATION_FAILED"
        const val NUMBER_INVALID = "PHONE_NUMBER_INVALID"
        const val NOT_DEFAULT_PHONE_APP = "NOT_DEFAULT_PHONE_APP"
    }

    private companion object {
        const val TAG = "AutoRedial"
    }
}
