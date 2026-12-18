# PlanMates – Friends Activity Planner

PlanMates is an Android app, built with Flutter, for planning outings with friends.
Users create plans, invite friends with a code, vote on dates, share ideas
and see recent activity.

* **Package name:** `com.arkam.planmates`
* **Backend:** Firebase Authentication (Email/Password) and Cloud Firestore
* **State management:** Riverpod · **Navigation:** go_router ·
  **Offline cache:** Hive

## Main features

* Sign up / sign in, with Terms and Conditions acceptance
* Create, edit, cancel and complete plans (public or private)
* Invite friends with an invite code; find public plans on Explore
* Vote on candidate dates, with a deadline and a final results box
* Ideas for each plan
* Notification bell with an unread badge
* Works offline using a local cache, and syncs when back online
* Android back button returns to the previous tab before closing the app

## Getting started

> The project is **not connected to Firebase yet**. Follow
> **[FIREBASE_SETUP.md](FIREBASE_SETUP.md)** first.

Short version (Windows, in this folder):

```
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
flutterfire configure --project=YOUR_PROJECT_ID --platforms=android --android-package-name=com.arkam.planmates
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
flutter pub get
flutter run
```

Replace `YOUR_PROJECT_ID` with your Firebase Project ID.

## Useful commands

| Command | What it does |
|---|---|
| `flutter pub get` | Download packages |
| `flutter analyze` | Check the code for problems |
| `flutter test` | Run the automated tests |
| `flutter run` | Run a debug build on a phone or emulator |
| `flutter build apk --release` | Build the signed release APK (needs `android/key.properties`) |

## Project structure

```
lib/
  app/            router and theme
  core/           helpers (connectivity, errors, formatters)
  data/
    models/       data classes
    datasources/  remote (Firebase) and local (Hive)
    repositories/ data access for the app
  viewmodels/     Riverpod providers (app state)
  views/          screens and widgets
test/             automated tests
firestore.rules   Firestore security rules
```

## More information

* [FIREBASE_SETUP.md](FIREBASE_SETUP.md): step-by-step Firebase, run and
  release-build guide
* [CLIENT_HANDOVER.md](CLIENT_HANDOVER.md): ownership, signing, important files
  and remaining manual steps
