# Design Notes

## 1. Design Choices

### Architecture & State Management (`flutter_bloc` + `get_it`)
- Every screen delegates state and side effects to BLoCs (`AuthBloc`, `FeedbackFormBloc`, `ThankYouBloc`, `ExportBloc`), keeping widgets purely declarative and testable.
- `get_it` registers all stateless/shared services and `FeedbackRepository` (`SqliteFeedbackRepository`) as lazy singletons, while BLoCs are registered as factories. Depending on the abstract `FeedbackRepository` decouples BLoCs from `sqflite` details and makes unit testing straightforward.

### Persistence & Migrations (`sqflite`)
- `DatabaseService` is the single gateway for all SQLite operations (`PRAGMA foreign_keys = ON`, `ON DELETE CASCADE`, transactional `insertFeedback`).
- Schema v2 adds an optional `category` column via `ALTER TABLE` in `onUpgrade` while preserving `created_at` as ISO-8601 `TEXT`, allowing existing v1 device databases to upgrade cleanly without data loss.
- Every query (`getAllFeedback`, `countAll`, `countToday`) filters by `owner_email` so switching Google accounts on the same device never exposes another owner's entries.

### Scoped Storage (`MediaStore` via Kotlin `MethodChannel`)
- Implementing a focused Kotlin `MethodChannel` (`com.example.user_feedback_app/media_store`) in `MainActivity.kt` avoids third-party plugin drift across newer Android Gradle Plugin versions.
- On Android 10+ (API 29+), files stream off the UI thread into `MediaStore.Downloads` under `Download/UserFeedback` using `IS_PENDING = 1` until written. On Android 9 and below, it writes to public `Downloads/UserFeedback` (`WRITE_EXTERNAL_STORAGE` scoped with `maxSdkVersion="28"`) and notifies `MediaScannerConnection`.

### Authentication & Routing (`firebase_auth` + `google_sign_in` v7 + `go_router`)
- `main.dart` initializes Firebase with `DefaultFirebaseOptions.currentPlatform`, allowing immediate session restore via `FirebaseAuth.currentUser`.
- On Android, `google_sign_in` v7 reads the Web OAuth client ID (`client_type: 3`) directly from `android/app/google-services.json`, so no hardcoded `serverClientId` is needed in Dart. `signOut()` initializes `GoogleSignIn.instance` if needed before signing out of both Google and Firebase so account switching works reliably after app restarts.
- `go_router` enforces an auth redirect guard backed by `authStateChanges` and uses 300ms fade + 8% slide-up page transitions.

---

## 2. Challenges Faced
1. **Export Ordering & Biometric Gate:** Checking `ExportEmpty` before `ExportAuthenticating` avoids prompting the user for biometrics when there is nothing to export, while still ensuring `getAllFeedback` and CSV generation run only after `BiometricService.authenticate()` succeeds.
2. **Idempotent Media Submission:** Copying picked media into `Download/UserFeedback` on selection would leave orphaned files if the user cancels. Staging picked file paths in `FeedbackFormBloc` and copying them on Submit before opening the DB transaction (aborting on media failure) ensures no partial DB rows are created.
3. **Spreadsheet Compatibility:** Prepending a UTF-8 BOM (`0xEF, 0xBB, 0xBF`) with RFC-4180 CRLF lines and quote/comma/newline escaping ensures the 5-column CSV opens cleanly in both Microsoft Excel and Google Sheets.
4. **Auto-Redirect Timer Lifecycle:** Managing the 3-second Thank You countdown in `ThankYouBloc` and cancelling the `Timer` in `close()` prevents post-dispose callbacks if the user skips early or presses Android Back.

---

## 3. Potential Improvements
- **Cloud Sync & Offline Queue:** Sync local feedback entries and media to Cloud Firestore / Firebase Storage with `workmanager` background retries.
- **Database Encryption:** Use `sqflite_sqlcipher` backed by Android Keystore to encrypt user contact details at rest.
- **Category Selector & Search:** Expose a bug category picker in the Bug Description step (now supported by the v2 `category` column) and searchable history on the Export screen.
- **Share Sheet & PDF Export:** Add a formatted PDF export option and invoke the Android share sheet immediately after export.
- **Integration Tests:** Add `integration_test` coverage on a physical device or emulator for end-to-end Google Sign-In, `image_picker`, and `MediaStore` verification.
