# Design Notes — Feedback Hub (`user_feedback_app`)

## 1. Design Choices

### Architecture & Dependency Injection (`flutter_bloc` + `get_it`)
I structured the application with clean separation between UI widgets, BLoC state machines, and platform services:
- **Four focused BLoCs:** `AuthBloc`, `FeedbackFormBloc`, `ThankYouBloc`, and `ExportBloc`, registered as factories in `get_it` (`lib/core/di/service_locator.dart`).
- **Lazy singleton services & repository:** `FeedbackRepository` (`SqliteFeedbackRepository`), `DatabaseService`, `AuthService`, `MediaService`, `PendingMediaStorage`, `FormDraftService`, `ExportService`, `BiometricService`, `DeviceService`, and `MediaStoreChannel`. Depending on `FeedbackRepository` rather than raw SQL inside BLoCs lets the full suite run deterministic unit and widget tests using in-memory `sqflite_common_ffi`.
- **Small, single-purpose modules:** Files in `lib/` and `android/app/src/main/kotlin/` are kept compact (under 180 lines each) by extracting pure validation, draft, media, submission, and UI sub-helpers.

### Built-In Jetpack CameraX Capture & `pending_media` Staging
Rather than relying solely on third-party OEM camera apps via `ACTION_IMAGE_CAPTURE`, the Android implementation embeds a self-contained Jetpack **CameraX (`1.4.2`)** capture activity (`CameraCaptureActivity.kt` + `CameraOverlayHelper.kt`):
- Runs inside the same app task with Flash (`Auto`/`On`/`Off`), Flip (`Back`/`Front`), and `Retake` / `Use Photo` confirmation.
- Scales captured JPEGs cleanly (`<= 1920px`, quality `85`, EXIF rotation applied in `CameraImageProcessor.kt`), includes a `3.5s` `PreviewView` bitmap watchdog fallback if `ImageCapture` stalls or errors, and falls back to `SystemCameraFallback.kt` only if CameraX fails to initialize.
- Every picked or captured asset is streamed immediately into app-private `pending_media` (`PendingMediaStorage`), rejecting `0`-byte files and cleaning up files older than 7 days or upon submission/reset/sign-out. `MediaResumeWatcher` and `ImagePicker.retrieveLostData()` recover interrupted captures across Activity recreation or cold starts.

### Process-Death Drafts & Owner-Isolated SQLite (v3)
- **Draft & Route Persistence (`FormDraftService`):** Stores active form fields, selected country code (`countryIso`, `dialCode`, `phoneNumber`), category, restorable route (`/user-details`, `/bug-description`, `/media`), and `pending_media` paths/types keyed by the signed-in `ownerEmail` (never restoring `/login` or `/thank-you`).
- **Local SQLite Schema (`user_feedback.db` v3):** Enforces `PRAGMA foreign_keys = ON` and `ON DELETE CASCADE` between `feedback` and `media`, using parameterized queries exclusively. `DatabaseService.onUpgrade` migrates v1/v2 schemas cleanly to v3 (`category` on `feedback`, `display_path` on `media`). Every query scopes by `owner_email` so switching Google accounts never leaks another user's records.

### Scoped Storage via Native Kotlin `MethodChannel`
`MainActivity.kt` and `MediaStoreWriter.kt` expose `com.example.user_feedback_app/media_store` running I/O on a single-thread background executor:
- **Android 10+ (API 29+):** Writes attachments and CSV files directly via `MediaStore.Downloads` (`IS_PENDING = 1` -> `0`) into `Download/UserFeedback`, emitting progress updates back to Dart.
- **Android 9 and below (API <= 28):** Falls back to `Downloads/UserFeedback` guarded by runtime `WRITE_EXTERNAL_STORAGE` (`maxSdkVersion="28"`) and registers files via `MediaScannerConnection`.

### Auth, Routing, Phone Input & Biometrics
- `main.dart` installs global error handlers (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, release `ErrorWidget.builder`) and runs `AppRouter` (`go_router`) driven by `AuthService.authStateChanges`.
- `google_sign_in` v7 reads the Web OAuth client (`client_type: 3`) from `android/app/google-services.json`, mapped to user-friendly failures (`ApiException 10`, Play Services missing/outdated, network, cancelled).
- Phone contact input pairs an offline searchable country dial-code/flag sheet (`159` lines) with `4–15` digit validation rather than adding heavy network or locale packages.
- `local_auth` (`biometricOnly: false`) protects CSV exports behind biometric or device PIN/pattern verification.

