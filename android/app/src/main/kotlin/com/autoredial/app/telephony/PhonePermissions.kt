package com.autoredial.app.telephony

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build

/**
 * Runtime permissions the app needs, and why:
 * - CALL_PHONE: place the call via TelecomManager.placeCall.
 * - READ_PHONE_STATE: check TelecomManager.isInCall and the SIM state.
 *
 * Android grants both automatically while the app is the default Phone app.
 * Call-log access is deliberately not requested (Google Play restricts it).
 *
 * Optional (asked for together, but the app works without them):
 * - READ_CONTACTS: show contact names on the call screen.
 * - POST_NOTIFICATIONS (Android 13+): incoming/ongoing call notifications.
 */
object PhonePermissions {
    val REQUIRED = arrayOf(
        Manifest.permission.CALL_PHONE,
        Manifest.permission.READ_PHONE_STATE,
    )

    val OPTIONAL: Array<String> = buildList {
        add(Manifest.permission.READ_CONTACTS)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            add(Manifest.permission.POST_NOTIFICATIONS)
        }
    }.toTypedArray()

    fun allGranted(context: Context): Boolean =
        REQUIRED.all { context.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
}
