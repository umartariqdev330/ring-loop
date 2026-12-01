# Play Console text for RingLoop

## Store listing

**App name** (max 30): `RingLoop`

**Short description** (max 80):
`Keeps calling a number until someone answers. Stops the moment they pick up.`

**Full description** (max 4000):

```
Tired of hearing "the number you are calling is busy"? RingLoop keeps calling for you.

Enter a number, press Start, and RingLoop calls it with your normal SIM. If nobody answers, it waits and calls again — until someone picks up or your attempt limit is reached. The moment they answer, it stops.

HOW IT WORKS
• Auto-cut: calls that ring out or play a busy / "cannot be reached" message are cut after the time you choose, then redialed.
• Stops instantly when the other person answers — it never redials an answered call.
• Shows "Busy" when the network reports it.
• You decide the wait between calls (5 s to 5 min), the maximum number of attempts (up to 100) and when to cut an unanswered call.
• Press STOP any time.

ACTIVITY & STATS
• Success rate, calls placed and average calls until answered.
• Full history of every session and every attempt, with one-tap "Redial this number".

A COMPLETE PHONE APP
RingLoop works as your default Phone app, which is how Android lets it know when a call is answered. It includes a clean call screen with answer / decline, mute, speaker, keypad, hold & swap and dual-SIM selection. You can switch back to your previous Phone app at any time.

PRIVATE BY DESIGN
• No account, no ads, no analytics, no internet access.
• Your numbers and history never leave your phone.
• Does not read your call log or SMS.

Calls are normal cellular calls using your SIM and your mobile plan.
```

**Category:** Communication
**Tags:** Phone, Calling, Dialer
**Contact email:** your support email
**Privacy policy URL:** where you host `privacy-policy.md`

Graphics (in `graphics/`):
- App icon: `icon-512.png`
- Feature graphic: `feature-graphic-1024x500.png`
- Phone screenshots: `screenshot-1.png` … `screenshot-5.png` (1080×1920)

Note: screenshots 2 and 3 show demo history created on the emulator with fictional numbers.

## Data safety

- Does your app collect or share any of the required user data types? **No**
  (All data is processed and stored only on the device; "collected" in Play's definition means transmitted off the device, which never happens. The app has no INTERNET permission.)
- Is all of the user data collected by your app encrypted in transit? **Not applicable** (no data leaves the device).
- Do you provide a way for users to request that their data is deleted? **Yes**: Settings → Clear activity, or clear app storage / uninstall.

## Content rating

Questionnaire category: **All other app types**. Answer **No** to violence, sexual content, profanity, controlled substances, gambling, user interaction/communication between users, sharing location, and digital purchases. Expected rating: Everyone / PEGI 3.

(The app places phone calls, but it does not let users communicate with other app users, so "users can interact" is No.)

## Permission declarations

### Default Phone handler (core functionality)

```
RingLoop is a default Phone (dialer) app. Its core feature is automatic
redialing: the user enters a number and the app keeps calling it until the call
is answered. To do this it must know whether each outgoing call was actually
answered (Telecom ACTIVE state) and hang up calls that are not answered in time,
which Android only allows for the default Phone app. While it holds the role it
handles all calls: incoming call screen (answer/decline), in-call controls
(mute, speaker, keypad, hold/swap), dual-SIM selection and the DIAL intent.
The app does not request Call Log or SMS permissions.
```

### Full-screen intent (`USE_FULL_SCREEN_INTENT`)

Select **"Calling"**: the app shows the incoming-call screen over the lock screen while it is the default Phone app.

### Phone permissions

`CALL_PHONE` and `READ_PHONE_STATE` are granted by Android with the default Phone app role; they are used to place calls and check whether a call is already in progress.
