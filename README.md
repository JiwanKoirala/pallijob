# PalliJob

PalliJob is a capstone application for international students looking for
part-time work in South Korea and employers managing student applications.
It brings job listings, applications, and work information into one place.

## What you can do

| Students | Employers |
| --- | --- |
| Browse and filter jobs by details such as location, work type, and schedule | Publish, edit, and manage job listings |
| Create a private CV, choose whether to attach it to an application, and track decisions | Review applications and submitted CVs, then accept or reject applicants |
| Read Korean work and visa guidance, practice interviews and workplace Korean, and use the student community | Open eligible application conversations and receive in-app notifications |

Both roles support Email/Password and Google sign-in, verified email, persistent
sessions, and application chat. Supported Android and iOS devices offer native
translation for eligible chat and job content. Student and employer roles are
self-selected. Email verification confirms inbox control. Employers are not
independently vetted, and work and visa guidance links to official resources.

## Screenshots

Captured from the local Web build with the Firebase Emulator Suite. The
screens show the role chooser and Student sign-in before any account data is
entered.

| Choose a role | Student sign-in |
| --- | --- |
| [![Welcome screen with Student and Employer choices](docs/screenshots/welcome.png)](docs/screenshots/welcome.png) | [![Student sign-in with Google and email options](docs/screenshots/student-sign-in.png)](docs/screenshots/student-sign-in.png) |

## Architecture

- **Client:** Flutter and Dart target Web, Android, and iOS. Platform layers
  provide native translation, using ML Kit on Android and Apple Translation on
  supported iOS versions. Flutter TTS supports Korean pronunciation practice.
- **Identity:** Firebase Authentication handles password credentials, Google
  sign-in, verification, and recovery. Profiles and records use Firebase UIDs.
  Legacy profiles can complete required fields in place.
- **Data:** Cloud Firestore stores profiles, jobs, applications, CVs, messages,
  notifications, and community content. Security Rules enforce verification,
  profile completeness, and ownership where required.
- **Delivery:** Firebase Hosting serves versioned Web builds. Explicit build
  environments isolate staging and production on all three platforms.

| Path | Contents |
| --- | --- |
| `lib/screens/` | Authentication, student, employer, chat, and community flows |
| `firestore.rules`, `firestore.indexes.json` | Data authorization and indexes |
| `firebase.emulator.json`, `firebase.test.json` | Separate demo projects for development and test execution |
| `test/`, `tool/` | Flutter and Firestore tests, signing checks, and build tools |

## Run locally

Install Flutter 3.47 or newer with the Dart version required by
`pubspec.yaml`, Chrome, Node.js and npm, the Firebase CLI, and Java. Clone
this repository after access has been granted, then run these commands.

```sh
git clone https://github.com/JiwanKoirala/pallijob.git
cd pallijob
flutter pub get
npm --prefix test/firestore ci
firebase emulators:start --config firebase.emulator.json --only auth,firestore --project demo-pallijob-dev
```

In a second terminal:

```sh
flutter run -d chrome --web-port=7357 --dart-define=PALLIJOB_USE_EMULATORS=true
```

Use synthetic accounts. The Auth emulator exposes verification links in its
output or UI. Keep the same localhost origin and port to restore the browser
session. The demo switch is for debug Web builds.

## Test and build

```sh
flutter analyze
flutter test
npm --prefix test/firestore test
npm --prefix test/firestore test -- --ownership-only
python3 test/native_firebase_config_test.py
```

The rules suites clear records only in their dedicated demo emulator project.
For staging Web builds, run `node tool/build_hosting_web.mjs staging`.
Android and iOS builds require the appropriate Firebase registrations and
native toolchains. See the [Firebase environment guide](docs/FIREBASE_ENVIRONMENTS.md)
for installation, environment validation, release signing, deployment, and
rollback. Verify the target project and selected artifact before any deploy.

## Security and release status

See the [security guide](docs/SECURITY_HARDENING.md) for Firestore ownership
checks, account recovery, and staged rollout. The [operator runbook](docs/OPERATOR_RUNBOOK.md)
covers moderation and incident handling. The [publication and release checklist](docs/PUBLIC_RELEASE_CHECKLIST.md)
records outstanding public-repository and production release requirements.
This README does not announce a production release.

## Licensing and sources

PalliJob has no project-wide license declaration. Third-party components
retain their own terms. See [third-party notices](docs/THIRD_PARTY_NOTICES.md)
for Flutter template assets and where to find dependency notices. Work and visa
articles link to their official sources in the app.
