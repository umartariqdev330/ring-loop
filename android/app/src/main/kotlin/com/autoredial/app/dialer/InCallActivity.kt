package com.autoredial.app.dialer

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.telecom.VideoProfile
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.Chronometer
import android.widget.GridLayout
import android.widget.LinearLayout
import android.widget.TextView
import com.autoredial.app.R

/** Call screen for every call while this app is the default Phone app. */
class InCallActivity : Activity(), CallRegistry.Listener {

    private lateinit var status: TextView
    private lateinit var avatar: TextView
    private lateinit var avatarIcon: View
    private lateinit var number: TextView
    private lateinit var timer: Chronometer
    private lateinit var otherCall: TextView
    private lateinit var simChoices: LinearLayout
    private lateinit var keypad: GridLayout
    private lateinit var controls: View
    private lateinit var incomingActions: View
    private lateinit var hangUp: Button
    private lateinit var mute: Button
    private lateinit var speaker: Button
    private lateinit var swap: Button

    private val handler = Handler(Looper.getMainLooper())
    private var proximityLock: PowerManager.WakeLock? = null
    private var timerRunning = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showOverLockScreen()
        setContentView(R.layout.activity_in_call)
        status = findViewById(R.id.status)
        avatar = findViewById(R.id.avatar)
        avatarIcon = findViewById(R.id.avatarIcon)
        number = findViewById(R.id.number)
        timer = findViewById(R.id.timer)
        otherCall = findViewById(R.id.otherCall)
        simChoices = findViewById(R.id.simChoices)
        keypad = findViewById(R.id.keypad)
        controls = findViewById(R.id.controls)
        incomingActions = findViewById(R.id.incomingActions)
        hangUp = findViewById(R.id.hangUp)
        mute = findViewById(R.id.mute)
        speaker = findViewById(R.id.speaker)
        swap = findViewById(R.id.swap)

        findViewById<Button>(R.id.answer).setOnClickListener { answerRinging() }
        findViewById<Button>(R.id.decline).setOnClickListener {
            CallRegistry.primaryCall()?.reject(false, null)
        }
        hangUp.setOnClickListener { CallRegistry.primaryCall()?.disconnect() }
        mute.setOnClickListener { CallRegistry.setMuted(!isMuted()) }
        speaker.setOnClickListener { CallRegistry.setSpeaker(!isSpeakerOn()) }
        swap.setOnClickListener { swapCalls() }
        findViewById<Button>(R.id.keypadToggle).setOnClickListener {
            keypad.visibility = if (keypad.visibility == View.VISIBLE) View.GONE else View.VISIBLE
        }
        buildKeypad()
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    override fun onStart() {
        super.onStart()
        isShowing = true
        CallNotifications.update(this) // No heads-up alert while this screen is open.
        CallRegistry.addListener(this)
        render()
    }

