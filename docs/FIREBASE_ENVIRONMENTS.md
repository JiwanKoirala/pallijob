# Firebase environments

PalliJob shares one application and ruleset across staging and production.
Firebase Authentication, Firestore, Hosting, and OAuth registrations belong
to the selected project.

| Environment | Firebase project | Android application ID | iOS bundle ID |
| --- | --- | --- | --- |
| Staging | `pallijob-staging-34849` | `com.pallijob.pallijob.staging` | `com.pallijob.pallijob.staging` |
| Production | `pallijob-1` | `com.pallijob.pallijob` | `com.pallijob.pallijob` |

Use Flutter 3.47 or later with the Dart SDK constraint in `pubspec.yaml`.
Keep the existing staging installation and worktree until the new native
identifiers are registered and tested. The new staging builds can coexist
with the existing installations.

## Local development and checks

```sh
flutter pub get
firebase emulators:start --config firebase.emulator.json --only auth,firestore --project demo-pallijob-dev
```

In another terminal, run debug web against the explicit loopback emulators:

```sh
flutter run -d chrome --web-port=7357 --dart-define=PALLIJOB_USE_EMULATORS=true
```

For a verified staging account on a debug web localhost origin, use
`flutter run -d chrome --web-port=7357 --dart-define=PALLIJOB_ENV=staging`.
The staging Firebase Auth authorized domains must allow that development origin.

```sh
flutter analyze
flutter test
npm --prefix test/firestore ci
npm --prefix test/firestore test
npm --prefix test/firestore test -- --ownership-only
python3 test/native_firebase_config_test.py
python3 test/android/release_signing_test.py
```

The signing matrix uses disposable certificates and inspects release task
graphs. Its optional signed-package mode also needs valid production Android
OAuth configuration and a prepared Android toolchain. All Firestore test state
is isolated to the demo project.

## Build artifacts

```sh
node tool/build_hosting_web.mjs staging
python3 tool/firebase_native.py build android staging
python3 tool/firebase_native.py build ios staging

node tool/build_hosting_web.mjs production
python3 tool/firebase_native.py build android production --release
python3 tool/firebase_native.py build android production --release --apk
python3 tool/firebase_native.py build ios production --release
```

The Web builder preserves the versioned bootstrap, writes to
`build/web/<environment>`, and generates the corresponding
`firebase.hosting.<environment>.local.json` at the repository root.
Startup validates the compiled project's ID, app ID, Auth domain and exact
origin before opening Auth or Firestore. Default Hosting origins are listed in
`lib/firebase_environment.dart`. Review any custom origin explicitly.

Android processes the selected flavor's registration file. iOS uses
`staging` and `production` schemes and generates Google Sign-In build settings
from the selected plist. Native build phases validate the Firebase configuration
and the Dart environment and app ID together. Startup checks the initialized
project and app ID again before accessing Auth or Firestore. The native command
defaults to a debug APK or iOS simulator build. Production release still needs
approved signing material and profiles.

## Firebase Console and OAuth setup

The owner should confirm that both proposed staging native identifiers are
available. In **Project settings → General → Your apps** of
`pallijob-staging-34849`, register one Android app and one Apple app with the
identifiers above. Enable Google in Authentication, verify one-account-per-email
policy, and verify authorized domains, OAuth consent settings, and test users.

- **Android:** Obtain the staging test signer's SHA-1 and SHA-256 with
  `cd android && ./gradlew :app:signingReport`. Register both for the new staging
  package. Download its refreshed JSON to
  `android/app/src/staging/google-services.json`. Verify the Android OAuth
  client is for the actual package and signing certificate and the web OAuth
  client is for the same project.
- **iOS:** Download the new staging registration plist to
  `ios/Firebase/staging/GoogleService-Info.plist`. Verify the bundle ID,
  `CLIENT_ID`, and matching `REVERSED_CLIENT_ID`. The build command generates the
  local Xcode settings. Physical-device distribution also needs the matching
  Apple signing setup.
- **Production:** Under separate authorization, configure Google on the existing
  production registrations using the approved distribution signers and domains.
  Refresh `android/app/src/production/google-services.json` and
  `ios/Firebase/production/GoogleService-Info.plist` with their production OAuth
  entries. Verify the web app and Auth action links from the production project.
  Keep signing material outside Git.

## Deployment and rollback

Build and verify one environment's artifact first. Confirm the generated
Hosting config's public directory, the intended project ID, and the native app
and project IDs before distribution. Run authorized Hosting and rules
deployments separately. These commands target staging:

```sh
firebase deploy --only hosting --config firebase.hosting.staging.local.json --project pallijob-staging-34849
firebase deploy --only firestore:rules --config firebase.json --project pallijob-staging-34849
```

For an approved production release use
`--config firebase.hosting.production.local.json --project pallijob-1` for
Hosting and `--config firebase.json --project pallijob-1` for rules. Confirm the
complete command, active release history, and approved rollback artifacts
before running either. Deploy repair-capable clients before enforcing profile
completeness. The ownership-only rules variant still requires profile
completeness and cannot reopen an incomplete account on an older client.

Use the prior verified Hosting release to roll back the web client. For a
rules rollback, use a reviewed snapshot that preserves historical chat
ownership. Older native clients require an independent update and support
plan. Legacy profile repair keeps the UID, role and records in place. Profiles
with missing or unsupported roles require support. See the
[legacy profile repair procedure](LEGACY_PROFILE_REPAIR_TEST.md) and
[authentication verification notes](GOOGLE_SIGN_IN.md).
