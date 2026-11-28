# PalliJob security hardening

## Findings and changes

Legacy chat rules previously derived an employer from the current job when older application records lacked employer ownership. A document ID can outlive its original listing. The rules and Dart clients now require an employer recorded on the application. They prefer `verifiedEmployerId` and accept a legacy immutable `employerId` when present. Both fields must agree when both are present. Existing job-instance checks still apply when a timestamp was recorded. Student and employer chat entry points apply the same checks. Employer decisions also require recorded ownership. The message rules are the only rules that grant access to the chat subcollection. Application reads grant access to the application document itself.

Email verification uses the signed token claim for startup, interactive login, manual checks, token changes, and resume. Passive token events read the current claim without forcing a refresh. Resume and manual checks reload the user and refresh the token. Failures close protected routes and offer retry or sign-out. Firebase remains the authoritative boundary for private reads and writes.

The login form can request a Firebase password-reset link using neutral messaging. Authenticated password users can correct the sign-in address from the verification screen or profile. The app reauthenticates the active UID and requests Firebase's verify-before-update operation. It updates the Firestore profile mirror only from a refreshed verified token. Firestore rejects a changed profile email unless it matches the verified token. Ownership remains UID-based throughout. Profile updates cannot change the Firebase Auth identity or grant verification.

If a user has neither inbox access nor authentication credentials, direct them to the approved support channel. Require independently established ownership under a documented institutional policy and a second authorized reviewer before any administrator action. Keep evidence private and record the decision. A name, student number, or public profile is insufficient. Decline recovery when ownership cannot be established. No administrator recovery tool or bypass is implemented.

The debug web entry point explicitly uses `demo-pallijob-dev` on Auth port 9099 and Firestore port 8080. Automated rules tests run via `npm --prefix test/firestore test` and launch their own emulator using `firebase.test.json`, `demo-pallijob-rules-test`, and Firestore port 8187. Cleanup is destructive within the test project. The runner requires matching CLI project, wrapper, and endpoint settings. Hosting alone does not isolate the SDK.

## Android release signing

The old guard checked that a signing file and keystore existed. That allowed a supplied debug keystore to satisfy the release configuration. Gradle now checks the configured alias and private key, rejects standard debug filenames, aliases, and certificate identity, then compares the certificate's SHA-256 fingerprint with the separately approved fingerprint. The check runs before release APK packaging or App Bundle signing. Release task graphs require configuration caching to be off. The debug variant keeps its normal Android signing workflow.

Put a release keystore outside the repository. Store the four signing properties in ignored `android/key.properties` or materialize that file from protected CI secrets. The path can be absolute or relative to `android/`. Use placeholders in examples and restrict the local file permissions.

```properties
storeFile=/absolute/path/to/approved-upload-keystore.jks
storePassword=<keystore password from approved secret storage>
keyAlias=<approved alias>
keyPassword=<key password from approved secret storage>
```

Obtain the approved SHA-256 fingerprint from the project owner's independently authenticated certificate record or approved public certificate. Inspect the approved public certificate with the JDK's `keytool`. Use that record to populate a protected CI variable or the local environment separately from `key.properties`. Copy the SHA-256 fingerprint as 64 hex characters or 32 colon-separated hex bytes. Case and surrounding whitespace are ignored. Do not establish approval by extracting a fingerprint from the candidate keystore on the machine about to build.

```sh
keytool -printcert -file /path/to/independently-approved-certificate.pem
export PALLIJOB_APPROVED_ANDROID_SIGNER_SHA256='<approved SHA-256 fingerprint>'
flutter build apk --release
flutter build appbundle --release
```

Use the JDK that runs Gradle, with `keytool` and `jarsigner` on PATH. The checked-in Gradle wrapper can also assemble both artifacts with configuration caching explicitly disabled.

```sh
(cd android && ./gradlew --no-configuration-cache :app:assembleRelease :app:bundleRelease)
ANDROID_SDK_ROOT="$HOME/Library/Android/sdk"
"$ANDROID_SDK_ROOT/build-tools/36.0.0/apksigner" verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk
jarsigner -verify build/app/outputs/bundle/release/app-release.aab
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
```

The APK path above is Flutter's output. For direct Gradle assembly, the APK is under `build/app/outputs/apk/release/`. Adjust the SDK path and build-tools version to match the machine. Check the exact artifact you intend to distribute against the approved fingerprint. If PalliJob later adopts Google Play App Signing, the local AAB uses the upload key, while Play-distributed APKs use the separate Play app-signing certificate. Verify each against its own approved record. [Android signing guidance](https://developer.android.com/studio/publish/app-signing)

Approval is an external trust decision. A developer who can edit the checkout or the local environment can intentionally change the policy. Protect the CI variable and release branch, and check the final artifact independently. For a key change, the owner must verify the new certificate and the applicable Android upgrade or upload-key rotation path before updating the approved fingerprint. The owner must also approve the production key custody, signer, and distribution workflow. Only synthetic certificates were used for local signing validation.

