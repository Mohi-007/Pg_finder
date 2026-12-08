# PG Finder — Project Report

## 1. Objective
Deliver a production-quality Flutter mobile application (`PG Finder`) for Android and iOS enabling Users to discover, filter, score, favourite, and compare Paying Guest (PG) accommodations, and enabling PG Owners to register, publish, edit, and monitor aggregate interest in their listings.

## 2. Architecture & Modules Implemented
- **Clean Architecture + Provider**: Separated into `models/`, `services/`, `providers/`, `screens/`, `widgets/`, `theme/`, and `utils/`.
- **Authentication & Role Isolation**: Separate User and PG Owner registration and profiles, input validation, password reset, profile editing, and logout. Passwords are handled by Firebase Auth (and salted hashes in offline demo fallback mode — never plaintext).
- **User Experience**:
  - **Home**: GPS location detection, area/city search, quick location chips, daily motivational quote card, Match Score badges, and empty states.
  - **All PG**: Live search + persistent filters (gender, AC/Non-AC, food, sharing, max rent) + favourite & compare actions.
  - **Favourites & Compare**: Save/remove PGs and compare 2+ PGs side-by-side with lowest-rent highlighting.
  - **PG Detail**: Image gallery carousel with page indicator, Google Map + external Maps deep link, call/email actions, all features & amenities.
- **Owner Experience**:
  - **Home**: Daily quote card + full listing management (Add, Edit, Show/Hide visibility, Delete) with GPS/geocoded coordinates and multi-photo support.
  - **Favourites**: Aggregate favourite counts only (never exposes user identities or personal info).
- **Notifications & Home-Screen Widget**:
  - FCM topic `all_users` subscription + deep-link navigation to `PgDetailScreen` on notification tap + Cloud Function (`functions/index.js`).
  - Daily 8:00 AM local quote notification (`flutter_local_notifications` with exact/inexact alarm handling).
  - Native Android Home-Screen Widget (`PgQuoteWidgetProvider.kt`, `pg_quote_widget.xml`, `pg_quote_widget_info.xml`) powered by `home_widget`.

## 3. External Credentials & Platform Requirements
- **Firebase Project**: `google-services.json`, `GoogleService-Info.plist`, and `flutterfire configure` (`lib/firebase_options.dart`) are required to switch from offline demo fallback to live cloud Auth/Firestore/Storage/FCM.
- **Google Maps API Key**: Required in `android/app/src/main/AndroidManifest.xml` (and `ios/Runner/AppDelegate.swift`) for live map tile rendering.
- **Firebase Cloud Functions**: `functions/index.js` must be deployed via `firebase deploy --only functions` for server-side push broadcasts to `all_users`.
- **iOS Build & Optional iOS Widget**: Requires macOS, Xcode, and an Apple Developer account (APNs key for push notifications, WidgetKit extension for iOS home widget).

## 4. Verification Summary
- Static analysis (`flutter analyze`) and automated unit/widget tests (`flutter test`) cover validators, Match Score ranking, daily quotes, PG cards, role selection, and side-by-side PG comparison.
- Release Android APK compiled cleanly via `flutter build apk --release`.
