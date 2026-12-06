# Feedback Hub (`user_feedback_app`)

An Android-first Flutter application where a signed-in device owner collects structured bug reports (user details, category & description, optional images/videos), persists them in an owner-isolated SQLite database (`sqflite` v3), and exports CSV reports to `Download/UserFeedback` after biometric or device credential authentication.

---

## Features
- **Owner-Only Google Auth:** Firebase Auth + Google Sign-In (`google_sign_in` v7) with Play Services check, friendly error mapping, automatic session restore, and `go_router` redirect guard.
- **5-Screen Capture Flow:** `Google Login` -> `User Details` -> `Bug Description` -> `Media Collection` (up to 5 photos/videos with streaming copy progress) -> `Thank You` (3s countdown redirect).
- **Scoped Storage via MediaStore:** Saved media (`feedback_<timestamp>_<index>.jpg/mp4`) and CSV exports (`feedback_export_<yyyyMMdd_HHmmss>.csv`) go to `Download/UserFeedback` via Kotlin `MethodChannel`, with Android 9 fallback.
- **Process-Death Draft Persistence & Owner-Isolated SQLite:** Unsaved form fields persist locally in app-private support storage until submitted/reset; committed reports live in app-private SQLite (`user_feedback.db` v3) isolated by `owner_email`.
- **Biometric-Gated CSV Export:** Verifies fingerprint, face, or device PIN/pattern (`biometricOnly: false`) before writing a UTF-8 BOM 5-column CSV with human-readable media paths (`Download/UserFeedback/...`).

---

## Toolchain & Versions
- **Flutter:** `3.38.5` (stable) | **Dart:** `3.10.4` (`sdk: ^3.10.4`)
- **Gradle:** `8.14` | **AGP:** `8.11.1` | **Kotlin:** `2.4.0`
- **Android SDK:** `minSdk 24`, `compileSdk 36`, `targetSdk 36`
- **Gradle JVM:** `org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=2G` (safe for 64-bit JDKs on standard laptops)

---

## Run on Your Own Device
> **Warning:** This keystore is for this assignment only; never reuse it for a real app.

Both debug and release builds sign with the committed throwaway assignment keystore (`android/app/feedback_hub_assignment.jks` + `android/key.properties`, alias `feedback_hub`), falling back to the default debug keystore only if `key.properties` is removed. `google-services.json` and `lib/firebase_options.dart` are committed as public Firebase client config; `local.properties` remains ignored.

**Assignment Keystore Fingerprints** (must be registered in Firebase Console -> Project settings -> Android app `com.example.user_feedback_app` -> Add fingerprint, then re-download `android/app/google-services.json` if not yet added):
- **SHA-1:** `65:84:3E:73:FB:CD:C3:EC:E3:4A:60:45:74:2A:7C:35:35:CD:27:3E`
- **SHA-256:** `9D:6D:8D:BB:0F:3E:5D:A6:96:86:0E:21:13:52:8E:37:68:1D:68:4F:D4:88:60:B1:A4:50:C1:D6:21:9D:E8:02`

**Google OAuth Note:** On Firebase/Google Cloud, the OAuth consent screen must be **In production**, or the tester's Google account email must be added under **Test users**; otherwise Google Sign-In will fail for external testers.

### Clean Clone Commands
```bash
git clone <repo-url>
cd user_feedback_app
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

---

## Install the APK
1. Build or obtain `build/app/outputs/flutter-apk/app-release.apk` (or the ABI split under `build/app/outputs/flutter-apk/`).
2. Enable **Install unknown apps** if installing via file manager, or install via ADB:
   ```bash
   adb uninstall com.example.user_feedback_app
   adb install build/app/outputs/flutter-apk/app-release.apk
   ```
3. Launch **Feedback Hub**, sign in with Google, submit a feedback entry (optionally attach photos/videos), open the top-right profile menu -> **Export data**, and unlock with fingerprint/PIN to save CSV in `Download/UserFeedback/`.

---

## Permissions Explained
- `INTERNET`: Required for Firebase Authentication and Google Sign-In.
- `USE_BIOMETRIC`: Required by `local_auth` to gate CSV export behind biometric or device credential authentication.
- `CAMERA`: Required by `image_picker` when capturing photos directly from the camera (gallery/video uses Android Photo Picker on API 33+ without broad media read permissions).
- `WRITE_EXTERNAL_STORAGE (maxSdkVersion="28")`: Used only on Android 9 and below to write attachments and CSV exports into public `Downloads/UserFeedback` after runtime permission approval.

---

## Known Limitations
- **Local-only data:** Feedback entries, attachments, and exported CSVs are stored locally on the device (no cloud database sync).
- **Android 9 (API <= 28) storage path untested on hardware:** The legacy `WRITE_EXTERNAL_STORAGE` fallback was verified by code review; hardware testing was performed on Android 16 (`RMX5110`).
- **Requires Google Play Services:** Google Sign-In requires Google Play Services; devices without it (e.g., AOSP emulators without Play or certain Huawei devices) show an in-app unavailable message.
- **R8 minification disabled:** `isMinifyEnabled = false` in `release` to prevent stripping reflection-based auth/biometric classes without full end-to-end release obfuscation testing on Firebase Sign-In.
