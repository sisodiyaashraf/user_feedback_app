# User Feedback Application

A Flutter Android application where an authenticated device owner collects structured bug feedback (contact details, issue description, and optional media attachments) into a local SQLite database and exports all records to CSV after biometric or device credential authentication.

---

## Setup Instructions

### 1. Prerequisites
- Flutter SDK (`3.38+` / Dart `3.10+`)
- Android SDK (`minSdk 24+`)
- A Firebase project with **Authentication -> Google Sign-In** enabled

### 2. Firebase & Google Sign-In Configuration
1. Create or open a project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication -> Sign-in method -> Google**.
3. Register an Android app with package name `com.example.user_feedback_app`.
4. Add your **SHA-1** and **SHA-256** signing fingerprints in Firebase Project Settings:
   ```bash
   cd android
   ./gradlew signingReport
   ```
   Copy the `debug` (and `release`, if applicable) `SHA1` and `SHA256` keys into Firebase Console -> Android App -> Add fingerprint.
5. Configure Firebase using **one** of the following:
   - **Recommended:** Run `flutterfire configure` (`dart pub global activate flutterfire_cli`) to generate `lib/firebase_options.dart` and download `android/app/google-services.json`.
   - **Manual:** Download `google-services.json` from Firebase Console and place it at `android/app/google-services.json`.
6. The Gradle plugin in `android/app/build.gradle.kts` automatically applies `com.google.gms.google-services` whenever `android/app/google-services.json` is present.

> **Security Note (`.gitignore`):** `android/app/google-services.json`, `lib/firebase_options.dart`, `android/key.properties`, `*.jks`, and `*.keystore` are excluded in `.gitignore` so API keys and signing keystores are never committed to version control.

---

## Running & Testing

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

---

## Folder Structure

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/        # db_constants.dart, route_names.dart
│   ├── di/               # service_locator.dart (get_it)
│   ├── router/           # app_router.dart, page_transitions.dart
│   ├── theme/            # app_colors.dart, app_spacing.dart, app_theme.dart, app_typography.dart
│   ├── utils/            # app_bloc_observer.dart, validators.dart
│   └── widgets/          # animated_primary_button.dart, inline_error_banner.dart, responsive_body.dart, step_progress_bar.dart
├── data/
│   ├── models/           # biometric_auth_result.dart, feedback_entry.dart, media_item.dart
│   └── services/         # auth_service, biometric_service, database_service, device_service, export_service, media_service, media_store_channel
└── features/
    ├── auth/             # AuthBloc + Google Login screen
    ├── user_details/     # Step 1 screen, form, device chip, owner app-bar menu
    ├── bug_description/  # Step 2 screen and multi-line bug form
    ├── media_collection/ # Step 3 screen, picker chips, animated thumbnail grid
    ├── thank_you/        # ThankYouBloc countdown + CustomPainter checkmark
    ├── feedback_form/    # Shared FeedbackFormBloc across the multi-step flow
    └── export/           # ExportBloc + biometric-gated CSV export screen
```

---

## Packages Used

| Package | Purpose |
| :--- | :--- |
| `firebase_core`, `firebase_auth`, `google_sign_in` | Device owner authentication |
| `flutter_bloc`, `equatable` | Predictable BLoC state management & immutable states |
| `get_it` | Dependency injection (services as lazy singletons, BLoCs as factories) |
| `go_router` | Declarative routing, auth redirect guard, fade+slide transitions |
| `sqflite`, `path` | Local relational SQLite database (`feedback` & `media` tables) |
| `image_picker` | Gallery image, camera capture, and video picking |
| `local_auth` | Biometric prompt with device PIN/password fallback |
| `device_info_plus` | Automatic `"Brand Model (Android X)"` detection |
| `csv`, `intl` | RFC-4180 CSV encoding and export timestamp formatting |
| `flutter_animate`, `google_fonts` | Staggered UI animations and `Inter` typography |
| `sqflite_common_ffi` *(dev)* | Host VM unit testing for SQLite queries and constraints |

> MediaStore scoped-storage writes (`Downloads/UserFeedback` for media and `Downloads/feedback_export_<timestamp>.csv` for CSV) are implemented via a native Kotlin `MethodChannel` in `MainActivity.kt`.

---

## Screen Flow

```text
  [App Launch]
       │
       ├── Unauthenticated ──► [/login: Google Sign-In]
       │                              │ (Success)
       ▼                              ▼
  [/user-details: Step 1 of 3] ◄──────┘
       │   ├── AppBar Menu ──► [/export] ──► Biometric / PIN Auth ──► CSV in Downloads
       │   └── AppBar Menu ──► Sign Out ──► [/login]
       │
       ▼ (Valid Name, Email, Contact)
  [/bug-description: Step 2 of 3]  (Back preserves state)
       │
       ▼ (Valid Title & Min 10-char Description)
  [/media: Step 3 of 3]            (Back preserves state)
       │
       ▼ (Submit -> MediaStore + SQLite; Retry on failure)
  [/thank-you]  (CustomPainter Checkmark + 3s Countdown -> Resets Form)
       │
       └──────────────────────────► [/user-details]
```