Run the repeatable signing matrix after `flutter pub get` and an Android debug build have prepared the local Gradle and Flutter caches. Rejection checks run offline. The optional artifact run may download the application's existing Android dependencies when they are not cached. It signs only disposable test artifacts and removes its working directory when finished.

```sh
python3 test/android/release_signing_test.py
python3 test/android/release_signing_test.py --apksigner "$HOME/Library/Android/sdk/build-tools/36.0.0/apksigner"
```

## Legacy data and migration

Employer in-app inbox and parent application reads require `verifiedEmployerId`. A trustworthy legacy `employerId` alone can satisfy the message-level recipient check, but the resulting record remains unavailable through the employer inbox until a trusted migration supplies the inbox snapshot. The student path remains available when the recorded employer and any recorded timestamp match the live job. A missing job, a conflicting employer, a mismatched recorded timestamp, or an application with no recorded employer can block chat. There is no client override and no automated production backfill. An existing unverified user keeps their account and can verify or complete profile recovery.

For a prospective migration, obtain authorization and use a restricted administrative identity in a separately reviewed tool. First emit a dry-run count of eligible, conflicting, and unresolvable records without printing IDs or message content. Derive ownership only from authoritative historical backups or trusted application records that bind both the employer and job instance. Never derive backfill ownership from the current listing alone. Leave ambiguous records closed. Test on synthetic fixtures, verify a restricted backup and rollback path, review the results with a second operator, and use conditional writes against the reviewed record version. The migration is outside this local change.

## Employer approval proposal

Keep verification and approval separate. If the owner approves a policy, store approval in backend-controlled data or a custom claim updated through audited administrative access. Gate employer job creation in rules using the trusted approval state, and show a pending state in the employer UI. Decide how current employers are reviewed or grandfathered before enforcement. Test an unapproved employer, an approved employer, revocation, and stale claims. Keep the self-selected role immutable. No mandatory approval or admin workflow is included here.

## Tests and files

Phase 2 adds `account_recovery.dart`, the recovery widget tests, the dedicated emulator configuration and test runner, and the operator runbook. Both profile screens expose authenticated address correction. The verification gate and Firestore tests cover signed-claim changes, email ownership, immutable legacy bindings, and emulator isolation.

- `firestore.rules` and `test/firestore/application_rules_test.mjs` cover legacy ownership, existing verified participants, unavailable jobs and replaced job instances, single reads and queries, protected writes, immutable ownership, and unverified account denial with profile recovery.
- `lib/screens/job_instance.dart`, the application screens, and the chat screen align client eligibility with the rules.
- `lib/screens/auth/` and its session tests cover the verification gate, resend cooldown, pending checks, and sign-out.
- `lib/main.dart`, `firebase.emulator.json`, `.gitignore`, and Android Gradle configuration cover development isolation and credential hygiene.

### Local results

Phase 2 passed Flutter static analysis and 261 Flutter tests, up from 251. The isolated Firestore runner passed 37 reported checks in enforced mode and 37 in ownership-only mode, up from the 34-check baseline. The isolation checks rejected a development target, a non-loopback endpoint, and a non-demo project. Production JavaScript and debug emulator web builds passed. Android debug and unsigned iOS simulator builds passed. The disposable Android signing matrix passed its missing approval, malformed approval, mismatched signer, debug-key, invalid key material, and approved compact and colon-form fingerprint cases. It then built a synthetic approved-signer APK and AAB and independently verified both signatures. No production signing material or distributable artifact was used.

In Chrome against the local demo emulators, a persisted synthetic account was gated and admitted after the app refreshed its verified token. The Firebase Auth emulator verified address correction and password reset on the same UID. The app synchronized the corrected profile email and retained the original CV. The Firestore rules tests retained application and CV access for the same UID across an address change. Native-device sign-in, real email delivery, production-signed releases, and production Firebase settings remain unverified.

## Set up a separate Firebase project for release testing

