# PlanMates: Client Handover

This folder is the complete PlanMates source code, prepared for its new
owner, **Arkam**. It is not connected to any Firebase project or signing key.
You connect your own by following [FIREBASE_SETUP.md](FIREBASE_SETUP.md).

## 1. Ownership and package identity

| Item | Value |
|---|---|
| App name | PlanMates (Friends Activity Planner) |
| Owner | Arkam |
| Android package name / applicationId | `com.arkam.planmates` |
| Android namespace | `com.arkam.planmates` |
| Kotlin main activity | `android/app/src/main/kotlin/com/arkam/planmates/MainActivity.kt` |
| iOS bundle ID (iOS is not configured; kept consistent only) | `com.arkam.planmates` |
| Version | `1.0.0+1` (set in `pubspec.yaml`) |

The package name is permanent once the app is published on Google Play, so
keep `com.arkam.planmates`.

## 2. Required software

| Software | Version | Used for |
|---|---|---|
| Flutter SDK | 3.41 or newer (Dart 3.11.4 or newer) | Building and running the app |
| Android Studio | Latest stable | Android SDK, emulator, Java 17 (`jbr`), `keytool` |
| Node.js | LTS | Needed by the Firebase CLI |
| Firebase CLI (`firebase-tools`) | Latest | Logging in, deploying Firestore rules |
| FlutterFire CLI (`flutterfire_cli`) | Latest | Creating the Firebase configuration files |

Installation commands are in FIREBASE_SETUP.md, Steps 1–4.

## 3. Firebase ownership and configuration

* The app uses **Firebase Authentication (Email/Password)** and
  **Cloud Firestore** (collections `users` and `plans`).
* This handover contains **no Firebase project settings**. These files
  were left out on purpose and must be created for **your** Firebase project:
  * `lib/firebase_options.dart`: currently a **placeholder**. Until it is
    replaced, the app stops at start-up with the message
    "Firebase is not configured yet".
  * `android/app/google-services.json`: **not included**. The Android build
    needs it.
* `firebase.json` contains only the setting that points the Firebase CLI to
  `firestore.rules`.
* `firestore.rules` (the security rules) is included **unchanged** and must
  be deployed to your project.
* The Firebase start-up code in `lib/main.dart` is unchanged.
* Your new Firebase project starts **empty**: no users or plans are carried
  over from earlier test versions.

How to set it up: FIREBASE_SETUP.md, Steps 5–11.

## 4. Android signing ownership

* Release APKs must be signed with **your own** key. No keystore
  (`.jks`) or `key.properties` file is included.
* `android/app/build.gradle.kts` reads the signing details from
  `android/key.properties`.
* A template is provided: `android/key.properties.example`.
* **Debug builds** (`flutter run`, `flutter build apk --debug`) work without
  any signing key.
* **Release builds** stop with the message
  `android/key.properties is missing - release signing is required.` until you
  create your key. This is on purpose, so a release is never signed with a
  debug key by mistake.

How to create the key: FIREBASE_SETUP.md, Step 15.

## 5. How to run the app

In the project folder, after finishing the Firebase setup:

```
flutter pub get
flutter devices
flutter run
```

## 6. How to build a release APK

After creating your signing key (FIREBASE_SETUP.md, Step 15):

```
flutter clean
flutter pub get
flutter build apk --release
```

Output: `build\app\outputs\flutter-apk\app-release.apk`

## 7. Important files and folders

| Path | What it contains |
|---|---|
| `lib/main.dart` | App start: Firebase, offline cache and the app widget |
| `lib/app/` | Router (pages and tabs) and theme (colours, text styles) |
| `lib/core/` | Small helpers: connectivity, errors, date/number formatters |
| `lib/data/models/` | Data classes, for example `Plan` and user models |
| `lib/data/datasources/` | Where data comes from: `remote` (Firebase) and `local` (Hive cache) |
| `lib/data/repositories/` | Combines the data sources for the rest of the app |
| `lib/viewmodels/` | Riverpod providers that hold the app's state |
| `lib/views/screens/` | All screens (auth, home, explore, plans, plan details, voting, profile…) |
| `lib/views/widgets/` | Shared UI widgets |
| `lib/firebase_options.dart` | **Placeholder**: created by `flutterfire configure` |
| `assets/` | Images, app icon and DM Sans fonts |
| `test/` | Automated tests (`flutter test`) |
| `firestore.rules` | Firestore security rules |
| `firebase.json` | Firebase CLI settings |
| `android/app/build.gradle.kts` | Android package name, SDK versions and signing |
| `android/key.properties.example` | Template for your signing settings |
| `pubspec.yaml` | Dependencies, assets, fonts, version number |

## 8. Manual setup still required

These steps can only be done by the owner, with the owner's own accounts:

1. Install the required software (Section 2).
2. Create your Firebase project, enable Email/Password, create Firestore
   (FIREBASE_SETUP.md, Steps 5–8).
3. Run `flutterfire configure` to create `lib/firebase_options.dart` and
   `android/app/google-services.json` (Step 9).
4. Deploy `firestore.rules` (Step 11).
5. Create your release keystore and `android/key.properties` (Step 15).
6. Complete the Terms and Conditions (Section 10 below).

## 10. Terms and Conditions: details to confirm before release

The Terms and Conditions are in `lib/views/screens/auth/terms_sheet.dart`.
They describe only what the app really does. Five details are marked as
placeholders at the top of that file; replace each `[...]` value:

| Constant | What to enter |
|---|---|
| `termsOwnerName` | The person or business that provides PlanMates |
| `termsContactEmail` | The email address users should contact (questions, account deletion) |
| `termsLastUpdated` | The date the final terms take effect |
| `termsGoverningLaw` | The country / jurisdiction whose laws apply |
| `termsPrivacyPolicy` | A link to (or the name of) the Privacy Policy |

Also decide:

* **Privacy Policy.** The app stores names, email addresses and plan
  details in Firebase. A separate Privacy Policy is normally expected, and
  Google Play requires a privacy policy link for apps that handle personal
  data. It is not included and must be written for your project.
* **Account deletion.** The app has no "delete account" option; the terms
  ask users to contact you. Google Play requires apps that let users create
  accounts to offer a way to request account deletion (in the app and via a
  web link). Decide how you will handle this.
* **Record of acceptance.** Users must tick the box before an account is
  created, but the app does not save *when* they accepted or *which version*
  they accepted. If you need that record, it requires a small change to the
  sign-up code and to `firestore.rules`.

The terms are a starting point written from the app's features. They are
**not legal advice**; have them reviewed by a qualified legal professional.

## 9. Checks done before handover

* Android package name is `com.arkam.planmates` everywhere (Gradle namespace,
  applicationId, Kotlin package and folder).
* No earlier developer names, Firebase project IDs, signing keys or
  passwords are included.
* `flutter analyze` and `flutter test` were run on this folder.
