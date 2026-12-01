package com.autoredial.app.dialer

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.telecom.TelecomManager
import android.widget.Button
import android.widget.EditText
import com.autoredial.app.MainActivity
import com.autoredial.app.R

/**
 * Handles ACTION_DIAL (e.g. tapping a number in Contacts) while this app is
 * the default Phone app: shows the number and places the call on request.
 * Calls placed by the default Phone app may include emergency numbers.
 */
class DialActivity : Activity() {

    private lateinit var numberInput: EditText

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_dial)
        numberInput = findViewById(R.id.numberInput)
        numberInput.setText(intent?.data?.schemeSpecificPart.orEmpty())

        findViewById<Button>(R.id.callButton).setOnClickListener { placeCall() }
        findViewById<Button>(R.id.openAutoRedial).setOnClickListener {
            startActivity(Intent(this, MainActivity::class.java))
            finish()
        }
    }

    private fun placeCall() {
        val number = numberInput.text.toString().trim()
        if (number.isEmpty()) return
        if (checkSelfPermission(Manifest.permission.CALL_PHONE) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(arrayOf(Manifest.permission.CALL_PHONE), CALL_PERMISSION_REQUEST)
            return
        }
        getSystemService(TelecomManager::class.java)
            .placeCall(Uri.fromParts("tel", number, null), Bundle())
        finish()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == CALL_PERMISSION_REQUEST &&
            grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
        ) {
            placeCall()
        }
    }

    private companion object {
        const val CALL_PERMISSION_REQUEST = 1
    }
}
