package com.autoredial.app.dialer

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.ContactsContract
import android.telecom.Call
import android.telecom.TelecomManager

/** Text shown for a call on the call screen and in notifications. */
object CallDisplay {
    private val contactNames = mutableMapOf<String, String?>()

    fun number(call: Call): String {
        val details = call.details
        if (details.handlePresentation != TelecomManager.PRESENTATION_ALLOWED) return "Private number"
        return details.handle?.schemeSpecificPart ?: "Unknown"
    }

    /** Contact name if Contacts permission is granted and the number is saved. */
    fun name(context: Context, call: Call): String {
        val number = number(call)
        if (!number.any { it.isDigit() }) return number
        return contactNames.getOrPut(number) { lookUpContact(context, number) } ?: number
    }

    fun status(call: Call, state: Int): String = when (state) {
        Call.STATE_RINGING -> "Incoming call"
        Call.STATE_SELECT_PHONE_ACCOUNT -> "Choose SIM"
        Call.STATE_CONNECTING -> "Connecting…"
        Call.STATE_DIALING -> "Calling…"
        Call.STATE_ACTIVE -> "On call"
        Call.STATE_HOLDING -> "On hold"
        Call.STATE_DISCONNECTING -> "Ending…"
        Call.STATE_DISCONNECTED ->
            if (call.details.disconnectCause?.code == android.telecom.DisconnectCause.BUSY) "Busy" else "Call ended"
        else -> "Call"
    }

    private fun lookUpContact(context: Context, number: String): String? {
        if (context.checkSelfPermission(Manifest.permission.READ_CONTACTS) != PackageManager.PERMISSION_GRANTED) {
            return null
        }
        val uri = Uri.withAppendedPath(ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(number))
        return try {
            context.contentResolver.query(
                uri, arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME), null, null, null,
            )?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (e: SecurityException) {
            null
        }
    }
}
