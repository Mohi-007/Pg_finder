# PG Finder — Production Flutter App

Find and list Paying Guest (PG) accommodations with location detection & search, PG Match Score ranking, favourites & side-by-side comparison, Google Maps, FCM topic notifications, daily motivational quotes, dark mode, and an Android home-screen widget.

## Features Implemented

### Roles & Authentication
- **Role-based Auth**: Separate **User** and **PG Owner** registration flows, email/password validation, password reset, role-specific profile view & editing, and logout. Passwords are never stored in plaintext.
- **User Registration**: Name, DOB, email, address, 10-digit phone, gender, occupation (`Student` → college/school, course, year; `Employee` → company, experience) + Match Score preferences.
- **PG Owner Registration**: Owner info + initial PG listing (PG name, phone, email, address & map coordinates via GPS or address lookup, rent range, gender category, multiple sharing types, AC/Non-AC, food preference, amenities, description, and multiple photos).

### User Navigation (Bottom Nav)
1. **Home**: Auto-detects GPS location, shows nearby PGs ranked by Match Score + distance, includes location search & quick area chips, displays today's motivational quote, and shows a clear empty state when no PG exists nearby.
2. **All PG**: Live search + persistent filters (gender category, AC/Non-AC, food, sharing type, max rent) + favourite & multi-select compare actions; switch to map markers to browse listings.
3. **Roommates**: Explicit opt-in profiles, area/budget matching, phone sharing only after consent, and profile removal.
4. **Favourites**: Save/remove PGs and select 2 or more PGs for side-by-side comparison.
5. **Profile**: View & edit all user details and Match Score preferences, toggle Dark Mode, and logout.

### Owner Navigation (Bottom Nav)
1. **Home**: Displays today's motivational quote and all owner PG listings with **Add New PG**, **Edit Listing**, **Show/Hide Visibility**, and **Delete Listing** actions.
2. **Favourites**: Displays only aggregate favourite counts (total and per-listing) — never reveals user identities or personal information.
3. **Profile**: View & edit owner profile, toggle Dark Mode, and logout.

### Creative & Platform Features
- **PG Match Score (0–100%)**: Ranks listings by rent budget (30%), preferred gender category (25%), food preference (15%), AC preference (15%), and sharing types (15%).
- **Ratings & Reviews**: Signed-in users can leave one editable 1–5-star review per PG; Firestore rules validate ownership and input limits.
- **Share a PG**: Share a listing summary with a direct map link.
- **PG of the Week**: A date-stable rotating weekly listing highlight, prioritizing popular listings.
- **Daily Motivational Quote**: One deterministic quote per date on both dashboards + a rolling 30-day queue of date-specific offline 8:00 AM local notifications.
- **Android Home-Screen Widget**: Native Kotlin `PgQuoteWidgetProvider` + XML layout (`pg_quote_widget.xml`) synced via `home_widget` that displays today's quote and opens the app when tapped.
- **New PG Push Notifications**: Subscribes users to FCM topic `all_users`; tapping notifications deep-links directly to `PgDetailScreen`. Includes `functions/index.js` Cloud Function trigger for Firebase deployment.
- **Bundled Visual Assets**: App icon (`pg_finder_app_icon.png`), banner, role illustrations, and PG photos loaded reliably via `SmartPgImage` across asset, file, and network sources.
- **Optional Offline Demo Fallback**: When Firebase placeholder keys are still present (`AppEnv.isFirebaseReady == false`), the app runs cleanly against seeded local data (`SharedPreferences` with salted password hashes) so all screens and flows can be tested immediately.

## Project Structure

