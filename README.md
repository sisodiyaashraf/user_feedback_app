# Feedback Hub (`user_feedback_app`)

An Android-first Flutter application built with `flutter_bloc`, `get_it`, `go_router`, Firebase Authentication / Google Sign-In, `sqflite`, `local_auth`, Jetpack CameraX, and a native Kotlin `MethodChannel` for Scoped Storage (`MediaStore`). A signed-in device owner can log structured bug reports, attach up to 5 photos/videos reliably across device camera quirks, persist entries per owner in local SQLite, and export biometric-protected CSV reports directly to `Download/UserFeedback`.

> **Design & Submission Document:** See [`DESIGN_NOTES.md`](DESIGN_NOTES.md) for architecture decisions, real-device challenges faced (including Android 16 hardware camera HAL debugging), and potential future improvements.

---

## Key Features

- **Owner-Isolated Google Authentication:** Firebase Auth + `google_sign_in` v7 with Google Play Services availability detection, mapped error feedback (`ApiException 10` hints, network/cancelled handling), session restore, and `go_router` auth/step redirect guards.
- **5-Screen Capture Flow:**
  1. `Google Login`
  2. `User Details` (pre-filled owner name/email, offline country flag & dial-code picker with 4–15 digit international phone support, and daily entry counter badge)
  3. `Bug Description` (category chips, keyboard-aware sticky action bar, stable focus/scroll handling)
  4. `Media Collection` (up to 5 photos/videos with streaming file copy and progress indicators)
  5. `Thank You` (submission summary + 3-second countdown reset)
- **Reliable Camera Capture & Recovery (Jetpack CameraX + Lifecycle Guards):**
  - Built-in CameraX capture UI (`CameraCaptureActivity`) with Flash toggle, Front/Back switch, `Retake` / `Use Photo` preview, `<= 1920px` JPEG scaling (`quality 85`), EXIF orientation handling, preview-frame watchdog fallback, and system camera fallback.
  - Stages all picked/captured files into app-private `pending_media` (`0`-byte rejection, streaming copy, 7-day orphan cleanup, cleanup on submit/reset/sign-out) and recovers interrupted captures across Activity recreation (`MediaResumeWatcher` + `ImagePicker.retrieveLostData`).
- **Process-Death Form Draft & Step Persistence:** `FormDraftService` persists active inputs, country code, category, current restorable step (`/user-details`, `/bug-description`, `/media`), and pending media entries scoped to the signed-in owner.
- **Owner-Isolated SQLite (v3) & Scoped Storage CSV Export:** Foreign-key-enforced `user_feedback.db` v3 isolated by `owner_email`; `local_auth` biometric/device-PIN authentication prior to saving a UTF-8 BOM RFC-4180 CSV (with spreadsheet formula-injection protection) and media copies into `Download/UserFeedback`.

---

## Project Structure

```text
lib/
  app.dart, main.dart, firebase_options.dart
  core/
    constants/, data/ (offline country codes), di/ (get_it),
    errors/, router/ (go_router), theme/, utils/, widgets/
  data/
    models/, repositories/, services/ (auth, biometric, db, draft, export, media, pending storage)
  features/
    auth/, bug_description/, export/, feedback_form/ (bloc + helpers),
    media_collection/, thank_you/, user_details/
android/app/src/main/kotlin/com/example/user_feedback_app/
  MainActivity.kt, CameraCaptureActivity.kt, CameraOverlayHelper.kt,
  CameraCaptureHelper.kt, CameraImageProcessor.kt, SystemCameraFallback.kt,
  MediaStoreWriter.kt, MediaStoreIo.kt, EnvInfoHelper.kt
test/
  core/, data/, features/, ui/   (149 unit, BLoC, and responsive widget tests)
```

---

## Toolchain & Dependencies

- **Flutter:** `3.38.5` (stable) | **Dart:** `3.10.4` (`sdk: ^3.10.4`)
- **Gradle:** `8.14` | **AGP:** `8.11.1` | **Kotlin:** `2.4.0`
- **Google Services Plugin:** `4.4.2` | **CameraX:** `1.4.2`
- **Android SDK:** `minSdk 24`, `compileSdk 36`, `targetSdk 36`
- **Gradle JVM:** `org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=2G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError`

---

## Clone, Verify & Run

> **Warning:** This keystore is for this assignment only; never reuse it for a real app.

Both debug and release APKs sign with the committed assignment keystore (`android/app/feedback_hub_assignment.jks` + `android/key.properties`, alias `feedback_hub`), falling back to the default debug keystore only if `key.properties` is removed. `android/app/google-services.json`, `lib/firebase_options.dart`, launcher icons, and SVG assets are all tracked in this repository.

**Registered Assignment Keystore Fingerprints:**
- **SHA-1:** `65:84:3E:73:FB:CD:C3:EC:E3:4A:60:45:74:2A:7C:35:35:CD:27:3E`
- **SHA-256:** `9D:6D:8D:BB:0F:3E:5D:A6:96:86:0E:21:13:52:8E:37:68:1D:68:4F:D4:88:60:B1:A4:50:C1:D6:21:9D:E8:02`

**Google OAuth Note:** Ensure the Google Cloud OAuth consent screen for your Firebase project is **In production** or includes the tester's Google account under **Test users**.

```bash
git clone https://github.com/sisodiyaashraf/user_feedback_app.git
cd user_feedback_app
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

### Install APK via ADB
```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```
*(If an older build signed with a different local debug key is installed, run `adb uninstall com.example.user_feedback_app` first.)*

---

## Permissions Explained

- `INTERNET`: Required for Firebase Authentication and Google Sign-In.
- `USE_BIOMETRIC`: Required by `local_auth` to gate CSV exports behind fingerprint, face, or device credentials.
- `CAMERA`: Used by the built-in CameraX capture screen (and system camera fallback). Gallery/video selection uses Android Photo Picker (`image_picker`) on API 33+ without requesting broad storage read permissions.
- `WRITE_EXTERNAL_STORAGE (maxSdkVersion="28")`: Used only on Android 9 and below for saving media attachments and CSV exports to `Downloads/UserFeedback/`.

---

## Known Limitations

- **Local-only storage:** Submitted feedback, staged/saved media, and exported CSVs remain on-device (no backend cloud sync).
- **Android <= 9 legacy write path:** `WRITE_EXTERNAL_STORAGE` (`API <= 28`) fallback was verified by code review; physical hardware testing was conducted on Realme RMX5110 (Android 16).
- **Google Play Services required for Sign-In:** Devices without Play Services show an in-app unavailability prompt before sign-in fails.
- **R8 minification disabled (`isMinifyEnabled = false`):** Kept disabled in release builds to avoid stripping reflection-used auth/biometric internals until full release R8 verification rules are finalized.