    override fun onStop() {
        isShowing = false
        CallNotifications.update(this)
        CallRegistry.removeListener(this)
        setProximityLock(false)
        super.onStop()
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    override fun onCallsChanged() = render()

    private fun handleIntent(intent: Intent?) {
        if (intent?.getBooleanExtra(EXTRA_ANSWER, false) == true) answerRinging()
    }

    private fun render() {
        val call = CallRegistry.primaryCall()
        if (call == null) {
            finish()
            return
        }
        val state = CallRegistry.stateOf(call)
        status.text = CallDisplay.status(call, state)
        val name = CallDisplay.name(this, call)
        number.text = name
        val initial = name.firstOrNull { it.isLetter() }?.uppercase()
        avatar.text = initial.orEmpty()
        avatarIcon.visibility = visibleIf(initial == null)

        val inCall = state == Call.STATE_DIALING || state == Call.STATE_CONNECTING ||
            state == Call.STATE_ACTIVE || state == Call.STATE_HOLDING
        incomingActions.visibility = visibleIf(state == Call.STATE_RINGING)
        controls.visibility = visibleIf(inCall)
        hangUp.visibility = visibleIf(state != Call.STATE_RINGING && state != Call.STATE_DISCONNECTED)
        if (!inCall) keypad.visibility = View.GONE

        renderSimChoices(call, state)
        renderTimer(call, state)
        renderOtherCall(call)

        mute.text = if (isMuted()) "Muted" else "Mute"
        mute.isActivated = isMuted()
        speaker.isActivated = isSpeakerOn()
        setProximityLock(inCall && !isSpeakerOn())

        if (state == Call.STATE_DISCONNECTED) {
            // Telecom removes the call shortly; close even if it doesn't.
            handler.postDelayed({ if (CallRegistry.primaryCall() == null || isEnded()) finish() }, 1500)
        }
    }

    private fun renderSimChoices(call: Call, state: Int) {
        simChoices.removeAllViews()
        if (state != Call.STATE_SELECT_PHONE_ACCOUNT) {
            simChoices.visibility = View.GONE
            return
        }
        simChoices.visibility = View.VISIBLE
        val telecom = getSystemService(TelecomManager::class.java)
        availableAccounts(call).forEachIndexed { index, handle ->
            val label = telecom.getPhoneAccount(handle)?.label ?: "SIM ${index + 1}"
            val button = Button(this).apply {
                text = label
                setOnClickListener { call.phoneAccountSelected(handle, false) }
            }
            simChoices.addView(button)
        }
    }

    private fun renderTimer(call: Call, state: Int) {
        val active = state == Call.STATE_ACTIVE || state == Call.STATE_HOLDING
        timer.visibility = visibleIf(active)
        if (active && !timerRunning) {
            val connectedFor = System.currentTimeMillis() - call.details.connectTimeMillis
            timer.base = SystemClock.elapsedRealtime() - connectedFor
            timer.start()
            timerRunning = true
        } else if (!active && timerRunning) {
            timer.stop()
            timerRunning = false
        }
    }

    private fun renderOtherCall(primary: Call) {
        val other = CallRegistry.calls().firstOrNull {
            it != primary && CallRegistry.stateOf(it) == Call.STATE_HOLDING
        }
        otherCall.visibility = visibleIf(other != null)
        swap.visibility = visibleIf(other != null && CallRegistry.stateOf(primary) == Call.STATE_ACTIVE)
        if (other != null) otherCall.text = "On hold: ${CallDisplay.name(this, other)}"
    }

    private fun answerRinging() {
        val ringing = CallRegistry.calls().firstOrNull { CallRegistry.stateOf(it) == Call.STATE_RINGING }
        ringing?.answer(VideoProfile.STATE_AUDIO_ONLY)
    }

    private fun swapCalls() {
        val calls = CallRegistry.calls()
        val active = calls.firstOrNull { CallRegistry.stateOf(it) == Call.STATE_ACTIVE } ?: return
        val held = calls.firstOrNull { CallRegistry.stateOf(it) == Call.STATE_HOLDING } ?: return
        active.hold()
        held.unhold()
    }

    private fun buildKeypad() {
        for (digit in "123456789*0#") {
            val button = Button(this).apply {
                text = digit.toString()
                textSize = 24f
                setTextColor(getColor(R.color.call_control_text))
                setBackgroundResource(R.drawable.bg_call_control)
                stateListAnimator = null
                setOnClickListener {
                    val call = CallRegistry.primaryCall() ?: return@setOnClickListener
                    call.playDtmfTone(digit)
                    handler.postDelayed({ call.stopDtmfTone() }, DTMF_TONE_MS)
                }
            }
            keypad.addView(
                button,
                GridLayout.LayoutParams().apply {
                    width = dp(84)
                    height = dp(60)
                    setMargins(dp(6), dp(6), dp(6), dp(6))
                },
            )
        }
    }

    // AVAILABLE_PHONE_ACCOUNTS is deprecated but is still the extra Telecom
    // fills while a call waits for SIM selection.
    @Suppress("DEPRECATION")
    private fun availableAccounts(call: Call): List<PhoneAccountHandle> {
        val extras = call.details.extras ?: return emptyList()
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            extras.getParcelableArrayList(Call.AVAILABLE_PHONE_ACCOUNTS, PhoneAccountHandle::class.java)
        } else {
            extras.getParcelableArrayList(Call.AVAILABLE_PHONE_ACCOUNTS)
        } ?: emptyList()
    }

    private fun isEnded() = CallRegistry.primaryCall()?.let {
        CallRegistry.stateOf(it) == Call.STATE_DISCONNECTED
    } ?: true

    private fun isMuted() = CallRegistry.audioState?.isMuted == true

    private fun isSpeakerOn() = CallRegistry.audioState?.route == CallAudioState.ROUTE_SPEAKER

    /** Turns the screen off when the phone is held to the ear. */
    private fun setProximityLock(enabled: Boolean) {
        val power = getSystemService(PowerManager::class.java)
        if (enabled && proximityLock == null &&
            power.isWakeLockLevelSupported(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK)
        ) {
            proximityLock = power.newWakeLock(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK, "AutoRedial:proximity")
                .also { it.acquire(MAX_CALL_LOCK_MS) }
        } else if (!enabled) {
            proximityLock?.let { if (it.isHeld) it.release(PowerManager.RELEASE_FLAG_WAIT_FOR_NO_PROXIMITY) }
            proximityLock = null
        }
    }

    private fun showOverLockScreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
    }

    private fun visibleIf(visible: Boolean) = if (visible) View.VISIBLE else View.GONE

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    companion object {
        private const val EXTRA_ANSWER = "answer"
        private const val DTMF_TONE_MS = 150L
        private const val MAX_CALL_LOCK_MS = 4 * 60 * 60 * 1000L

        /** True while the call screen is visible (main thread only). */
        var isShowing = false
            private set

        fun intent(context: Context, answer: Boolean = false): Intent =
            Intent(context, InCallActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                .putExtra(EXTRA_ANSWER, answer)
    }
}
