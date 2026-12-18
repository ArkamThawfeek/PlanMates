# PlanMates: Firebase and Build Setup (Windows)

This guide connects PlanMates to **your own** Firebase project and builds the
Android app on **your own** PC.

| Item | Value |
|---|---|
| App name | PlanMates |
| Android package name | `com.arkam.planmates` |
| Firebase services used | Authentication (Email/Password), Cloud Firestore |
| Platform | Android |

> **Important:** a new Firebase project starts with an **empty** database.
> It does **not** contain any users, accounts or plans from earlier test
> versions of the app. Every user must register again in your project.

Wherever this guide says **`YOUR_PROJECT_ID`**, use your own Firebase
**Project ID**. You can find it in the Firebase console under
**Project settings → General → Project ID** (for example `planmates-arkam`).
The Project ID can be different from the project *name*.

Run every command in **Command Prompt** or **PowerShell**. If a step says to
run it "in the project folder", open the terminal in the `PlanMates` folder,
the folder that contains `pubspec.yaml`.

---

## Step 1: Install the Flutter SDK and Android Studio

1. Download the Flutter SDK (stable channel, **3.41 or newer**) from
   https://docs.flutter.dev/get-started/install/windows and unzip it to a
   simple folder, for example `C:\flutter`. Don't use `C:\Program Files`.
2. Add `C:\flutter\bin` to your Windows **PATH**: Start → "Edit the system
   environment variables" → Environment Variables → Path → New.
3. Install **Android Studio** from https://developer.android.com/studio.
   Open it once and let it install the **Android SDK**, **Android SDK
   Platform-Tools** and **Android SDK Command-line Tools**. You can add the
   command-line tools from Settings → Languages & Frameworks → Android SDK →
   SDK Tools.
4. Close and reopen the terminal, then run:

   ```
   flutter --version
   flutter doctor --android-licenses
   flutter doctor
   ```

   Accept all licences. `flutter doctor` must show a ✓ for **Flutter** and
   **Android toolchain**. You don't need the Visual Studio, Chrome or Xcode
   lines for this app.

## Step 2: Install Node.js

Install the **LTS** version from https://nodejs.org. Then check it:

```
node --version
npm --version
```

## Step 3: Install the Firebase CLI

```
npm install -g firebase-tools
firebase --version
```

## Step 4: Install the FlutterFire CLI

```
dart pub global activate flutterfire_cli
flutterfire --version
```

If `flutterfire` is not recognised, add this folder to your **PATH** and
reopen the terminal:

```
%LOCALAPPDATA%\Pub\Cache\bin
```

## Step 5: Create your Firebase project

1. Open https://console.firebase.google.com and sign in with **your own**
   Google account.
2. Click **Create a project** and enter a name, for example `PlanMates`.
3. Google Analytics is optional; the app does not use it.
4. When the project is ready, write down the **Project ID** from
   **Project settings**. This is your `YOUR_PROJECT_ID`.

## Step 6: Register the Android app (`com.arkam.planmates`)

The `flutterfire configure` command in **Step 9** registers the Android app
for you. If you prefer to do it by hand first:

1. In the Firebase console, open **Project overview → Add app → Android**.
2. Android package name: **`com.arkam.planmates`** (it must match exactly).
3. App nickname: `PlanMates` (optional). You can leave the SHA-1 empty.
4. Click **Register app**. You can skip the download of
   `google-services.json`, because Step 9 creates it in the right place.

## Step 7: Enable Email/Password sign-in

1. Go to **Build → Authentication → Get started**.
2. Open the **Sign-in method** tab and choose **Email/Password**.
3. Switch on **Enable** (the first switch only) and click **Save**.

## Step 8: Create the Firestore database

1. Go to **Build → Firestore Database → Create database**.
2. Choose a location close to your users, for example `asia-south1`
   (Mumbai). **You cannot change the location later.**
3. Choose **Start in production mode** and click **Create**.
   The app's own security rules replace the default rules in Step 11.

## Step 9: Connect the app to your Firebase project (FlutterFire)

In the project folder, log in to Firebase with **your** Google account:

```
firebase logout
firebase login
firebase projects:list
```

Your project must appear in the list. Then run (one line, replace
`YOUR_PROJECT_ID`):

```
flutterfire configure --project=YOUR_PROJECT_ID --platforms=android --android-package-name=com.arkam.planmates
```

* If it asks whether to overwrite `lib/firebase_options.dart`, answer **yes**.
* If it asks to update `android/build.gradle` or other Gradle files, answer
  **yes**. The Google Services plugin is already set up, so nothing important
  changes.

## Step 10: Check the generated files

Step 9 creates or updates these files:

| File | What it is |
|---|---|
| `lib/firebase_options.dart` | Firebase settings used by `main.dart` |
| `android/app/google-services.json` | Firebase settings used by the Android build |
| `firebase.json` | FlutterFire and Firebase CLI settings |

Check them:

1. Open `lib/firebase_options.dart`. It should now say
   `// File generated by FlutterFire CLI.` and contain your `projectId`.
   It must **not** contain the word `PLACEHOLDER` any more.
