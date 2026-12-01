# RingLoop

An Android app (Flutter + Kotlin) that places an outgoing **cellular** call through the phone's own SIM and keeps redialing until someone answers, the attempt limit is reached, or you press **STOP**.

App ID: `com.autoredial.app`. No VoIP, backend, analytics or internet access. Everything runs on the device.

Publishing to Google Play: see [docs/play/RELEASE.md](docs/play/RELEASE.md).

## The app

- **First-run introduction** (3 screens) ending with setup: make RingLoop the default Phone app (required), phone permissions.
- **Dialer tab:** live status (countdown ring while waiting, pulsing icon while calling), the current session's attempts, the number with quick picks from recent numbers, and a "Calling plan" summary. Until RingLoop is the Phone app, it shows a setup card and a **SET AS PHONE APP** button instead of START.
- **Activity tab:** dashboard (success rate, connected, sessions, calls placed, average calls until answered) and past sessions; tap one for details and "Redial this number".
- **Settings tab:** retry sliders, Default Phone app switch, privacy (remember number, save activity, clear activity, app permissions), help and about.
- **Call screen** (native): answer/decline, end, mute, speaker, keypad, swap held calls, SIM picker, contact names.

## Why it must be the default Phone app

Android tells only the default Phone app whether an outgoing call was really answered (Telecom `ACTIVE` state) and lets it hang up its calls. An ordinary app only gets "a call exists" / "the call ended", and could learn whether it was answered only by reading the call log, which Google Play restricts to default Phone apps anyway. So auto-redial runs only while RingLoop holds the Phone-app role, and the app never requests call-log access.

Turn it ON with the **Default Phone app** switch (Android shows its own confirmation). To turn it OFF, the switch opens Android's **Default apps → Phone app**, where you pick your previous Phone app: Android does not let an app give up the role by itself. Android restarts RingLoop when the role changes, so a running session ends.

## How a session works

1. Validate number, interval (5–300 s), attempts (1–100) and ring timeout (5–120 s). There is no unlimited mode.
2. Check the Phone-app role, permissions, and that the device can place cellular calls with a ready SIM.
3. Place the call with `TelecomManager.placeCall`.
4. Follow Telecom's states:
   - `ACTIVE` → **Call connected. Auto-redial stopped.** (immediately, during the call)
   - still `DIALING` (ringing or a network announcement) after the ring timeout → the app hangs up → **No answer – cut after N s** → countdown → next attempt
   - ended before that → reason from Telecom's `DisconnectCause` (**Busy** only if the network says `BUSY`) → countdown → next attempt
   - not ringing within 60 s (e.g. SIM prompt ignored) → **Call failed** → retry
5. Stop at the attempt limit, on STOP (which also hangs up a still-ringing call), or if the role, permissions or SIM become unavailable.

Every async callback carries a session id and every native event a call id, so events from a stopped session or an old call are ignored. A call that was answered is never hung up by the app.

## Architecture

```
Flutter UI (tabs, onboarding)
   ↓
AutoRedialController        retry engine, session state, countdown
SettingsController / HistoryController / SessionRecorder
   ↓
CallService / AndroidCallService
   ↓  MethodChannel  com.autoredial.app/call
   ↓  EventChannel   com.autoredial.app/call_events
Kotlin
   CallChannelHandler       channel, runtime permissions, Phone-app role request
   AndroidCallManager       checks role/permissions/SIM, placeCall
   DialerCallObserver       follows the call via Telecom states, cuts on ring timeout
   DialerCallTracker        pure-Kotlin state machine (unit tested)
   TelephonyCapabilityChecker
   dialer/
      AutoRedialInCallService  receives every call from Telecom
      CallRegistry             shared list of current calls
      InCallActivity           call screen
      DialActivity             handles "Dial" from Contacts and other apps
      CallNotifications / CallActionReceiver   incoming + ongoing call notification
   ↓
Android Telecom → physical SIM → mobile network
```

```
lib/
├── main.dart          app wiring + Android-only gate
├── theme/app_theme.dart
├── controllers/       auto_redial_controller (retry engine), settings_controller,
│                      history_controller (stats), session_recorder
├── models/            auto_redial_state, call_attempt, call_error, call_state,
│                      retry_policy, session_record
├── services/          call_service, android_call_service, settings_service,
│                      history_service
├── screens/           root_screen (tabs), onboarding_screen, dialer_screen,
│                      activity_screen, session_detail_screen, settings_screen,
│                      setup_flows (permission / Phone-app dialogs)
├── widgets/           status_card, phone_number_card, retry_settings_card,
│                      phone_app_card, attempt_history, session_tile, stat_tile,
│                      brand_mark, card_title
└── utils/             phone_number_utils, format_utils
android/app/src/main/kotlin/com/autoredial/app/
├── MainActivity.kt
├── channel/CallChannelHandler.kt
├── telephony/   AndroidCallManager, DialerCallObserver, DialerCallTracker,
│                TelephonyCapabilityChecker, PhonePermissions
└── dialer/      AutoRedialInCallService, CallRegistry, InCallActivity,
                 DialActivity, CallNotifications, CallActionReceiver,
                 CallDisplay, DefaultDialer
```

### Channel API

| Method | Result |
|---|---|
| `startCall {phoneNumber, ringTimeoutSeconds}` | `{success: true, callId}` or `{success: false, code, message}` |
| `stopMonitoring` | — |
| `getTelephonyCapabilities` | `{canPlaceCalls, message}` |
| `checkPermissions` / `requestPermissions` | `granted` \| `denied` \| `permanentlyDenied` |
| `openAppSettings` | — |
| `isDefaultDialer` / `requestDefaultDialer` | `bool` |
| `openDefaultAppsSettings` | — |

