<h1 align="center">
  <img src="docs/readme/pallijob-banner.svg" alt="PalliJob — Connecting international students with job opportunities in South Korea." width="100%">
</h1>

<p align="center">
  <a href="https://pallijob-1.web.app/"><img alt="Production web demo" src="https://img.shields.io/badge/Live_Web_Demo-1E3A8A?style=flat-square&amp;logo=googlechrome&amp;logoColor=white"></a>
  <a href="https://pallijob-staging-34849.web.app/"><img alt="Staging preview" src="https://img.shields.io/badge/Staging_Preview-2563EB?style=flat-square&amp;logo=firebase&amp;logoColor=white"></a>
  <a href="https://github.com/JiwanKoirala/pallijob/pull/4"><img alt="Integration pull request 4" src="https://img.shields.io/badge/Integration-PR_%234-172033?style=flat-square&amp;logo=github"></a>
</p>

<p align="center">
  <a href="#screenshots">Screenshots</a> · <a href="#architecture">Architecture</a> ·
  <a href="#engineering-results">Engineering results</a> · <a href="#run-locally">Run locally</a>
</p>

## Project overview

PalliJob is a Flutter capstone application for international students seeking
part-time work in South Korea and employers managing student applications.

**The problem.** Students often navigate separate job listings, application
channels, and work and visa resources, sometimes across two languages.
Employers need a consistent place to review submissions and communicate with
applicants.

**The solution.** PalliJob brings discovery, applications, and related
conversations into one workflow. Student learning resources sit alongside
job search, while role and ownership checks govern access to private records.

## Features

| Student workspace | Employer workspace |
| --- | --- |
| Browse job listings and review work type, schedule, pay, and visa details when provided. | Publish, edit, and manage job postings. |
| Prepare a private CV and choose whether to attach it to an application. | Review applications and CVs that students chose to submit. |
| Track application decisions, receive in-app notifications, and open eligible conversations. | Accept or reject applications, receive in-app notifications, and message eligible applicants. |
| Practice interviews and workplace Korean, read work and visa guidance, and participate in the student community. | Use a Korean-language dashboard for listings, applications, messages, and profile management. |

Supported Android and iOS devices offer native translation for eligible job and
chat content. Korean pronunciation practice uses device text-to-speech.

## Screenshots

These screens were captured from the implemented Web app on the integration
branch using local Firebase emulators. The dashboards use synthetic accounts
and sample listings.

| Student dashboard | Employer dashboard |
| :---: | :---: |
| <a href="docs/screenshots/student-dashboard.png"><img src="docs/screenshots/student-dashboard.png" alt="Student dashboard with job discovery and learning tools" width="350"></a> | <a href="docs/screenshots/employer-dashboard.png"><img src="docs/screenshots/employer-dashboard.png" alt="Korean employer dashboard with job and applicant management" width="350"></a> |

| Role selection | Student sign-in · PR #4 |
| :---: | :---: |
| [![PalliJob role selection with Student and Employer paths](docs/screenshots/welcome.png)](docs/screenshots/welcome.png) | [![Student sign-in with Google and email options on the integration branch](docs/screenshots/student-sign-in.png)](docs/screenshots/student-sign-in.png) |

## Technology stack

