# Releasing RingLoop on Google Play

App ID: `com.autoredial.app` (permanent once published).

## 1. Create your upload key (once)

Run this yourself and choose your own passwords. Keep the `.jks` file and the
passwords safe and backed up: without them you cannot ship updates (Play App
Signing can reset an upload key, but only through Google support).

```bash
keytool -genkey -v -keystore "%USERPROFILE%\autoredial-upload.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

`keytool` is in Android Studio's JDK: `C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`.

Then create `android/key.properties` (already git-ignored):

```properties
storeFile=C:/Users/<you>/autoredial-upload.jks
storePassword=<your store password>
keyAlias=upload
keyPassword=<your key password>
```

Without this file, release builds are signed with the debug key and Play will
reject them.

## 2. Build the app bundle

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`.
Before each new upload, raise `version:` in `pubspec.yaml` (e.g. `1.1.0+2` → `1.1.1+3`; the number after `+` must always increase).

## 3. Play Console setup

1. Create a developer account (one-time US$25, identity verification).
2. Create app → name **RingLoop**, default language English, App, Free.
3. **Store listing**: text from [listing.md](listing.md), graphics from [graphics/](graphics/).
4. **App content**:
   - Privacy policy URL — host [privacy-policy.md](privacy-policy.md) (GitHub Pages, Google Sites, or any public page) and paste the link.
   - Data safety — answers in [listing.md](listing.md#data-safety).
   - Content rating questionnaire — answers in [listing.md](listing.md#content-rating).
   - Target audience — 18+ (not designed for children).
   - Ads — No ads.
   - **Default handler / sensitive permissions** — declaration text in [listing.md](listing.md#permission-declarations).
5. **Testing → Closed testing**: new personal developer accounts must run a closed test with at least 12 testers opted in for 14 consecutive days before applying for production access. Upload the `.aab` to the closed track and invite testers by email.
6. After the 14 days, apply for **production access**, then promote the release.

## 4. What reviewers check for this app

- It is a working **default Phone app**: handles incoming calls, outgoing calls, and the dial intent. Make sure testers actually set it as the Phone app.
- It does **not** request Call log or SMS permissions (verified: the release manifest only has CALL_PHONE, READ_PHONE_STATE, READ_CONTACTS, POST_NOTIFICATIONS, USE_FULL_SCREEN_INTENT, WAKE_LOCK).
- Full-screen incoming-call alerts (`USE_FULL_SCREEN_INTENT`) are allowed for calling apps; declare "calling" in the full-screen intent declaration.

Risk to be aware of: Google may decide the call screen is too minimal for a default Phone app (no call history or contacts screen). If the review asks for this, those screens need to be added.
