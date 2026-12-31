# Qamber FreelanceHub

Qamber FreelanceHub is a Flutter application foundation for connecting clients and freelancers. It currently includes Firebase initialization, email and password authentication, and the authentication screens.

## Requirements

- Flutter SDK with Dart 3.14.4 or later, within the constraint in `pubspec.yaml`
- Android Studio or another configured Flutter target
- Access to the Firebase project `qamber-workspace`
- Email and password sign-in enabled in Firebase Authentication

## Firebase configuration

The app initializes Firebase from `lib/firebase_options.dart`. Android also uses `android/app/google-services.json`. These are Firebase client configuration files required by the current application and are intentionally retained in version control. Keep both pointed at `qamber-workspace`.

Do not add Firebase service account credentials, private signing keys, passwords, or other server secrets to the repository. Store local signing and environment values in ignored local files.

## Owner configuration (optional)

The app can seed a demo portfolio and show a verification prompt for a single
owner account. That account is supplied at build time and is never stored in
source or committed to the repository:

```shell
flutter run --dart-define=OWNER_EMAIL=you@example.com
flutter build apk --dart-define=OWNER_EMAIL=you@example.com
```

Replace `you@example.com` with the owner's address at build time, injected from
your CI secret store or local environment rather than hardcoded. When
`OWNER_EMAIL` is not provided (or is empty), owner-specific seeding and the
owner-only prompt are disabled. See `lib/services/profile_service.dart` for
the exact behavior.

Profile documents seeded before this change may still contain the previous demo
information. The app does not modify or delete existing Firestore data; any such
documents require a separate, manually reviewed cleanup or migration.

## Setup and run

From the project root, install dependencies and start the app on a configured target:

```shell
flutter pub get
flutter run
```

## Checks

Run static analysis and the widget tests with:

```shell
flutter analyze
flutter test
```

The current widget test covers the Welcome screen without requiring a live Firebase connection.

## Current scope

Authentication supports signup, login, logout, and password reset through Firebase Authentication. Client and Freelancer are selectable during signup. Account profiles and role persistence are not implemented yet.
