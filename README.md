# Feedback Hub (`user_feedback_app`)

An Android-first Flutter application where a signed-in device owner collects structured bug reports (user details, category & description, optional images/videos), persists them in an owner-isolated SQLite database, and exports CSV reports to `Download/UserFeedback` after biometric or device credential authentication.

---

## Features
- **Owner-Only Google Auth:** Firebase Authentication + Google Sign-In (`google_sign_in` v7) with automatic session restore on restart, `go_router` auth redirect guard, and inline error feedback.
- **Polished 5-Screen Capture Flow:** `Google Login` -> `User Details` (personalized greeting, live `Entries today` count, device chip, inline checkmarks) -> `Bug Description` (single-select category chips, collapsible tips card, live counters) -> `Media Collection` (up to 5 photos/videos via modal Camera/Gallery/Video sheet) -> `Thank You` (confetti, submission summary card, 3s circular countdown redirect).
- **Scoped Storage via MediaStore:** Copied media (`feedback_<timestamp>_<index>.jpg/mp4`) and CSV files (`feedback_export_<yyyyMMdd_HHmmss>.csv`) are saved to public `Download/UserFeedback` via a native Kotlin `MethodChannel`, with an Android 9 and below `WRITE_EXTERNAL_STORAGE (maxSdkVersion 28)` fallback.
- **SQLite Persistence & Owner Isolation:** `DatabaseService` (`sqflite`, schema v2 with `PRAGMA foreign_keys = ON`, `ON DELETE CASCADE`, and atomic transactions) behind `FeedbackRepository`. Every query filters by `owner_email`.
- **Biometric-Gated Safe CSV Export:** Bottom sheet triggered from the owner profile menu (`Export data`). Verifies fingerprint/face/device PIN before reading DB rows and builds an RFC-4180 UTF-8 BOM 5-column CSV with spreadsheet formula-injection neutralization (`'`).

---

## Screenshots
_Add device screenshots from `RMX5110` before final submission:_
- `[ ] Login screen (light & dark)`
- `[ ] User Details & owner profile sheet`
- `[ ] Bug Description with category chips`
- `[ ] Media Collection with thumbnails`
- `[ ] Thank You summary & countdown`
- `[ ] Export bottom sheet success state`

---

## Tech Stack
- **SDK & UI:** Flutter / Dart (`sdk ^3.10.4`), Material 3, `google_fonts: ^8.2.1` (`Inter`), `flutter_animate: ^4.5.2`, `flutter_svg: ^2.3.0` (`assets/images/google_g.svg`)
- **State Management:** `flutter_bloc: ^9.1.2`, `equatable: ^3.0.0`
- **DI & Routing:** `get_it: ^9.3.0`, `go_router: ^17.5.0`
- **Auth & Device:** `firebase_core: ^5.1.0`, `firebase_auth: ^7.0.1`, `google_sign_in: ^7.2.0`, `local_auth: ^3.0.2`, `device_info_plus: ^13.3.0`
- **Storage & Export:** `sqflite: ^2.4.2+1`, `path: ^1.9.1`, `image_picker: ^1.2.3`, `csv: ^8.0.0`, `intl: ^0.20.3`, Kotlin `MediaStore` `MethodChannel`

---

## Architecture & DI

```text
  UI Screens & Bottom Sheets (React to immutable BLoC states; dispatch BLoC events)
       │
       ├──► AuthBloc ──────────────────────────► AuthService (FirebaseAuth + GoogleSignIn v7)
       ├──► FeedbackFormBloc ──► FeedbackRepository (SqliteFeedbackRepository) ──► DatabaseService (sqflite)
       │                     ├──► DeviceService (device_info_plus)
       │                     └──► MediaService ──► MediaStoreChannel (Kotlin MethodChannel)
       ├──► ThankYouBloc (3s countdown timer + lifecycle pause/resume)
       └──► ExportBloc ──────► BiometricService (local_auth, biometricOnly: false)
                           ├──► FeedbackRepository ──► DatabaseService
                           └──► ExportService ───────► MediaStoreChannel

  Services & FeedbackRepository: lazySingletons in get_it (lib/core/di/service_locator.dart)
  BLoCs: factories in get_it
```

