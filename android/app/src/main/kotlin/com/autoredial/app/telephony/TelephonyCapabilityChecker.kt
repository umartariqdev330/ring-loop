package com.autoredial.app.telephony

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.TelephonyManager

data class TelephonyCapability(val canPlaceCalls: Boolean, val message: String? = null) {
    fun toMap(): Map<String, Any?> = mapOf("canPlaceCalls" to canPlaceCalls, "message" to message)
}

/** Checks, with documented APIs only, whether this device can place cellular calls now. */
class TelephonyCapabilityChecker(private val context: Context) {

    fun check(): TelephonyCapability {
        val telephonyManager = context.getSystemService(TelephonyManager::class.java)
        if (telephonyManager == null || !supportsCalling(telephonyManager)) {
            return TelephonyCapability(false, "This device does not support cellular phone calls.")
        }
        if (!hasReadySim(telephonyManager)) {
            return TelephonyCapability(
                false,
                "No ready SIM card was found. Insert a SIM card and make sure it is unlocked.",
            )
        }
        return TelephonyCapability(true)
    }

    private fun supportsCalling(telephonyManager: TelephonyManager): Boolean {
        val packageManager = context.packageManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY_CALLING)
        } else {
            @Suppress("DEPRECATION")
            packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY) &&
                telephonyManager.isVoiceCapable
        }
    }

    /** True if any SIM slot reports READY (covers dual-SIM devices). */
    private fun hasReadySim(telephonyManager: TelephonyManager): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return telephonyManager.simState == TelephonyManager.SIM_STATE_READY
        }
        val slotCount = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            telephonyManager.activeModemCount
        } else {
            @Suppress("DEPRECATION")
            telephonyManager.phoneCount
        }
        return (0 until slotCount).any {
            telephonyManager.getSimState(it) == TelephonyManager.SIM_STATE_READY
        }
    }
}
