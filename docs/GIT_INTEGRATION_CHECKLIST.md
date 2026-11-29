# Final staging security and Git integration

## Previous-session check

Use a dedicated Gmail account and synthetic data only in
`pallijob-staging-34849`. The live staging diagnostic passed: the unverified
Password session's baseline protected read/write were denied; after same-email
Google Sign-In, its protected read/write remained denied, forced refresh
returned `auth/user-token-expired`, the original browser redirected to login,
and a fresh Password login was rejected. Google retained the original Firebase
UID and saved/reopened the synthetic CV. The procedure below is retained for
an authorized regression run after authentication changes.

1. In isolated browser profile A, register a Student using that Gmail address
   and a temporary test password. Set the full name to
   `PalliJob Session Test Student`. Do not click the verification link.
   Keep profile A signed in at the verification screen.
2. In a terminal from the integration directory, start a second independent
   password session. Install the existing locked Firestore test dependencies
   with `npm --prefix test/firestore ci` if needed. Run the following in zsh.
   Enter the dedicated fixture email and password when prompted.

   ```sh
   (
     IFS= read -r 'fixture_email?Dedicated staging Gmail: '
     IFS= read -rs 'fixture_password?Fixture password: '
     printf '\n' >&2
     printf '%s\n' "$fixture_password" |
       node test/firestore/staging_session_check.mjs "$fixture_email"
   )
   ```

   The diagnostic checks the signed unverified password claim, verifies the
   fixture profile, and expects both a server read and an acknowledged write
   to the private CV to be denied. It prints safe outcomes only.
3. In isolated browser profile B, use ordinary Google sign-in with the same
   dedicated Gmail. Confirm the same synthetic UID in the staging Auth
   console. Save a synthetic Student CV and reopen it as a positive control.
   In the waiting terminal, type `CHECK`. It tests the original SDK session
   before and after an explicit forced refresh. An accepted protected read
   or acknowledged write blocks release. A timeout, network error, or missing
   positive control makes the test inconclusive. Firestore's SDK may refresh
   internally, so this checks the previous SDK session rather than isolating
   the validity of the exact previously issued ID token.
4. After the terminal finishes, revisit profile A and record whether it
   redirects to login. In a third clean browser profile, try a fresh login
   with the original password and record whether Auth rejects it. These are
   distinct checks. Retain the fixture until the owner approves cleanup.

Keep credentials and raw token values out of screenshots, shell arguments and
logs. Record only the synthetic UID, authentication timestamp, provider,
verification state and the operation outcomes. The diagnostic verifies the
previous SDK session and its protected operations; it does not prove the state
of every previously issued ID token in isolation. Run a fresh fixture if the
baseline was already verified.

## Compatibility and deferred coverage

Owner-confirmed coverage includes password onboarding, verified Gmail UID
preservation, Google sign-in on Web, Android and iOS, and legacy profile
repair. Tests also cover explicit linking reauthentication and UID checks,
credential collisions, and protected access before and after profile repair.
Repeat explicit linking with a dedicated verified password account in staging
if it has not been exercised against the integrated build. Confirm each
approved provider opens the original UID and that a credential attached to
another UID remains blocked. Non-Gmail Google identity testing is deferred
until an appropriate isolated account is available. It remains an accepted
unverified risk for v1.0.0; the live previous-session check above passed in
staging.

## Proposed commits

Run the following only after the owner authorizes Git writes. Work from
`~/pallijob-integration`. The explicit paths include the deletion and move of
the old native Firebase config files. Existing production Firebase client app
configs are app metadata already present in Git. Keep local staging native
registrations, generated GoogleSignIn settings, Hosting configs, build
artifacts, Pods, caches, local signing settings, private keys, service account
files and test credentials out of the index.

### 1. Reusable Google authentication and security changes

```sh
git add -A -- \
  firestore.rules pubspec.yaml pubspec.lock \
  lib/screens/auth/account_recovery.dart lib/screens/auth/auth_screen.dart \
  lib/screens/auth/google_account_link.dart lib/screens/auth/google_auth_service.dart \
  lib/screens/auth/profile_requirements.dart lib/screens/auth/session_startup_screen.dart \
  lib/screens/employer/employer_dashboard_screen.dart lib/screens/employer/employer_profile_screen.dart \
  lib/screens/student/student_dashboard_screen.dart lib/screens/student/student_profile_screen.dart \
  test/firestore/application_rules_test.mjs test/firestore/ownership_only_rules.mjs \
  test/screens/auth/google_auth_screen_test.dart test/screens/auth/google_auth_service_test.dart \
  test/screens/auth/session_startup_screen_test.dart macos/Flutter/GeneratedPluginRegistrant.swift \
  ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved \
  ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved
git diff --cached --check
git diff --cached --stat
git diff --cached
git commit -m "Add Google sign-in and enforce complete user profiles"
```

### 2. Environment separation and verification runbooks

```sh
git add -A -- \
  .firebaserc .gitignore firebase.json README.md \
  lib/main.dart lib/firebase_environment.dart lib/firebase_web_options.dart \
  android/app/build.gradle.kts android/app/google-services.json \
  android/app/src/production/google-services.json \
  ios/Podfile ios/Podfile.lock ios/Runner/Info.plist ios/Runner/GoogleService-Info.plist \
  ios/Firebase/production/GoogleService-Info.plist ios/Runner.xcodeproj/project.pbxproj \
  ios/Flutter/Debug-production.xcconfig ios/Flutter/Debug-staging.xcconfig \
  ios/Flutter/Release-production.xcconfig ios/Flutter/Release-staging.xcconfig \
  ios/Runner.xcodeproj/xcshareddata/xcschemes/production.xcscheme \
  ios/Runner.xcodeproj/xcshareddata/xcschemes/staging.xcscheme \
  tool/build_hosting_web.mjs tool/firebase_native.py test/android/release_signing_test.py \
  test/firebase_environment_test.dart test/native_firebase_config_test.py \
  test/firestore/staging_session_check.mjs \
  docs/FIREBASE_ENVIRONMENTS.md docs/GOOGLE_SIGN_IN.md docs/LEGACY_PROFILE_REPAIR_TEST.md \
  docs/SECURITY_HARDENING.md docs/GIT_INTEGRATION_CHECKLIST.md
git diff --cached --check
git diff --cached --stat
git diff --cached
git commit -m "Separate staging and production Firebase build environments"
```

After both reviews and with separate authorization to publish, confirm that
the remote base is still appropriate and open a PR targeting `main`.

```sh
git status --short --branch
git ls-remote origin refs/heads/main
git log --oneline fbfa5ad..HEAD
git diff --check fbfa5ad..HEAD
git push -u origin feat/google-auth-environment-separation
```

[Open the comparison PR](https://github.com/JiwanKoirala/pallijob/compare/main...feat/google-auth-environment-separation?expand=1).
Record the live test outcomes and deferred coverage in the PR. Approve merging
and production deployment separately. Before production enablement, verify
the production OAuth registrations, signing, origins, and legacy-client
rollout using the [environment runbook](FIREBASE_ENVIRONMENTS.md).