---

## Folder Structure

```text
lib/
├── main.dart                     # Global error handlers, Firebase init, DI setup, BlocObserver
├── app.dart                      # MultiBlocProvider, account-switch reset listener, MaterialApp.router
├── firebase_options.dart         # Public Firebase client config (FlutterFire CLI)
├── core/
│   ├── constants/                # db_constants.dart, route_names.dart
│   ├── di/                       # service_locator.dart (get_it)
│   ├── errors/                   # app_failure.dart
│   ├── router/                   # app_router.dart, page_transitions.dart
│   ├── theme/                    # app_colors, app_spacing, app_theme, app_typography
│   ├── utils/                    # app_bloc_observer, app_logger, validators
│   └── widgets/                  # Shared cards, inputs, step progress hero bar, sticky bottom bar
├── data/
│   ├── models/                   # biometric_auth_result, feedback_entry, media_item, submission_summary
│   ├── repositories/             # feedback_repository.dart, sqlite_feedback_repository.dart
│   └── services/                 # auth, biometric, database, device, export, media, media_store_channel
└── features/
    ├── auth/                     # AuthBloc + Google Login hero UI & inline error banner
    ├── user_details/             # Step 1 form, greeting, entries-today chip, owner profile sheet
    ├── bug_description/          # Step 2 form, category chips, tips hint, live char counters
    ├── media_collection/         # Step 3 dashed upload card, Camera/Gallery/Video sheet, grid
    ├── thank_you/                # ThankYouBloc 3s circular countdown, confetti, summary card
    ├── feedback_form/            # Shared FeedbackFormBloc + atomic submission/media/validation helpers
    └── export/                   # ExportBloc + biometric-gated CSV step tracker bottom sheet
```

---

## Firebase Setup & Build Notes
1. Create a Firebase project and enable **Authentication -> Sign-in method -> Google**.
2. Register Android package `com.example.user_feedback_app` and add your debug/release **SHA-1** and **SHA-256** fingerprints (`cd android && ./gradlew signingReport`).
3. Run `flutterfire configure` to populate `lib/firebase_options.dart` and `android/app/google-services.json`.
4. **Public Firebase Config & Signing:** `google-services.json` and `firebase_options.dart` hold public Firebase client identifiers (excluded from `.gitignore` in template or kept locally here without any keystores/service accounts). Release builds in `android/app/build.gradle.kts` currently sign with the **debug keystore** so registered SHA-1/SHA-256 fingerprints allow Google Sign-In in both debug and release APKs without `ApiException 10`.

---

## How to Run, Test & Build

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```

### How to Test Export
1. Sign in with Google on an Android device with a configured fingerprint/PIN lock.
2. Submit at least one feedback entry (optionally attach images/videos).
3. Tap the top-right owner avatar in **User Details** -> **Export data**.
4. Tap **Export to CSV**, pass biometric/PIN authentication, and inspect `Download/UserFeedback/feedback_export_<timestamp>.csv` in Files or Google Sheets.

---

## Permissions Explained
- `INTERNET`: Firebase Authentication and Google Sign-In.
- `USE_BIOMETRIC`: Biometric/device-credential export gate via `local_auth`.
- `CAMERA`: Camera capture option in `image_picker` (gallery/video uses Android Photo Picker on API 33+ without broad gallery permissions).
- `WRITE_EXTERNAL_STORAGE (maxSdkVersion="28")`: Fallback file write into public `Downloads/UserFeedback` on Android 9 and below.

## Known Limitations
- **Android-first:** `MediaStore` export and device model lookup target Android; iOS/desktop native export is not implemented.
- **Android 9 fallback untested on hardware:** The API <= 28 write path was checked by code review while physical device testing ran on Android 16 (`RMX5110`).
- **Local-only storage & process death:** Saved entries persist in SQLite across restarts, whereas in-progress unsaved form fields reset if Android kills the process mid-form.
