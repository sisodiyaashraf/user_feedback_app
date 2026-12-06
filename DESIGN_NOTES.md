# Design Notes — Feedback Hub

## 1. Design Choices

### Architecture & Dependency Injection (`flutter_bloc` + `get_it`)

I structured the app with `flutter_bloc` separating presentation from side effects across four focused BLoCs: `AuthBloc`, `FeedbackFormBloc`, `ThankYouBloc`, and `ExportBloc`. All shared services and `FeedbackRepository` (`SqliteFeedbackRepository`) are registered as lazy singletons in `get_it` (`lib/core/di/service_locator.dart`), while BLoCs are registered as factories. Depending on the abstract `FeedbackRepository` rather than raw SQL inside BLoCs keeps data access easy to swap and test with in-memory SQLite (`sqflite_common_ffi`).

### Local Database & Migration (`sqflite`)

`DatabaseService` owns every SQL query in the app, enforces `PRAGMA foreign_keys = ON` with `ON DELETE CASCADE` between `feedback` and `media`, and uses parameterized queries exclusively. When adding the category selector in schema v2, I kept `created_at` untouched as ISO-8601 `TEXT` and added `category` conditionally via `ALTER TABLE` inside `onUpgrade`, preserving existing v1 data on test devices. Every query (`getAllFeedback`, `countAll`, `countToday`) filters by `owner_email` so switching Google accounts on the same phone never leaks the previous owner's entries.

### Scoped Storage via Native Kotlin `MethodChannel`

Rather than pulling unmaintained scoped-storage plugins, I wrote a small `MethodChannel` (`com.example.user_feedback_app/media_store`) in `MainActivity.kt` running file I/O on a single background executor thread. On Android 10+ (API 29+), files write through `MediaStore.Downloads` with `IS_PENDING = 1` into `Download/UserFeedback`. On Android 9 and below (API <= 28), it falls back to writing public `Downloads/UserFeedback` guarded by `WRITE_EXTERNAL_STORAGE (maxSdkVersion="28")` and scans the file with `MediaScannerConnection`.

### Auth, Routing & Biometrics

`main.dart` installs global error handlers (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, and a release `ErrorWidget.builder` fallback) and initializes Firebase using `DefaultFirebaseOptions.currentPlatform`. On Android, `google_sign_in` v7 reads the Web OAuth client ID (`client_type: 3`) directly from `android/app/google-services.json`, avoiding fragile hardcoded client IDs in Dart. `AuthService.signOut()` initializes `GoogleSignIn.instance` if needed before signing out of both Google and Firebase so account switching works cleanly after cold starts. `go_router` guards every protected route via `AuthService.authStateChanges`, and `local_auth` (`biometricOnly: false`) protects CSV export with fingerprint, face, or device PIN/pattern fallback.

---

## 2. Challenges Faced

1. **Google Sign-In Fingerprints (`ApiException 10`):** Google Sign-In initially failed until both SHA-1 and SHA-256 signing fingerprints matched the Android package in Firebase Console and `google-services.json` included the Web client (`client_type: 3`). Release builds also sign with the debug keystore in this assignment so those registered fingerprints work in release APKs too.
2. **JDK 21 vs Java 8 Gradle Crash:** Flutter's Android Gradle build failed with older JDK installations; configuring Flutter to use Android Studio's JDK 21 (`jvmTarget = JVM_17` in Gradle) resolved the build cleanly.
3. **Scoped Storage Without Broad Permissions:** Modern Android enforces scoped storage without `MANAGE_EXTERNAL_STORAGE`. Routing picked media and generated CSV bytes through `MediaStore.Downloads` eliminated legacy storage permissions on Android 10+.
4. **v1 to v2 Schema Migration Without Data Loss:** Adding `category` required checking `PRAGMA table_info` and running `ALTER TABLE` inside `onUpgrade` so existing records stayed intact without recreating tables.
5. **Owner Isolation & Entries Today:** Ensuring account B never saw account A's records or daily badge count required scoping every `SELECT` and `COUNT` query by `owner_email` and resetting `FeedbackFormBloc` on account switch.
6. **Intermittent Thank You Navigation Bug:** Early on, tapping Submit only navigated to `/thank-you` *sometimes*. Tracing showed two causes: `Equatable` state equality could swallow consecutive identical `SubmissionSuccess` states across submissions, and `FeedbackFormReset` / auth listener resets could race an in-flight submission. Keying `SubmissionStatus` by `attemptNumber` + passing an immutable `SubmissionSummary` via route `extra` and ignoring resets during `SubmissionInProgress` made consecutive submissions 100% deterministic.
7. **Biometric-Before-Export Ordering:** Checking `countAll` -> `ExportEmpty` before `BiometricService.authenticate()`, and running `getAllFeedback` + CSV export only after `isAuthenticated == true`, prevented unnecessary biometric prompts and guaranteed unauthenticated exports never write a file.
8. **CSV Spreadsheet Safety:** Prepending a UTF-8 BOM (`0xEF, 0xBB, 0xBF`), using RFC-4180 CRLF quoting, and prefixing leading `=`, `+`, `-`, `@`, `\t`, or `\r` characters with a single quote protects Excel and Google Sheets users from formula injection.

---

## 3. Potential Improvements

- **Cloud Sync & Backup:** Sync local SQLite entries and attachments to Cloud Firestore / Firebase Storage with background retry.
- **Database Encryption at Rest:** Swap `sqflite` for `sqflite_sqlcipher` backed by Android Keystore to encrypt reporter emails and phone numbers locally.
- **Process-Death Form Restoration:** Persist draft form steps to SQLite/preferences so mid-form text survives OS process kills.
- **Localization & Accessibility Audit:** Extract strings into ARB files (`flutter_localizations`) and audit TalkBack focus order on a physical device.
- **Rich Media & Exports:** Add on-device `integration_test` suites, formatted PDF/Excel exports alongside CSV, an admin web dashboard, and a GitHub Actions CI workflow.
