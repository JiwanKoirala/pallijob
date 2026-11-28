# PalliJob

PalliJob is a Flutter capstone app that connects international students in South Korea with part-time employers. Students often have to piece together job listings, workplace expectations, and visa guidance across different services and languages. PalliJob brings those tasks together and gives employers a place to manage listings and applications.

## What the app does

| Students | Employers |
| --- | --- |
| Browse and filter jobs, read work and visa guidance, translate Korean job details on supported mobile devices | Post, edit, and manage jobs |
| Prepare a private CV, choose whether to attach it, apply, and track application status | Review applications, view submitted CVs, and accept or reject applicants |
| Practice interviews and workplace Korean, use the work FAQ, and participate in the student community | Open eligible application chats and receive application notifications |

Both roles use email/password authentication, persistent sessions, application chat, and in-app notifications. Chat translation runs on supported Android and iOS devices. Email verification confirms control of an inbox. Student and employer roles are currently self-selected.

## Architecture

Flutter handles the Android, iOS, and web interfaces. Firebase Authentication manages identity and sessions. Cloud Firestore stores profiles, jobs, applications, messages, notifications, CVs, and community content. Firestore Security Rules enforce ownership and control access to verified accounts. Firebase Hosting serves the web build. Native ML Kit translates on device after downloading the language models.

| Path | Contents |
| --- | --- |
| `lib/screens/` | Auth, student, employer, chat, and notification flows |
| `lib/theme/` | Shared Ocean Blue components and styles |
| `firestore.rules`, `firestore.indexes.json` | Database access and indexes |
| `firebase.emulator.json`, `firebase.test.json` | Separate development and rules-test emulator configurations |
| `test/` | Flutter and Firestore rules tests |
| `tool/build_hosting_web.mjs` | Versioned staging or production web build |
| `docs/SECURITY_HARDENING.md`, `docs/OPERATOR_RUNBOOK.md` | Security rollout, recovery, moderation, and incident procedures |

## Run locally

Install Flutter with the Dart SDK version required by `pubspec.yaml`, Chrome, Node.js and npm, the Firebase CLI, and Java for the Firestore emulator. From the repository root:

```sh
flutter pub get
npm --prefix test/firestore ci
firebase emulators:start --config firebase.emulator.json --only auth,firestore --project demo-pallijob-dev
```

In a second terminal:

```sh
flutter run -d chrome --web-port=7357 --dart-define=PALLIJOB_USE_EMULATORS=true
```

Use the same localhost origin and port between test sessions. Create synthetic accounts in the app. Follow verification links from the Auth emulator output or UI. The app's explicit emulator switch is available for debug web builds. The Hosting emulator alone serves files and leaves the app's Auth and Firestore endpoints configured as built. Builds without the switch use the repository's normal Firebase configuration.

For staging and production builds, see [Firebase environments](docs/FIREBASE_ENVIRONMENTS.md).

## Run tests

The Firestore rules command starts and stops a separate emulator. The development emulators may remain running.

```sh
flutter analyze
flutter test
npm --prefix test/firestore test
```

The rule runner uses `firebase.test.json`, `demo-pallijob-rules-test`, and Firestore port 8187. **Cleanup deletes all records in that test emulator project.** The runner rejects development and non-loopback targets. Use synthetic fixtures for code, screenshots, and portfolio demos.

## Security, limitations, and status

Firestore rules restrict private data by role and ownership. Firebase manages password credentials and sessions. Legacy chats without a trustworthy employer association require a reviewed migration before they can be reopened. Email verification does not establish student eligibility or employer identity. Password reset uses a link sent by Firebase. To correct a sign-in address, use the verification screen or profile. Enter the current password and confirm the new address through its verification link. Manual employer approval is a proposal. The visa and work information screens provide guidance and link to official information.

PalliJob is a capstone project. Production security and public repository release require the checks in the security guide. Contributor and institutional approval is required before assigning an open-source license or granting redistribution rights.