```text
pg_finder/
  lib/
    main.dart
    firebase_options.dart          # Replace with `flutterfire configure`
    theme/app_theme.dart
    models/user_model.dart, pg_model.dart
    providers/auth_provider.dart, pg_provider.dart, favourite_provider.dart, theme_provider.dart
    services/
      auth_service.dart, pg_service.dart, favourite_service.dart,
      notification_service.dart, quote_service.dart, local_store_service.dart, seed_data.dart
    screens/
      auth/ (login_screen, register_role_screen, register_user_screen, register_owner_screen)
      user/ (user_shell, home_screen, all_pg_screen, roommate_finder_screen, favourites_screen)
      owner/ (owner_shell, owner_home_screen, add_edit_pg_screen, owner_favourites_screen)
      common/ (pg_detail_screen, compare_screen, profile_screen, edit_profile_screen)
    widgets/ (pg_card, pg_form_fields, smart_pg_image, pg_reviews_section, quote_card, empty_state, loading_overlay)
    utils/ (constants, match_score, featured_pg, validators)
  android/app/src/main/
    kotlin/com/pgfinder/pg_finder/PgQuoteWidgetProvider.kt
    res/layout/pg_quote_widget.xml
    res/xml/pg_quote_widget_info.xml
    res/drawable/widget_bg.xml
  assets/
    quotes.json
    images/branding/, illustrations/, pg_photos/, icons/, ui/
  functions/index.js               # Cloud Function for `all_users` FCM push on new PG
  firestore.rules                  # Secure Firestore rules
  firestore.indexes.json           # Composite indexes for `pgs` queries
```

## Firebase & Maps Setup (Required External Credentials)

1. Create a Firebase project in [Firebase Console](https://console.firebase.google.com).
2. Add an Android app (`com.pgfinder.pg_finder`) and download `google-services.json` into `android/app/`. The matching Android config is local and git-ignored.
3. Add an iOS app (`com.pgfinder.pgFinder`) and download `GoogleService-Info.plist` into `ios/Runner/` (requires macOS + Xcode + Apple Developer account for device/APNs/iOS widget).
4. For Chrome/web, register a separate **Web app** in the same Firebase project. Then run FlutterFire CLI for Android, iOS, and web so `lib/firebase_options.dart` contains a web app ID. The Android `google-services.json` alone does not configure Firebase for Chrome; without web options the browser runs in offline demo mode and roommate discovery is unavailable.
5. In Firebase Console, open **Authentication → Get started → Sign-in method** and enable **Email/Password**. This initializes the Authentication config required by account registration and login. Also enable **Cloud Firestore**, **Firebase Storage**, and **Cloud Messaging**.
6. Run FlutterFire CLI to populate `lib/firebase_options.dart`:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,ios,web
   ```
7. Install Cloud Functions dependencies and deploy Firestore rules, indexes, and the Cloud Function (`functions/index.js`):
   ```bash
   cd functions
   npm install
   cd ..
   firebase deploy --only firestore:rules,firestore:indexes,functions
   ```
   The Firebase CLI alias targets `pg-finder-de6c3`. Deploying requires a valid Firebase login, Cloud Functions billing, and the required Firebase APIs. The app subscribes devices to `all_users`; the `onPgCreated` function broadcasts details when a visible PG is added.
8. Enable **Maps SDK for Android** in Google Cloud Console, then set `MAPS_API_KEY=...` in the ignored `android/local.properties` file (or provide it as an environment variable when building). Restrict the key to the Android package and signing certificate. iOS must be configured separately with `GMSServices.provideAPIKey(...)`; the web build uses external Maps links until a Maps JavaScript API key is configured.

The Android Google Services plugin is applied when `android/app/google-services.json` exists. Download this file from Firebase and run FlutterFire configuration before using live Firebase features. Quotes come from the bundled list; no quote API key is required.

## Demo Accounts

| Role | Email | Password |
|------|-------|----------|
| User | `user@pgfinder.demo` | `Demo@123` |
| Owner | `owner@pgfinder.demo` | `Demo@123` |

These demo accounts are available only in offline demo mode. With Firebase configured, create an account from the registration screen or sign in with a Firebase account that already has a PG Finder profile.

## Build & Run Commands

```bash
cd pg_finder
flutter pub get
flutter analyze
flutter test
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```