2. Check that `android/app/google-services.json` exists and its
   `"package_name"` is `com.arkam.planmates`.
3. Open `firebase.json` and make sure this part is still there. Add it
   back if it is missing:

   ```json
   "firestore": {
     "rules": "firestore.rules"
   }
   ```

> These files hold *client configuration* (project ID, app ID, API key).
> They are not passwords: Firebase protects the data with the security rules
> from Step 11. Still, keep them for your own project only.

## Step 11: Deploy the Firestore security rules

The file `firestore.rules` holds the app's security rules. Upload it:

```
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
```

You should see `Deploy complete!`. In the console, **Firestore Database →
Rules** should now start with `// PlanMates – Cloud Firestore security rules`.

You don't need to create any Firestore indexes. The collections `users` and
`plans` are created automatically the first time the app saves data.

## Step 12: Download the packages

```
flutter pub get
```

## Step 13: Run the app on a phone or emulator

1. **Phone:** turn on Developer options and **USB debugging**, connect the
   USB cable and accept the "Allow USB debugging?" prompt on the phone.
   **Emulator:** in Android Studio, open **Device Manager** and start a
   virtual device (API 23 or newer).
2. Check that Flutter can see it:

   ```
   flutter devices
   ```

3. Run the app (a debug build; no signing key needed):

   ```
   flutter run
   ```

   If you have more than one device, use `flutter run -d DEVICE_ID`, with an
   ID from `flutter devices`. The first build can take 10 to 15 minutes.

## Step 14: Test that Firebase works

| Test | What to do | Where to check |
|---|---|---|
| Registration | Open **Sign up**, fill in the form, tick *I agree to the Terms and Conditions* and tap **Create Account** | Firebase → **Authentication → Users** lists the new email |
| Firestore user | (happens automatically after registration) | Firebase → **Firestore Database → Data** → `users` → a document with your user ID |
| Login | Sign out from **Profile**, then sign in with the same email and password | You reach the Home screen |
| Plan creation | Tap the **+** tab, fill in a plan and save | Firestore → `plans` → a new document |

If any of these fail, see **Troubleshooting** at the end.

## Step 15: Create your own release signing key

A release APK must be signed with **your own** key. You create it once and
keep it safe for the life of the app. If you lose it, you can't publish
updates to the same app.

1. Create a folder for the key **outside** the project, for example `C:\keys`.
2. Run (one line; `keytool` comes with Android Studio):

   ```
   "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore C:\keys\planmates-upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

   Choose a strong password and answer the questions (name, organisation,
   city, country). Write the password down somewhere safe.
3. In the project, copy `android\key.properties.example` to
   `android\key.properties`:

   ```
   copy android\key.properties.example android\key.properties
   ```

4. Open `android\key.properties` and fill in your values:

   ```
   storePassword=the password you chose
   keyPassword=the password you chose
   keyAlias=upload
   storeFile=C:/keys/planmates-upload-keystore.jks
   ```

   Use forward slashes `/` in `storeFile`.

> **Never** share, email or upload `key.properties` or the `.jks` file.
> Both are already listed in `.gitignore`. Back up the `.jks` file and the
> password in a safe place.

## Step 16: Build the release APK

```
flutter clean
flutter pub get
flutter build apk --release
```

The signed APK is saved here:

```
build\app\outputs\flutter-apk\app-release.apk
```

Install it on a connected phone with:

```
flutter install --release
```

Or copy the APK to the phone and open it. You may need to allow "Install
unknown apps".

---

## Troubleshooting

| Message or problem | Fix |
|---|---|
| App closes at start-up with `Firebase is not configured yet` | `lib/firebase_options.dart` is still the placeholder. Do **Step 9**. |
| Build error `File google-services.json is missing` | Do **Step 9**; it creates `android/app/google-services.json`. |
| `No matching client found for package name 'com.arkam.planmates'` | The Android app in Firebase has a different package name. Register `com.arkam.planmates` (Step 6) and run Step 9 again. |
| `PERMISSION_DENIED` / "Missing or insufficient permissions" | The rules were not deployed. Do **Step 11**. |
| Sign-up fails with `operation-not-allowed` or `CONFIGURATION_NOT_FOUND` | Email/Password is not enabled. Do **Step 7**. |
| `android/key.properties is missing - release signing is required.` | You ran a **release** build without a key. Do **Step 15**, or use `flutter run` / `flutter build apk --debug` for testing. |
| `Keystore file ... not found` | The `storeFile` path in `android\key.properties` is wrong. Use the full path with `/`. |
| `flutterfire` or `firebase` is not recognised | Reopen the terminal; check the PATH entries in Steps 3–4. |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | An older PlanMates signed with a different key is on the phone. Uninstall it first. |
| Java version errors during the build | Point Flutter at Android Studio's Java: `flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"` |
| The app connects to the wrong Firebase project | Run Step 9 again with the correct `YOUR_PROJECT_ID` and answer **yes** to overwrite. |