Events: `{callId, state: "dialing"}`, `{callId, state: "active"}`, `{callId, state: "disconnected", reason: "busy"|"noAnswer"|"endedByYou"|"endedByRemote"|"error"|"other"}`, `{callId, state: "failed"}`.

Error codes: `CALL_PERMISSION_DENIED`, `PHONE_NUMBER_INVALID`, `NO_CELLULAR_CAPABILITY`, `CALL_INITIATION_FAILED`, `NOT_DEFAULT_PHONE_APP`, `CALL_STATE_UNAVAILABLE`, `PLATFORM_NOT_SUPPORTED`, `SESSION_ALREADY_RUNNING`, `SESSION_NOT_RUNNING`, `UNKNOWN_ERROR`.

## Requirements

- Flutter 3.41+ / Dart 3.11+
- Android SDK: compileSdk 36, targetSdk 36, minSdk 24 (Flutter defaults)
- AGP 8.11.1, Gradle 8.14, Kotlin 2.2.20, JDK 17+ (Android Studio's bundled JBR works)
- A **physical Android phone with a working SIM** for real calls

## Build and run

```bash
flutter pub get
flutter run                         # phone connected over USB (USB debugging on)
flutter build apk --release         # direct install
flutter build appbundle --release   # Google Play (needs android/key.properties, see docs/play/RELEASE.md)
```

## Permissions

| Permission | Why |
|---|---|
| Default Phone app role | Know whether calls were answered, hang up unanswered calls, handle all calls |
| `CALL_PHONE` | Place the call (granted with the role) |
| `READ_PHONE_STATE` | Check whether a call is in progress and the SIM state (granted with the role) |
| `READ_CONTACTS` (optional) | Contact names on the call screen |
| `POST_NOTIFICATIONS` (optional, Android 13+) | Incoming / ongoing call notifications |
| `USE_FULL_SCREEN_INTENT`, `WAKE_LOCK` (install-time) | Incoming-call screen over the lock screen; screen off near the ear |

No call-log, SMS or internet permission.

## Limitations

- **"Busy"** is shown only when the network reports it. Many networks play the busy announcement while the call is still ringing and never send `BUSY`; those attempts show **No answer – cut after N s**, which is still correct: nobody answered.
- If a network *answers* the call itself to play an announcement, Telecom reports `ACTIVE` and the app stops as if someone answered. (On the Infinix NOTE 7 / Pakistani network test, busy announcements were played without answering.)
- The call screen is minimal: no call history, contacts list, conference merge, video, RTT or Bluetooth device picker. Telecom still writes the call log and plays the ringtone.
- Dual-SIM phones set to "Ask every time" show SIM buttons on every attempt; set a default calling SIM for unattended retries.
- No foreground service: if Android closes the app (memory, battery saving), the session simply ends and never restarts by itself.
- Android only; iOS shows an "unsupported" message.

## Phone number formats

| Input | Result |
|---|---|
| `03001234567` | `+923001234567` |
| `923001234567` | `+923001234567` |
| `+923001234567` / `00923001234567` | `+923001234567` |
| Any valid E.164 (`+44…`) | unchanged |

Ambiguous input (e.g. `3001234567`, short codes, letters) is rejected rather than guessed.

## Testing

```bash
flutter analyze
flutter test                                   # Dart unit + widget tests
cd android && ./gradlew :app:testDebugUnitTest # Kotlin unit tests (set JAVA_HOME)
```

Covered: number normalization; retry-policy bounds; answered → stop (no further attempts); max attempts; STOP during countdown and during a call; stale events after STOP and from a previous session; duplicate START; refusing to start without the Phone-app role; busy / no-answer labels; permission revoked mid-session; session history, stats and recording; onboarding and tab navigation; native call tracker (answer, ring-timeout cut, disconnect causes, stale timeouts).

The emulator validates the wiring and UI, but its modem ends outgoing calls itself and cannot answer them. **Real cellular behavior must be tested on a physical phone with a real SIM**, calling a number whose owner knows test calls are coming:

1. They answer → "Call connected. Auto-redial stopped."; no further calls.
2. They don't answer / line is busy → call is cut after the set time, countdown, next attempt.
3. Never answered with max attempts 3 → stops with "Maximum attempts reached".
4. STOP during countdown or while ringing → no further call; ringing call is hung up.
5. RingLoop not the Phone app → setup card, no calls.
6. Airplane mode / no SIM → clear error, no retry loop.
7. Incoming call while RingLoop is the Phone app → its call screen; answer/decline/end work.

## Troubleshooting

- **"Setup needed":** set RingLoop as the default Phone app (Settings tab → Default Phone app, or Android Settings → Apps → Default apps → Phone app).
- **No SIM / "No ready SIM card was found":** insert a working SIM, unlock it (PIN), and make sure it has service.
- **Call cannot be started:** check SIM, mobile signal, airplane mode, and that no other call is active.
- **"Busy" never shows:** expected on many networks; see Limitations.
- **Retries stopped in the background:** Android closed the app. Keep it open, or exempt it from battery optimisation.

## Privacy

- Local only: no account, analytics, crash reporting, cloud or internet permission.
- The number is stored only if *Remember last number* is on (off by default).
- Finished sessions (number, times, attempt results) are kept on the phone for the Activity tab, up to 200. Turn off **Save activity** to stop saving; **Clear activity** deletes them.
- Logs redact numbers (`+92300******7`); the native layer never logs numbers.
- Public policy text: [docs/play/privacy-policy.md](docs/play/privacy-policy.md).