1. In Firebase Console, create a separate project with a unique ID. Use synthetic accounts and data. Do not copy production users, credentials, or exports into it.
2. In the new project, enable **Authentication → Sign-in method → Email/Password**. Under **Authentication → Settings → Authorized domains**, add only the test origins you will use. Review the verification, email-change, and reset templates and verify that their action and return URLs belong to the test project or its test origins.
3. Create the default **Firestore Database** in production mode in an approved location. In a disposable copy of the repository, register the web, Android, and iOS apps with FlutterFire. The registered Android application ID and iOS bundle ID must match the test builds. For an unchanged build of this repository they are both `com.pallijob.pallijob`. [FlutterFire setup](https://firebase.google.com/docs/flutter/setup)
4. From that disposable copy, run the following only after the test project has been approved. Set the variable to the actual test project ID. Inspect the generated `lib/firebase_options.dart`, Android `google-services.json`, and Apple `GoogleService-Info.plist` to confirm they all point to that project before launching the app. Keep the production checkout unchanged.

```sh
export PALLIJOB_NONPROD_PROJECT='<your approved nonproduction project ID>'
test -n "$PALLIJOB_NONPROD_PROJECT" &&
  test "$PALLIJOB_NONPROD_PROJECT" != 'pallijob-1' &&
  flutterfire configure --project="$PALLIJOB_NONPROD_PROJECT" --platforms=android,ios,web
```

5. Use the test project's Firestore rules and indexes, with explicit approval for that project. If testing the staged rollout, generate the ownership-only rules as described below and point a separate test Firebase config at that file. For the enforced test, use the tracked `firestore.rules` and `firestore.indexes.json`. Check index build status in the console before interpreting query failures.
6. On Chrome and physical Android and iOS devices, use only the test-project builds. From the configured disposable copy, list devices and select one at a time. These builds use the test Firebase configuration from step 4.

```sh
flutter pub get
flutter devices
flutter run -d chrome --web-port=7357
flutter run -d <Android-device-ID>
flutter run -d <iOS-device-ID>
```

7. Register a student and an employer using inboxes you control. Test real signup verification, incorrect-address correction with the correct and an incorrect password, reset links for an existing and a nonexistent account, link expiry or replay, sign-out, reload, and app resume. Verify that the change keeps the same Firebase UID and that a synthetic application and CV remain with that UID. Test a persisted unverified session on the old client, then update it and verify the recovery path. Record the app version, platform, project ID, and pass or fail. Keep emails and action codes out of screenshots and logs.

## Verify manually before release

1. **Stop if the target, data ownership, or rollout is uncertain.** In the production Firebase Console, confirm the project ID and open **Firestore Database → Rules**. Compare the published rules with the intended reviewed baseline. Under **Indexes**, compare collection groups, fields, order, and status with `firestore.indexes.json`. Record the deployed rules revision and approve a rollback artifact. Have an authorized operator inventory legacy ownership using aggregate counts, classifying trustworthy, conflicting, and unresolved records. This review did not access production.
2. **Confirm account recovery and old clients.** In **Authentication**, review sign-in providers, email templates, authorized domains, quotas, and email enumeration protection. Complete the nonproduction device tests above. Confirm a staffed support path and minimum client readiness before enabling the verification requirement.
3. **Verify remaining production controls.** Review client API allowlists and app restrictions in Google Cloud credentials, Firebase App Check coverage and enforcement, Storage rules and bucket IAM if Storage exists, Firestore reads and writes, signup quotas, Hosting bandwidth, billing alerts, and moderation ownership. Billing alerts do not cap spend. If adding App Check, configure and test the platform providers in nonproduction and monitor token coverage before enabling enforcement.
4. **Verify signing before distributing Android.** Obtain owner approval for the signing certificate, verify the protected fingerprint setting, and inspect the intended distribution artifact with the commands above. Local synthetic test approval does not authorize production signing.
5. **Keep GitHub private until publication is cleared.** Obtain consent for contributor email addresses already in Git history or use a separately reviewed public history. Confirm redistribution rights and review PRs, Actions, and other publication surfaces.

## Deployment and rollback

| Stage | Validation required before advancing |
| --- | --- |
| 1. Inventory | Compare deployed rules and indexes with Git. Count ambiguous and missing legacy ownership without exposing records. Confirm an owner for unresolved cases. |
| 2. Nonproduction | Use approved test accounts to verify real email delivery, templates, authorized domains, password reset, verified address change, stable UID ownership, and support escalation. Rehearse Hosting and rules rollback. |
| 3. Client rollout | Release verification-capable web and mobile clients. Check persisted old and new sessions, switching accounts, email correction after app resume, and manual retry. Provide a supported update path and a recovery contact before enforcing rules. |
| 4. Rules enforcement | Confirm adoption and a staffed support path. Review the exact target and deploy only the tested rules when authorized. Verify representative reads and writes immediately with approved accounts. |
| 5. Monitor | Track authorization failures, verification failures, and lockout reports. Compare with pre-release levels and pause further rollout if errors rise. |

The tracked `firestore.rules` always enforces verification. Before client adoption, an ownership-only revision can close the historical chat gap while allowing older authenticated clients to use their existing features. It retains role, ownership, and profile-email checks. Test both revisions in the isolated demo project.

```sh
npm --prefix test/firestore test
npm --prefix test/firestore test -- --ownership-only
node test/firestore/run_rules_tests.mjs --print-ownership-only > /tmp/pallijob-ownership-only.rules
```

Review the generated diff before using this artifact. It should change only the feature-level verification predicate. Never substitute it for the tracked enforcement rules. Under an explicit production approval, use an isolated Firebase config pointing to the selected reviewed rules file and specify the approved target. Deploy the ownership-only revision first if needed. Use the enforced revision after stage 4 readiness. For a rollback after enforcement, the reviewed ownership-only revision restores older-client access while retaining the chat fix.

Restore the prior Hosting release for a frontend regression. Roll rules back only to a reviewed snapshot that retains historical ownership checks. Recover migrated data only from a protected backup through separately authorized procedures. Target an approved project explicitly when deploying. A Hosting release uses the tested `node tool/build_hosting_web.mjs` artifact and `firebase deploy --only hosting --project <approved-project>`. Rules deployment uses `firebase deploy --only firestore:rules --project <approved-project>`.

See [the operator runbook](OPERATOR_RUNBOOK.md) for moderation and incident response.