---

## 2. Challenges Faced

1. **Realme RMX5110 (Android 16) Camera HAL `SIGSEGV` Crash:**
   On physical hardware (`RMX5110`, MediaTek `mt6878`), external `IMAGE_CAPTURE` intents into `com.oplus.camera/.component.CapturePhotoActivity` repeatedly triggered a null-pointer dereference crash in `/vendor/bin/hw/camerahalserver` (`CaptureSessionDefault::oplusProcessAidlCaptureInfo`), killing the camera activity and returning `0`-byte cache files with no photo. Replacing external camera launch as the primary path with an in-app CameraX capture flow (plus `PreviewView` bitmap watchdog fallback, `0`-byte rejection, and resume recovery) resolved the crash across hardware.
2. **Text Field Scrolling / Bounce While Typing:**
   Per-keystroke `_ensureFieldVisible()` calls with `alignment: 1.0` and oversized `160–180px` `scrollPadding` fought `EditableText`'s own `bringIntoView` above a resized viewport (since `StickyBottomBar` hides when the keyboard is open), causing fields to jump vertically while typing. Removing keystroke-triggered jumps, restricting metric listeners to keyboard growth with `ScrollPositionAlignmentPolicy.keepVisibleAtEnd`, and setting `scrollPadding.bottom = 32` kept typing steady.
3. **Google Sign-In Fingerprints & Team Reproducibility (`ApiException 10`):**
   Cloning on another machine normally breaks Google Sign-In due to mismatched debug keystores. Committing a dedicated throwaway assignment keystore (`android/app/feedback_hub_assignment.jks` + `key.properties`) shared by both `debug` and `release` build types ensures reviewers get identical SHA-1/SHA-256 signing out of the box.
4. **Intermittent Thank-You Navigation Race:**
   Rapid or consecutive submissions could swallow identical `Equatable` `SubmissionSuccess` states or get interrupted by `FeedbackFormReset` / auth listeners. Keying `SubmissionStatus` by `attemptNumber`, passing `SubmissionSummary` via route `extra`, and ignoring resets during `SubmissionInProgress` made consecutive submissions deterministic (verified by a 10-run stress test).
5. **CSV Spreadsheet Formula Injection:**
   User-supplied bug titles and descriptions can begin with spreadsheet formula triggers (`=`, `+`, `-`, `@`, `\t`, `\r`). Prepending a UTF-8 BOM (`0xEF, 0xBB, 0xBF`), using RFC-4180 quoting, and neutralizing formula-trigger prefixes (while keeping formatted phone numbers like `+91 ...` readable and safe) protects Excel/Google Sheets exports.
6. **Biometric Verification Ordering & Scoped Storage:**
   Checking `countAll` (`ExportEmpty`) before prompting `local_auth`, and writing files only after `isAuthenticated == true`, avoids wasted prompts and prevents unauthenticated exports without requiring `MANAGE_EXTERNAL_STORAGE`.

---

## 3. Potential Improvements (Given More Time)

- **Cloud Sync & Offline Queue:** Sync local SQLite records and media attachments to Cloud Firestore / Firebase Storage with an offline retry queue and conflict resolution.
- **Encryption at Rest:** Replace `sqflite` with `sqflite_sqlcipher` backed by Android Keystore to encrypt user emails, phone numbers, and report descriptions locally, and encrypt staged draft JSON/pending files.
- **Release R8 / ProGuard Hardening:** Add verified keep rules for Firebase Auth, Google Sign-In, CameraX, and `local_auth`, then re-enable `isMinifyEnabled = true` and `isShrinkResources = true` for smaller release APKs.
- **On-Device E2E Integration Tests & CI:** Add `integration_test` coverage executed against real devices/emulators (including API 24–28 legacy storage devices), plus GitHub Actions workflows running `flutter analyze`, `flutter test`, and signed APK builds on every push.
- **Localization & Accessibility Audit:** Extract copy into ARB files (`flutter_localizations`) and perform a full TalkBack/Switch Access audit across all 5 screens and the custom CameraX overlay.