| Layer | Technology |
| --- | --- |
| Application | ![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white) ![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white) · Web, Android, iOS |
| Identity, data, delivery | ![Firebase](https://img.shields.io/badge/Firebase-172033?style=flat-square&logo=firebase&logoColor=FFCA28) · Firebase Authentication, Cloud Firestore, Security Rules, and Hosting |
| Native integration | ![Kotlin](https://img.shields.io/badge/Kotlin-4D35AA?style=flat-square&logo=kotlin&logoColor=white) ![Swift](https://img.shields.io/badge/Swift-AC3A16?style=flat-square&logo=swift&logoColor=white) · ML Kit on Android, Apple Translation on supported iOS versions |
| Verification | ![Node.js](https://img.shields.io/badge/Node.js-255D32?style=flat-square&logo=nodedotjs&logoColor=white) · Flutter tests, Firebase Emulator Suite, and Android signing checks |

## Architecture

```mermaid
flowchart LR
    Student["Student"] --> Client["Flutter client: Web, Android, iOS"]
    Employer["Employer"] --> Client
    Hosting["Firebase Hosting"] -->|Delivers Web build| Client
    Client -->|Sign-in or account recovery| Auth["Firebase Authentication"]
    Auth -->|Firebase UID and signed ID token| Client
    Client -->|Authenticated requests| Rules["Firestore Security Rules"]
    Rules -->|Authorized operations| Data["Cloud Firestore: profiles, jobs, applications, CVs, chats, notifications, community"]
    Client -->|Supported mobile devices| Native["On-device translation and text-to-speech"]
```

### Authentication and security

Firebase Auth supplies the signed identity claim. Firestore Rules check who
can read or write each record. The session gate routes the client based on the
saved role and verification state.

The diagram below shows the **PR #4** flow, including Google sign-in and
role-locked legacy profile completion.

```mermaid
flowchart TD
    Password["Email and password"] --> Auth["Firebase Authentication"]
    Google["Google Sign-In"] --> Auth
    Auth --> Session["Session startup checks signed claims and saved profile"]
    Session -->|Email verification required| Verify["Verification screen"]
    Session -->|Required profile fields missing| Repair["Role-locked profile completion"]
    Session -->|Verified and complete| Dashboard["Student or employer dashboard"]
    Repair -->|Save to the same UID| Session
    Dashboard --> Requests["Protected Firestore operations"]
    Requests --> Rules["Rules check verification, completeness, role, and ownership"]
```

Explicit **Connect Google** reauthenticates a password account and preserves its
UID. Ordinary Google sign-in can also follow Firebase's trusted-provider
resolution. Historical chat access requires trustworthy recorded ownership.
See the [security baseline](docs/SECURITY_HARDENING.md) and
[operator runbook](docs/OPERATOR_RUNBOOK.md).

## Environments and release status

| Surface | Verified scope |
| --- | --- |
| [Production Web](https://pallijob-1.web.app/) | Current production application. The approved `51d5af6` ownership-only Firestore rules are deployed. |
| [Staging Web](https://pallijob-staging-34849.web.app/) | Staging preview for dedicated test accounts and synthetic data. |
| [Default branch](https://github.com/JiwanKoirala/pallijob/tree/main) | The merged `51d5af6` security baseline includes verified-session handling, account recovery, chat ownership hardening, and Android release-signing checks. |
| [PR #4](https://github.com/JiwanKoirala/pallijob/pull/4) | Google Sign-In and explicit linking, separate Firebase build environments, profile completeness, and UID-preserving legacy repair. These application changes are pending merge and production rollout. |

## Engineering results

The following results were recorded on the **PR #4 integration branch**:

| Check | Verified result |
| --- | --- |
| Flutter suite | **279 tests passed** |
| Firestore Rules | **38 checkpoints passed per variant**, standard and ownership-only |
| Android signing policy | **13 checks passed** |
| Native Firebase configuration | **5 tests passed** |
| Staging builds | **Web release, Android debug APK, and iOS simulator build passed** |

The owner verified Google Sign-In on integrated staging Web, Android, and iOS.
The previous-session check against server-backed Firestore access and the
non-Gmail Google collision test remain production rollout gates.

## Project structure

```text
lib/
  screens/auth/      Sign-in, verification, recovery, and session routing
  screens/student/   Jobs, applications, CVs, learning, and community
  screens/employer/  Listings, applicants, and employer workspace
  screens/chat/      Application conversations and translation
  theme/             Ocean Blue design system
android/             Android app, Firebase configuration, and signing checks
ios/                 iOS app and native integrations
test/                Flutter, Firestore, and signing regressions
tool/                Web build tooling
docs/                Security, operations, and README assets
firestore.rules      Firestore authorization policy
```

## Run locally

Use Flutter with the Dart SDK required by [`pubspec.yaml`](pubspec.yaml).
Install Chrome, Node.js and npm, the Firebase CLI, and Java for the emulators.
PR #4's dependency lock requires Flutter 3.47 or newer.

```sh
git clone https://github.com/JiwanKoirala/pallijob.git
cd pallijob
flutter pub get
npm --prefix test/firestore ci
firebase emulators:start --config firebase.emulator.json --only auth,firestore --project demo-pallijob-dev
```

From another terminal in the repository:

```sh
flutter run -d chrome --web-port=7357 --dart-define=PALLIJOB_USE_EMULATORS=true
```

Register synthetic Student and Employer accounts. Use the verification links
from the Auth emulator output or UI. Keep the same localhost origin and port
when testing persisted sessions.

### Development commands

```sh
flutter analyze
flutter test
npm --prefix test/firestore test
npm --prefix test/firestore test -- --ownership-only
```

The Firestore rules suites use a separate demo project and clear only its
isolated test data.

### Environment configuration and deployment

The `main` Web build uses the checked-in Firebase client configuration.
PR #4 adds an explicit environment selector and separate native Firebase
registrations. Keep real accounts, service credentials, and signing material
out of local demos and Git.

| Build from `main` | Build from the PR #4 integration branch |
| --- | --- |
| `node tool/build_hosting_web.mjs` | `node tool/build_hosting_web.mjs staging` |
| Output: `build/web/` | Output: `build/web/staging/` |

For integrated staging native builds with the matching local registrations:

```sh
python3 tool/firebase_native.py build android staging
python3 tool/firebase_native.py build ios staging
```

For an authorized **PR #4 staging Hosting** release, build first, then use the
generated Hosting config and explicit project ID:

```sh
firebase deploy --only hosting --config firebase.hosting.staging.local.json --project pallijob-staging-34849
```

Use the [baseline deployment and rollback guide](docs/SECURITY_HARDENING.md#deployment-and-rollback)
for the existing production baseline and the
[PR #4 environment runbook](https://github.com/JiwanKoirala/pallijob/blob/8cf741e88ed120f31c442b8f36310f15537c0e36/docs/FIREBASE_ENVIRONMENTS.md)
for integrated environment configuration, production build commands, signing,
and approved release steps.

## Capstone scope and limitations

PalliJob's capstone scope includes role-specific UX, cross-platform delivery,
Firebase authorization, and compatibility with historical data. Email
verification confirms inbox control. Student and employer roles are self-selected,
and employer vetting is outside the current scope. Work and visa guidance links
to official sources. Native staging builds are available as verified artifacts.
An App Store or Google Play release has not been announced.

## Contributors and acknowledgments

See the [contributor history](https://github.com/JiwanKoirala/pallijob/graphs/contributors)
for project contributions. PalliJob uses the Flutter ecosystem and Firebase
services. Learning resources link to official Korean labor and immigration
sources. The [third-party notices](https://github.com/JiwanKoirala/pallijob/blob/8cf741e88ed120f31c442b8f36310f15537c0e36/docs/THIRD_PARTY_NOTICES.md)
identify upstream assets and source material. No project-wide software license
has been selected.

**Project links** · [Repository](https://github.com/JiwanKoirala/pallijob) ·
[Issues and feedback](https://github.com/JiwanKoirala/pallijob/issues) ·
[Maintainer profile](https://github.com/JiwanKoirala)
