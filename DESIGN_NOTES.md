# Design Notes

## 1. Architecture & Technology Choices

### State Management — `flutter_bloc` + `equatable`
- Separating UI from business logic keeps every screen focused purely on dispatching events and rendering immutable states.
- `AppBlocObserver` logs transitions only in debug builds (`kDebugMode`), making multi-step form debugging transparent without polluting release logs.
- `FeedbackFormBloc` spans the multi-step form (`/user-details` -> `/bug-description` -> `/media`) so user inputs and staged attachments stay synchronized across steps and back navigation, while `AuthBloc`, `ThankYouBloc`, and `ExportBloc` remain isolated to their respective lifecycles.

### Local Persistence — `sqflite` behind `DatabaseService`
- `DatabaseService` encapsulates all SQLite access behind a single service with `PRAGMA foreign_keys = ON`, a `feedback` table, and a `media` table linked via `feedback_id ... ON DELETE CASCADE`.
- Using `db.transaction` during `insertFeedback` guarantees that feedback metadata and its linked media rows succeed or roll back atomically.
- Supporting `DatabaseService.forTesting(dbPath: inMemoryDatabasePath)` allows fast, deterministic unit tests on the host VM via `sqflite_common_ffi`.

### Dependency Injection — `get_it`
- All 6 services (`AuthService`, `DatabaseService`, `MediaService`, `ExportService`, `BiometricService`, `DeviceService`) plus `MediaStoreChannel` are registered as lazy singletons, ensuring single shared connections/channels.
- BLoCs are registered as factories (`registerFactory`) and instantiated via `BlocProvider`, preventing stale state leaks when feature routes are disposed.

### Scoped Storage — Native Kotlin `MediaStore` `MethodChannel`
- Instead of adding legacy `WRITE_EXTERNAL_STORAGE` permissions or relying on third-party wrappers that frequently lag behind Android Gradle Plugin updates, `MainActivity.kt` exposes `com.example.user_feedback_app/media_store`.
- On Android 10+ (API 29+), files are inserted into `MediaStore.Downloads.EXTERNAL_CONTENT_URI` using `IS_PENDING` and streamed on a background executor thread so large videos never block the UI thread or cause OOM spikes.

### Navigation — `go_router`
- Declarative route definitions paired with `GoRouterRefreshStream` enforce an auth guard so unauthenticated users can only access `/login`.
- `CustomTransitionPage` delivers consistent fade + horizontal slide transitions across every step.

---

## 2. Challenges Faced & Solutions

1. **Android Scoped Storage & Legacy Fallback:**
   - Android 10+ prohibits direct `java.io.File` writes to public `Downloads` without `MediaStore`. We handled API 29+ via `MediaStore.Downloads` with `RELATIVE_PATH = "Download/UserFeedback"` (for media) and `"Download"` (for CSV), and added a safe fallback to `getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)` on API 24–28 so older devices work without legacy storage permissions.
2. **Staged Media vs. Idempotent Retry on Submit:**
   - Copying picked images/videos into public `Downloads` immediately on selection would leave orphaned files if the user canceled or went back. Staging local picker paths in `FeedbackFormBloc` and copying via `MediaService.saveToPublicDownloads` only on Submit (skipping items already converted to `content://` URIs) keeps retries idempotent and avoids duplicate copies.
3. **Biometric Authentication & Device Credential Fallback:**
   - In `local_auth 3.x`, `biometricOnly: false` allows seamless fallback to device PIN/pattern/password, while `LocalAuthException` exposes fine-grained codes (`noBiometricsEnrolled`, `noCredentialsSet`, `noBiometricHardware`, `userCanceled`, `temporaryLockout`). Mapping these into `BiometricAuthResult` ensures clear, actionable UI feedback and blocks database/CSV access whenever authentication fails.
4. **Preserving Form State Across Steps & Clean Timer Disposal:**
   - Using `context.push` across Steps 1–3 with `FeedbackFormBloc` scoped above `MaterialApp.router` preserves all fields on Android back navigation. On submission success, `FeedbackFormReset` clears the draft before `context.go('/thank-you')`, and `ThankYouBloc.close()` cancels its periodic countdown `Timer` on dispose or early skip.
5. **Spreadsheet Compatibility (Excel & Google Sheets):**
   - Prepending a UTF-8 BOM (`0xEF, 0xBB, 0xBF`) to the exported CSV bytes alongside RFC-4180 CRLF line endings and proper quote/comma/newline escaping ensures both Microsoft Excel and Google Sheets render international characters and multi-line descriptions cleanly.

---

## 3. Potential Improvements

- **Cloud Sync & Offline Queue:** Sync local feedback rows and media attachments to Cloud Firestore / Firebase Storage with a background retry queue (`workmanager`) when connectivity returns.
- **Database Migrations (`drift` / `sqflite`):** Introduce schema migration scripts (`v1 -> v2`) or migrate to `drift` for compile-time SQL verification and reactive table streams.
- **Encrypted Local Storage (`sqflite_sqlcipher`):** Encrypt the SQLite database at rest using a key stored in Android Keystore so sensitive user contact details remain protected even on rooted devices.
- **PDF & Share Sheet Export:** Add formatted PDF summary generation alongside CSV and trigger the Android share sheet (`share_plus`) directly after export.
- **Localization & Accessibility:** Extract UI strings to ARB localization files (`flutter_localizations`), add semantic labels/announcements for screen readers, and respect reduced-motion preferences.
- **End-to-End Integration Tests:** Add `integration_test` coverage on an Android emulator covering real Google Sign-In mocks, `image_picker`, and MediaStore file verification.
