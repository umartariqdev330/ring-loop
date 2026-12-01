package com.autoredial.app.channel

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import com.autoredial.app.dialer.DefaultDialer
import com.autoredial.app.telephony.AndroidCallManager
import com.autoredial.app.telephony.PhonePermissions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Bridges Flutter and the native telephony layer.
 *
 * Methods: startCall, stopMonitoring, getTelephonyCapabilities,
 * checkPermissions, requestPermissions, openAppSettings,
 * isDefaultDialer, requestDefaultDialer, openDefaultAppsSettings.
 * Events: call lifecycle maps from [AndroidCallManager].
 */
class CallChannelHandler(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(messenger, EVENT_CHANNEL)
    private var eventSink: EventChannel.EventSink? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingDialerResult: MethodChannel.Result? = null
    private val callManager = AndroidCallManager(activity.applicationContext) { event ->
        eventSink?.success(event)
    }

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startCall" -> {
                val number = call.argument<String>("phoneNumber")
                if (number == null || !E164.matches(number)) {
                    result.success(
                        mapOf(
                            "success" to false,
                            "code" to AndroidCallManager.ErrorCodes.NUMBER_INVALID,
                            "message" to "Phone number is invalid",
                        ),
                    )
                } else {
                    val ringTimeout = call.argument<Int>("ringTimeoutSeconds") ?: DEFAULT_RING_TIMEOUT_SECONDS
                    result.success(callManager.startCall(number, ringTimeout))
                }
            }
            "stopMonitoring" -> {
                callManager.stopMonitoring()
                result.success(null)
            }
            "getTelephonyCapabilities" -> result.success(callManager.capabilities().toMap())
            "checkPermissions" -> result.success(
                if (PhonePermissions.allGranted(activity)) GRANTED else DENIED,
            )
            "requestPermissions" -> requestPermissions(result)
            "openAppSettings" -> {
                val intent = Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", activity.packageName, null),
                )
                activity.startActivity(intent)
                result.success(null)
            }
            "isDefaultDialer" -> result.success(DefaultDialer.isHeld(activity))
            "requestDefaultDialer" -> requestDefaultDialer(result)
            "openDefaultAppsSettings" -> {
                activity.startActivity(DefaultDialer.settingsIntent())
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun requestPermissions(result: MethodChannel.Result) {
        if (PhonePermissions.allGranted(activity)) {
            result.success(GRANTED)
            return
        }
        if (pendingPermissionResult != null) {
            result.success(DENIED) // A request is already showing.
            return
        }
        pendingPermissionResult = result
        activity.requestPermissions(
            PhonePermissions.REQUIRED + PhonePermissions.OPTIONAL,
            PERMISSION_REQUEST_CODE,
        )
    }

    private fun requestDefaultDialer(result: MethodChannel.Result) {
        if (DefaultDialer.isHeld(activity)) {
            result.success(true)
            return
        }
        if (pendingDialerResult != null) {
            result.success(false)
            return
        }
        pendingDialerResult = result
        activity.startActivityForResult(DefaultDialer.requestIntent(activity), DIALER_REQUEST_CODE)
    }

    /** Forwarded from the Activity. */
    fun onActivityResult(requestCode: Int) {
        if (requestCode != DIALER_REQUEST_CODE) return
        pendingDialerResult?.success(DefaultDialer.isHeld(activity))
        pendingDialerResult = null
    }

    /** Forwarded from the Activity. */
    fun onRequestPermissionsResult(requestCode: Int) {
        if (requestCode != PERMISSION_REQUEST_CODE) return
        val result = pendingPermissionResult ?: return
        pendingPermissionResult = null

        // After a denial, Android returns false from shouldShowRequestPermissionRationale
        // only when the user chose "Don't ask again" (or policy forbids asking).
        val status = when {
            PhonePermissions.allGranted(activity) -> GRANTED
            PhonePermissions.REQUIRED.any {
                activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED &&
                    !activity.shouldShowRequestPermissionRationale(it)
            } -> PERMANENTLY_DENIED
            else -> DENIED
        }
        result.success(status)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun dispose() {
        callManager.stopMonitoring()
        pendingPermissionResult?.success(DENIED)
        pendingPermissionResult = null
        pendingDialerResult?.success(false)
        pendingDialerResult = null
        eventSink = null
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
    }

    private companion object {
        const val METHOD_CHANNEL = "com.autoredial.app/call"
        const val EVENT_CHANNEL = "com.autoredial.app/call_events"
        const val PERMISSION_REQUEST_CODE = 4107
        const val DIALER_REQUEST_CODE = 4108
        const val DEFAULT_RING_TIMEOUT_SECONDS = 30
        const val GRANTED = "granted"
        const val DENIED = "denied"
        const val PERMANENTLY_DENIED = "permanentlyDenied"

        /** Flutter already normalises numbers; this is a defensive re-check. */
        val E164 = Regex("^\\+[1-9]\\d{7,14}$")
    }
}
