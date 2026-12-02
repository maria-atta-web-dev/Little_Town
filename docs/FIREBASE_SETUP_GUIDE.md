# Firebase Setup Guide — My Little Town: Pixel Days

This guide walks you through connecting a free Firebase project to the game for
anonymous authentication and cloud save synchronization.

## Prerequisites

- A Google account (free)
- Flutter SDK installed at `D:\flutter`
- The FlutterFire CLI installed (`npm install -g firebase-tools` then `firebase login`)
- Android Studio or command-line Android SDK at `D:\Android\Sdk`

## Step 1: Create a Firebase Project

1. Go to the [Firebase Console](https://console.firebase.google.com/).
2. Click **Add project**.
3. Enter a project name (e.g., `my-little-town-pixel-days`).
4. **Disable Google Analytics** (keeps the project on the free Spark plan).
5. Click **Create project**.
6. Wait for the project to be provisioned, then click **Continue**.

> **Important:** Stay on the free Spark plan. Do not enable billing or upgrade
> to the Blaze plan.

## Step 2: Register the Android Application

1. In the Firebase Console, open your project.
2. Click the **Android** icon (🤖) to add an Android app.
3. Enter the following:
   - **Android package name**: `dev.mylittletown.my_little_town`
   - **App nickname**: `My Little Town: Pixel Days`
   - **Debug signing certificate SHA-1**: Optional (leave blank for now)
4. Click **Register app**.

## Step 3: Find the Android Package Name

The package name is defined in `android/app/build.gradle.kts`:

```kotlin
namespace = "dev.mylittletown.my_little_town"
```

It is also declared in `AndroidManifest.xml` under the `package` attribute.

## Step 4: Install and Use FlutterFire CLI

1. Install Firebase tools:
   ```sh
   npm install -g firebase-tools
   firebase login
   ```

2. Configure your Flutter project:
   ```sh
   cd D:\Little_Town
   D:\flutter\bin\flutter.bat pub add firebase_core
   D:\flutter\bin\flutter.bat pub add firebase_auth
   D:\flutter\bin\flutter.bat pub add cloud_firestore
   D:\flutter\bin\flutter.bat pub get
   ```

3. Run FlutterFire configure:
   ```sh
   D:\flutter\bin\flutter.bat pub global activate flutterfire_cli
   flutterfire configure
   ```

4. When prompted, select your Firebase project and the Android app you registered.
5. The CLI generates `lib/firebase_options.dart` with your project configuration.

## Step 5: Configure Firebase Authentication

1. In the Firebase Console, go to **Build > Authentication**.
2. Click **Get Started**.
3. Under the **Sign-in method** tab, enable **Anonymous** authentication.
4. Click **Save**.

> Anonymous authentication allows players to save progress without creating
> an account. Each player gets a unique, anonymous UID.

## Step 6: Create Cloud Firestore

1. In the Firebase Console, go to **Build > Firestore Database**.
2. Click **Create database**.
3. Choose **Start in test mode** (we will replace rules immediately after).
4. Select a location close to you (e.g., `nam5` for US Central).
5. Click **Enable**.

## Step 7: Deploy Firestore Security Rules

The security rules file is at `firebase/firestore.rules`. Deploy it using the Firebase CLI:

```sh
cd D:\Little_Town
firebase deploy --only firestore:rules
```

The rules ensure:
- A signed-in user can read only their own save (`users/{uid}/gameSaves/main`).
- A signed-in user can write only their own save.
- Users cannot access another user's save.
- No public read/write access.

## Step 8: Add Firebase to Android

1. Download `google-services.json` from the Firebase Console
   (Project Settings > General > Your apps > Android app > `google-services.json`).
2. Place it at `D:\Little_Town\android\app\google-services.json`.
3. The `google-services` Gradle plugin is already configured in
   `android/build.gradle.kts` and `android/app/build.gradle.kts`.

## Step 9: Verify the Integration

Build and run the app:

```sh
D:\flutter\bin\flutter.bat build apk --debug
D:\flutter\bin\flutter.bat install
```

The game should launch and work normally. Firebase initialization happens
silently — if configuration is missing, the game continues offline without
crashing.

## Cloud Save Behavior

- **Anonymous sign-in** occurs automatically when Firebase is configured.
- **Local saves** are always written to Hive (offline-first).
- **Cloud uploads** happen after important gameplay events (quest completion,
  crafting, fishing, cooking, weather/season changes).
- **Conflict resolution** uses `lastSavedAt` timestamps — the newer save wins.
- **Offline play** is fully supported; cloud sync retries when connectivity
  returns.

## Common Errors

| Error | Cause | Fix |
|-------|-------|-----|
| `Firebase not configured` | `firebase_options.dart` missing | Run `flutterfire configure` |
| `google-services.json not found` | Missing Android config | Place file in `android/app/` |
| `Permission denied` | Firestore rules not deployed | Run `firebase deploy --only firestore:rules` |
| `Anonymous auth disabled` | Auth not enabled in console | Enable Anonymous in Firebase Console |

## Cost and Limits (Spark Plan - Free)

- **Firestore**: 1 GB storage, 50,000 reads/day, 20,000 writes/day, 50,000
  writes/day (free tier)
- **Authentication**: 50,000 monthly active users (free tier)
- These limits are more than sufficient for a single-player game.

Never include `google-services.json` or `firebase_options.dart` with private
credentials in public version control. These files are safe to commit as they
contain only project identifiers, not secrets.
