<div align="center">

# 📞 RINGLOOP
### An Automatic Cellular Redialer for Android

Enter a number, press **Start**, and RingLoop dials it over your phone's own SIM — cutting
unanswered rings on your schedule, counting down between retries, tracking every session on-device,
and stopping the instant someone picks up.

![Flutter](https://img.shields.io/badge/Flutter_3.41+-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart_3.11+-0175C2?logo=dart&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin_2.2-7F52FF?logo=kotlin&logoColor=white)
![Android](https://img.shields.io/badge/Android_SDK_24--36-3DDC84?logo=android&logoColor=black)
![Material 3](https://img.shields.io/badge/Material_3-00897B?logo=materialdesign&logoColor=white)
![Telecom](https://img.shields.io/badge/Android_Telecom-InCallService-004D40)
![Offline Only](https://img.shields.io/badge/Offline_Only-No_Internet_Permission-26A69A)

**Android Default Phone App** · App ID `com.autoredial.app` · No VoIP, no backend, no analytics,
no call-log access — everything stays on the phone.

</div>

---

## 📋 Table of Contents

- [About the Project](#-about-the-project)
- [Try It in 60 Seconds](#-try-it-in-60-seconds)
- [Features](#-features)
- [System Architecture](#-system-architecture)
- [Design Decisions](#-design-decisions)
- [What Works and What Has Limits](#-what-works-and-what-has-limits)
- [Tech Stack](#-tech-stack)
- [Project Structure](#-project-structure)
- [Getting Started](#-getting-started)
- [Platform Channel Reference](#-platform-channel-reference)
- [Release and Google Play](#-release-and-google-play)
- [Notes](#%EF%B8%8F-notes)

---

## 📖 About the Project

You try to reach a busy office, a helpline, or someone whose line is engaged. Every attempt is the
same loop: dial, listen to thirty seconds of ringing or a carrier announcement, hang up, wait, and
dial again.

**RingLoop** closes that loop end to end:

1. It places real **outgoing cellular calls** through your phone's physical SIM via Android's
   `TelecomManager.placeCall` — no VoIP tricks and no internet connection.
2. Because it holds Android's **default Phone app** role, Telecom tells it the exact moment a call
   transitions to `ACTIVE`, so it stops immediately when someone answers and never redials a
   connected call.
3. If the line stays in `DIALING` past your ring timeout — ringing out or playing a carrier
   announcement — RingLoop **hangs up automatically**, logs the reason, counts down, and places the
   next attempt.
4. Every completed session is saved **locally on the device** with per-attempt results, dashboard
   stats, and one-tap redial.

Everything runs through Android's real Telecom stack from `InCallService` to the native call screen
— no mocked dialer, no `READ_CALL_LOG` workaround, and zero network traffic.

---

## ⚡ Try It in 60 Seconds

| Step | What to do |
|:-:|---|
| **1** | Install RingLoop on a **physical Android phone with an active SIM** (`flutter run`). |
| **2** | Complete the 3-screen introduction and tap **Set as Phone app** — Android shows its own role confirmation dialog. |
| **3** | Grant phone permissions (and optionally Contacts and Notifications for caller names and call alerts). |
| **4** | Open the **Dialer** tab, enter a number you have permission to test-call (e.g. `03001234567` or `+44…`), and review your calling plan. |
| **5** | Press **START**. The status card switches to a pulsing icon while dialing, and the native call screen takes over. |
| **6** | Let it ring unanswered — RingLoop cuts the call at your ring timeout, shows a live countdown ring, and redials automatically. |
| **7** | Have the other phone answer — RingLoop immediately reports **Call connected. Auto-redial stopped.** and ends the loop. |
| **8** | Open the **Activity** tab to inspect session stats, attempt-by-attempt outcomes, or tap **Redial this number**. |

Want to verify the logic without placing cellular calls? `flutter test` and
`./gradlew :app:testDebugUnitTest` exercise the Dart retry engine, UI flows, and pure-Kotlin call
tracker deterministically.

---

## ✨ Features

### 📞 Auto-Redial
- **Real cellular calling** through the device's physical SIM using `TelecomManager.placeCall`
- **Instant stop on answer** — watches Telecom's `ACTIVE` state and never hangs up or redials an
  answered call
- **Configurable auto-cut** — hangs up calls still in `DIALING` after your chosen ring timeout
  (5–120 s) so carrier announcements do not burn through a session
- **Live session feedback** — countdown ring while waiting between retries, pulsing indicator while
  calling, and a live attempt log on the Dialer tab
- **Bounded calling plans** — configure wait time (5–300 s), max attempts (1–100), and ring timeout
  (5–120 s), or press **STOP** at any time to cancel and hang up a still-ringing call

### 📱 Native Call Screen
- **Complete default Phone app experience** built in Kotlin (`InCallActivity` + `AutoRedialInCallService`)
- **Full in-call controls** — answer/decline over the lock screen, end call, mute, speaker, DTMF
  keypad, hold & swap between calls, and proximity screen-off
- **Dual-SIM support** — inline SIM chooser when Android requests a phone account
- **Contact names & notifications** — optional contact lookup on the call screen plus incoming and
  ongoing call notifications (`CallNotifications` / `CallActionReceiver`)
- **`DIAL` intent handling** — `DialActivity` accepts numbers tapped from Contacts and other apps

### 📊 Activity and Privacy
- **Activity dashboard** — success rate, connected count, total sessions, calls placed, and average
  calls until answered
- **Session detail & quick picks** — inspect every attempt in a past session, tap **Redial this
  number**, or pick from recent numbers on the Dialer tab
- **Private by design** — no account, no ads, no analytics, no internet permission, and no call-log
  or SMS access; logs redact numbers (`+92300******7`) and history can be paused or cleared in one tap

---

## 🏗 System Architecture

```mermaid
flowchart LR
    subgraph Flutter["📱 Flutter UI & State"]
        UI["Screens & Widgets<br/>Dialer · Activity · Settings"]
        CTRL["AutoRedialController<br/>Retry Engine + Countdown"]
        STORE[("SharedPreferences<br/>Settings + 200 Sessions")]
    end

    subgraph Bridge["🔌 Platform Channels"]
        MC["MethodChannel<br/>com.autoredial.app/call"]
        EC["EventChannel<br/>com.autoredial.app/call_events"]
    end

    subgraph Kotlin["⚙️ Native Android (Kotlin)"]
        CH["CallChannelHandler<br/>Permissions + Role"]
        CM["AndroidCallManager<br/>SIM + Capability Checks"]
        OBS["DialerCallObserver<br/>+ DialerCallTracker"]
        ICS["AutoRedialInCallService<br/>CallRegistry + InCallActivity"]
    end

    subgraph OS["📡 Android Telecom"]
        TM["TelecomManager<br/>placeCall"]
        SIM[("Physical SIM<br/>Mobile Network")]
    end

    UI <--> CTRL
    UI <--> STORE
    CTRL -- commands --> MC --> CH --> CM --> TM --> SIM
    SIM <--> ICS
    ICS -- call states --> OBS -- lifecycle events --> EC --> CTRL
```

**The call lifecycle**

```
number + policy → role / permission / SIM checks → TelecomManager.placeCall
      → DIALING (start ring timeout) → ACTIVE (stop immediately)
                                     | DISCONNECTED (reason → countdown → next attempt)
```

Every async callback in Dart captures the monotonic `_sessionId` it was created for, and every
native event carries the `callId` returned by `startCall`. Stale timers, late Telecom callbacks, or
events from a stopped session are dropped cleanly instead of leaking into a new run — and once a
call reaches `ACTIVE`, RingLoop stops tracking and never disconnects it.

---

## 🎨 Design Decisions

> Android's telephony restrictions were treated as **constraints to design cleanly around**, not
> rules to hack past. Every architectural choice below follows directly from how Telecom works.

### Why it must be the default Phone app
Android tells **only** the default Phone app whether an outgoing call was genuinely answered
(Telecom's `ACTIVE` state) and allows it to disconnect an unanswered call. An ordinary app only
hears "a call exists" / "the call ended" — the only workaround is reading the call log after the
fact, which Google Play restricts to default Phone apps anyway. Holding the Phone-app role lets
RingLoop know the real call state live, cut ringing calls cleanly, and avoid requesting
`READ_CALL_LOG` altogether.

### Pure-Kotlin state machine outside Android APIs
`DialerCallTracker` contains the call-lifecycle transitions (`CONNECTING → DIALING → ACTIVE |
DISCONNECTED`), ring-timeout cut logic, start-timeout failure, and disconnect-cause mapping with
**zero Android framework imports**. `DialerCallObserver` is a thin adapter around `CallRegistry`
and `Handler`. That separation lets every edge case — answered calls, auto-cuts, stale timeouts,
disconnect reasons — run as fast JVM unit tests under JUnit 4.

### Session IDs and call IDs prevent race conditions
A redial loop juggles async channel calls, 1-second countdown timers, and OS-driven Telecom events
that can arrive out of order or after the user hits **STOP**. Incrementing `_sessionId` whenever a
session starts or ends, and tagging every native call with a unique `callId`, guarantees that late
events or duplicate **START** taps can never corrupt an active session.

### Conservative bounds instead of an unlimited mode
`RetryPolicy` enforces hard bounds: wait interval **5–300 s** (default 20 s), max attempts
**1–100** (default 20), and ring timeout **5–120 s** (default 30 s). There is intentionally no
"unlimited" or zero-second spam mode — redialing should be controlled, predictable, and safe.

### Strict number normalisation, never guessing
`normalizePhoneNumber` converts clear formats (such as Pakistani national mobile `03001234567`,
no-plus `923001234567`, `00`-prefixed international numbers, and standard E.164 `+44…`) into
canonical E.164, and `CallChannelHandler` defensively re-validates E.164 on the native side.
Ambiguous input like `3001234567`, short codes, or letters is rejected rather than silently
misdialed.

### Zero internet permission and on-device privacy
RingLoop declares no `INTERNET` permission, no `READ_CALL_LOG`, and no `READ_SMS`. *Remember last
number* is **off by default**, activity history is capped at 200 local sessions with a toggle and
one-tap clear, and debug logs redact phone numbers (`+92300******7`). The native Kotlin layer never
logs phone numbers at all.

### What I deliberately left out

| Cut | Why |
|---|---|
| **Call-log and SMS permissions** | Restricted by Google Play and unnecessary once the app observes Telecom `ACTIVE` state directly through `InCallService`. |
| **Foreground service for background retries** | Keeps the app simple and predictable: if Android reclaims the process under memory or battery pressure, the session ends cleanly rather than silently placing calls in the background. |
| **Unlimited retry mode** | Prevents accidental runaway dialing; 100 attempts with bounded intervals covers real use without turning into a nuisance tool. |
| **Full dialer bloat (call log, contacts directory, video, RTT, conference merge, Bluetooth picker)** | RingLoop is a focused auto-redialer that fulfills the default Phone app role cleanly; Telecom still writes the system call log and plays the system ringtone. |
| **iOS cellular calling** | iOS does not allow third-party apps to replace the system dialer or observe/disconnect cellular calls; non-Android platforms show an explicit unsupported screen. |

---

## 🔍 What Works and What Has Limits

No feature is hidden behind optimistic labels — every boundary imposed by Android or cellular
networks is surfaced honestly.

| Layer | Status |
|---|---|
| **Outgoing cellular calls** | ✅ **Real.** Placed through `TelecomManager.placeCall` over the device's physical SIM. |
| **Answer detection** | ✅ **Real.** Uses Telecom `ACTIVE` state from `InCallService`; stops immediately when answered. |
| **Auto-cut on ring timeout** | ✅ **Real.** Cuts calls still in `DIALING` after your configured timeout and logs **No answer – cut after N s**. |
| **Native call screen & incoming calls** | ✅ **Real.** Full-screen `InCallActivity` over lock screen, answer/decline, mute, speaker, DTMF keypad, hold/swap, dual-SIM picker, `DIAL` intent. |
| **Session history & stats** | ✅ **Real.** Saved on-device via `SharedPreferences` (up to 200 sessions), with instant clear and opt-out. |
| **"Busy" status label** | ⚠️ **Network-dependent.** Shown only when the carrier sends `DisconnectCause.BUSY`. Many carriers play a busy announcement while still `DIALING`, in which case RingLoop cuts on ring timeout (**No answer – cut after N s**) — still accurate because nobody answered. |
| **Carrier announcements that answer** | ⚠️ **Telecom-bound.** If a network actually *answers* the call to play an audio message, Telecom reports `ACTIVE` and RingLoop stops safely. (On Infinix NOTE 7 / Pakistani network testing, busy announcements played without answering.) |
| **Dual-SIM "Ask every time"** | ⚠️ **System prompt per attempt.** Android asks which SIM to use on each call unless you set a default calling SIM for unattended retries. |
| **Role handoff restarts** | ⚠️ **Android behavior.** Turning the Default Phone app role off opens Android's **Default apps → Phone app** (an app cannot surrender the role itself), and Android restarts RingLoop on role change, ending any running session. |
| **Background foreground service** | ❌ **Not built.** If Android closes the app for memory or battery saving, the session ends and never restarts by itself. |
| **iOS support** | ❌ **Not built.** Android only; iOS displays an unsupported message. |

### Emulator vs. physical phone

The Android emulator validates platform-channel wiring, onboarding, UI flows, and history — but its
virtual modem terminates outgoing calls itself and cannot genuinely answer them. **Real cellular
behavior must be verified on a physical phone with a working SIM**, calling a number whose owner
expects test calls:

1. **They answer** → *"Call connected. Auto-redial stopped."* — no further calls.
2. **Unanswered / busy line** → cut after the ring timeout, countdown ring, next attempt.
3. **Never answered (max attempts = 3)** → stops cleanly with *"Maximum attempts reached."*
4. **STOP during countdown or while ringing** → no further calls; ringing call is hung up.
5. **Not the default Phone app** → setup card shown, no calls placed.
6. **Airplane mode / no SIM** → clear error message, no retry loop.
7. **Incoming call while default Phone app** → RingLoop's call screen appears; answer, decline, and end work.

---

## 🛠 Tech Stack

| Layer | Technologies | Why |
|---|---|---|
| **App UI** | Flutter 3.41+, Dart 3.11+, Material 3 | Single teal design system (`Brand.seed = #00897B`) across onboarding, Dialer, Activity, and Settings |
| **State management** | `ChangeNotifier` controllers | Lightweight, zero external state-management dependencies, straightforward to test with `fake_async` |
| **Local storage** | `shared_preferences` (`^2.5.3`) | Persists retry settings, privacy flags, and up to 200 JSON-serialized sessions strictly on-device |
| **Platform bridge** | `MethodChannel` + `EventChannel` | Explicit, typed boundary between Flutter retry logic and Android Telecom without third-party telephony plugins |
| **Native telephony** | Kotlin 2.2.20, Android `TelecomManager`, `InCallService`, `RoleManager` | Direct access to real call states (`DIALING`, `ACTIVE`, `DISCONNECTED`), disconnect causes, and native call UI |
| **Native call screen** | Android XML Views (`InCallActivity`, `DialActivity`) | Instant cold-start over the lock screen without waiting for the Flutter engine |
| **Testing** | `flutter_test`, `fake_async`, JUnit 4.13.2 | Deterministic timer tests in Dart + fast JVM tests for the pure-Kotlin `DialerCallTracker` |
| **Build toolchain** | AGP 8.11.1, Gradle 8.14, JDK 17+, Android SDK 24–36 | Matches current Flutter defaults with optional upload-key signing via `android/key.properties` |

### Data and permissions model

Everything lives in the app's private on-device storage — no database server, no remote sync, no
telemetry.

```
SharedPreferences (on-device only)
 ├── retry_interval_seconds / max_attempts / ring_timeout_seconds
 ├── remember_number / last_number   (off by default)
 ├── save_history / onboarding_done
 └── session_history_v1              (JSON list, capped at 200 sessions)
```

| Permission | Why |
|---|---|
| **Default Phone app role** | Know whether calls were answered (`ACTIVE`), hang up unanswered calls, and handle all calls |
| `CALL_PHONE` | Place outgoing calls via `TelecomManager` (granted with the Phone-app role) |
| `READ_PHONE_STATE` | Check active call state and SIM readiness (granted with the Phone-app role) |
| `READ_CONTACTS` *(optional)* | Display contact names on the native call screen (never copied or stored) |
| `POST_NOTIFICATIONS` *(optional, Android 13+)* | Show incoming and ongoing call notifications |
| `USE_FULL_SCREEN_INTENT`, `WAKE_LOCK` *(install-time)* | Incoming-call screen over the lock screen and proximity screen-off near the ear |

No `READ_CALL_LOG`, no `READ_SMS`, and no `INTERNET` permission.

---

## 📁 Project Structure

```
RingLoop/
├── lib/
│   ├── main.dart                     App wiring + Android-only platform gate
│   ├── app_info.dart                 App display name constant
│   ├── theme/app_theme.dart          Material 3 teal brand palette & component themes
│   ├── controllers/
│   │   ├── auto_redial_controller.dart  Retry engine, session IDs, countdown timer
│   │   ├── settings_controller.dart     Retry policy & privacy preferences state
│   │   ├── history_controller.dart      Session list, recent numbers, dashboard stats
│   │   └── session_recorder.dart        Records finished sessions into history
│   ├── models/                       auto_redial_state, call_attempt, call_error,
│   │                                 call_state, retry_policy, session_record
│   ├── services/
│   │   ├── call_service.dart            Abstract telephony interface
│   │   ├── android_call_service.dart    MethodChannel + EventChannel client
│   │   ├── settings_service.dart        SharedPreferences wrapper for settings
│   │   └── history_service.dart         On-device JSON persistence (max 200 sessions)
│   ├── screens/                      root_screen, onboarding_screen, dialer_screen,
│   │                                 activity_screen, session_detail_screen,
│   │                                 settings_screen, setup_flows
│   ├── widgets/                      status_card, phone_number_card, retry_settings_card,
│   │                                 phone_app_card, attempt_history, session_tile,
│   │                                 stat_tile, brand_mark, card_title
│   └── utils/                        phone_number_utils (E.164 + redaction), format_utils
│
├── android/app/src/main/kotlin/com/autoredial/app/
│   ├── MainActivity.kt               FlutterEngine wiring + permission/role result forwarding
│   ├── channel/
│   │   └── CallChannelHandler.kt     MethodChannel & EventChannel bridge + defensive E.164 check
│   ├── telephony/
│   │   ├── AndroidCallManager.kt     Role/permission/SIM checks + TelecomManager.placeCall
│   │   ├── DialerCallObserver.kt     Follows CallRegistry states + ring/start timeouts
│   │   ├── DialerCallTracker.kt      Pure-Kotlin state machine (JVM unit-tested)
│   │   ├── TelephonyCapabilityChecker.kt  Hardware & SIM readiness checks
│   │   └── PhonePermissions.kt       Required vs. optional runtime permissions
│   └── dialer/
│       ├── AutoRedialInCallService.kt  Receives all Telecom calls when default Phone app
│       ├── CallRegistry.kt           Shared list of live calls & audio-state helpers
│       ├── InCallActivity.kt         Native call screen (answer/decline, keypad, hold/swap, SIM)
│       ├── DialActivity.kt           Handles ACTION_DIAL intents from Contacts & other apps
│       ├── CallNotifications.kt      Incoming & ongoing call notifications
│       ├── CallActionReceiver.kt     Notification action buttons (answer/decline/hang up)
│       ├── CallDisplay.kt            Contact lookup & caller label formatting
│       └── DefaultDialer.kt          RoleManager / TelecomManager default-dialer helpers
│
├── test/                             Dart unit & widget tests (fake_call_service, fake_async)
├── android/app/src/test/             JUnit 4 tests for DialerCallTracker
├── docs/play/
│   ├── RELEASE.md                    Upload keystore, AAB build & Play Console checklist
│   ├── listing.md                    Store listing, Data safety & permission declarations
│   ├── privacy-policy.md             Public privacy policy text
│   └── graphics/                     Icon, feature graphic & store screenshots
└── pubspec.yaml
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter 3.41+ / Dart 3.11+
- Android SDK (`compileSdk 36`, `targetSdk 36`, `minSdk 24`)
- JDK 17+ (Android Studio's bundled JBR works)
- A **physical Android phone with a working SIM** (USB debugging enabled) for real cellular calls

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Run on a connected Android phone

```bash
flutter run
```

### 3. Build release artifacts

```bash
flutter build apk --release         # Direct install
flutter build appbundle --release   # Google Play upload (requires android/key.properties)
```

> **Signing note:** Without `android/key.properties`, release builds fall back to the debug key so
> local release builds still succeed. Google Play rejects debug-signed bundles — see
> [docs/play/RELEASE.md](docs/play/RELEASE.md) to configure your upload key.

### 4. Run tests and static analysis

```bash
flutter analyze
flutter test                                    # Dart unit + widget tests
cd android && ./gradlew :app:testDebugUnitTest  # Pure-Kotlin call tracker tests (requires JAVA_HOME)
```

Test coverage includes number normalization, retry-policy bounds, answered → immediate stop, max
attempts, STOP during countdown and during a ringing call, stale events after STOP and from prior
sessions, duplicate START protection, refusing to start without the Phone-app role, busy /
no-answer labels, mid-session permission revocation, session history & dashboard stats, onboarding
and tab navigation, and the native `DialerCallTracker` state machine.

---

## 📡 Platform Channel Reference

<details>
<summary><b>MethodChannel — <code>com.autoredial.app/call</code></b></summary>

| Method | Arguments | Result |
|---|---|---|
| `startCall` | `{phoneNumber, ringTimeoutSeconds}` | `{success: true, callId}` or `{success: false, code, message}` |
| `stopMonitoring` | — | `null` (also hangs up a still-ringing tracked call) |
| `getTelephonyCapabilities` | — | `{canPlaceCalls, message}` |
| `checkPermissions` | — | `"granted"` \| `"denied"` |
| `requestPermissions` | — | `"granted"` \| `"denied"` \| `"permanentlyDenied"` |
| `openAppSettings` | — | `null` |
| `isDefaultDialer` | — | `bool` |
| `requestDefaultDialer` | — | `bool` |
| `openDefaultAppsSettings` | — | `null` |

### `startCall`

Places one outgoing cellular call and begins observing it through `DialerCallObserver`.

**Success response**
```json
{ "success": true, "callId": 4 }
```

**Failure response**
```json
{
  "success": false,
  "code": "NOT_DEFAULT_PHONE_APP",
  "message": "Set RingLoop as the default Phone app"
}
```

</details>

<details>
<summary><b>EventChannel — <code>com.autoredial.app/call_events</code></b></summary>

Every event carries the `callId` returned by `startCall`.

| Event payload | Meaning |
|---|---|
| `{"callId": 4, "state": "dialing"}` | Call is ringing (or playing a pre-answer carrier announcement); ring timeout is active |
| `{"callId": 4, "state": "active"}` | The other side answered; RingLoop stops tracking and ends the retry loop |
| `{"callId": 4, "state": "disconnected", "outcome": "notConnected", "reason": "..."}` | Unanswered call ended or was cut by the ring timeout |
| `{"callId": 4, "state": "failed"}` | Call never reached `DIALING` within 60 s (e.g. SIM chooser ignored) |

**Disconnect reasons (`reason`):** `busy`, `noAnswer`, `endedByYou`, `endedByRemote`, `error`, `other`.

</details>

<details>
<summary><b>Error codes</b></summary>

Native failures map to structured `CallErrorCode` values so the UI never displays raw platform
exceptions:

| Code | When |
|---|---|
| `NOT_DEFAULT_PHONE_APP` | RingLoop does not currently hold the default Phone app role |
| `CALL_PERMISSION_DENIED` | `CALL_PHONE` or `READ_PHONE_STATE` missing or revoked |
| `PHONE_NUMBER_INVALID` | Number failed normalization or E.164 validation |
| `NO_CELLULAR_CAPABILITY` | Device lacks telephony hardware or has no ready SIM |
| `CALL_INITIATION_FAILED` | Another call is already active or `placeCall` threw |
| `CALL_STATE_UNAVAILABLE` | Call state could not be observed |
| `PLATFORM_NOT_SUPPORTED` | Running on a non-Android platform |
| `SESSION_ALREADY_RUNNING` | `start()` called while a session is active |
| `SESSION_NOT_RUNNING` | Session ended before an async setup step completed |
| `UNKNOWN_ERROR` | Policy out of range or unexpected failure |

</details>

<details>
<summary><b>Phone number formats</b></summary>

| Input | Normalized E.164 |
|---|---|
| `03001234567` | `+923001234567` |
| `923001234567` | `+923001234567` |
| `+923001234567` / `00923001234567` | `+923001234567` |
| Any valid E.164 (`+441234567890`, etc.) | unchanged |

Ambiguous input (e.g. `3001234567`, short codes, letters) is rejected rather than guessed.

</details>

---

## 🚢 Release and Google Play

Everything needed to ship RingLoop is tracked under [`docs/play/`](docs/play/):

| Asset | File | Notes |
|---|---|---|
| **Release checklist** | [`docs/play/RELEASE.md`](docs/play/RELEASE.md) | Creating the upload keystore (`android/key.properties`), building `app-release.aab`, and closed-testing steps (12 testers / 14 days for new personal accounts) |
| **Store listing & declarations** | [`docs/play/listing.md`](docs/play/listing.md) | Play Console copy, Data safety answers, content rating, and Default Phone handler / `USE_FULL_SCREEN_INTENT` declarations |
| **Privacy policy** | [`docs/play/privacy-policy.md`](docs/play/privacy-policy.md) | Ready to host on GitHub Pages or any static URL |
| **Store graphics** | [`docs/play/graphics/`](docs/play/graphics/) | 512×512 icon, 1024×500 feature graphic, and 5 phone screenshots (1080×1920) |

> **Review note:** Google Play reviewers verify that RingLoop genuinely works as a default Phone app
> (incoming calls, outgoing calls, `DIAL` intent) and does not request Call Log or SMS permissions.
> Be aware that reviewers can occasionally ask for built-in call history or contacts screens inside
> a default Phone app.

---

## ⚠️ Notes

### Troubleshooting

- **"Setup needed":** Set RingLoop as the default Phone app (**Settings → Default Phone app**, or
  Android **Settings → Apps → Default apps → Phone app**).
- **"No ready SIM card was found":** Insert an active SIM, unlock its PIN, and verify mobile service
  (airplane mode off).
- **Call cannot be started:** Check SIM readiness, signal, airplane mode, and that no other call is
  currently active.
- **"Busy" never appears:** Expected on carriers that play a busy announcement without sending
  `DisconnectCause.BUSY`; the call is still cut cleanly at your ring timeout.
- **Retries stopped in the background:** Android closed the app to save memory or battery. Keep
  RingLoop open during a session, or exempt it from battery optimisation.

### Where I would go next

1. **Optional foreground service** — let long retry sessions survive backgrounding with an
   explicit ongoing notification and one-tap **STOP**, rather than ending if Android reclaims the
   app.
2. **Audio-route picker on the call screen** — add Bluetooth headset / earpiece switching alongside
   speaker and mute.
3. **Lightweight contacts & recents view inside the dialer** — makes RingLoop more comfortable as a
   daily default Phone app and reduces Google Play default-handler review risk.
4. **Reusable calling presets** — one-tap profiles (e.g. *Quick busy retry* vs. *Patient office
   callback*) instead of adjusting all three sliders each time.

**On privacy.** RingLoop has no accounts, no cloud, no analytics, and no `INTERNET` permission.
Numbers and session history never leave your phone; see
[`docs/play/privacy-policy.md`](docs/play/privacy-policy.md) for the full policy text.

<div align="center">

---

**Muhammad Umar Tariq** · RingLoop (`com.autoredial.app`)

</div>
