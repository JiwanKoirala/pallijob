# Legacy profile repair test

Use a dedicated Student and Employer with verified Email/Password accounts.
Verification must be complete before testing profile repair so the email
verification screen does not mask the result. Use synthetic names, a synthetic
CV, and a clearly labeled test job. Record both Auth UIDs, the profile
document paths, and the IDs and contents of the associated records before
making either profile incomplete.

## Local emulator

Run the automated Firestore checks from the staging workspace:

```sh
npm --prefix test/firestore test
npm --prefix test/firestore test -- --ownership-only
flutter test test/screens/auth/session_startup_screen_test.dart
```

The rules tests seed synthetic profiles and records using the dedicated rules
emulator's privileged fixture context. The widget tests simulate session
restart, a direct URL, and reloading the profile after repair.

For a browser walkthrough, use a fresh development emulator session with no
import or export. Start the emulator and web app in separate terminals according
to the repository's [local emulator instructions](../README.md#run-locally).
Use the development Auth and Firestore emulator UI for the fixture procedure
below. Keep the same localhost origin throughout so refresh restores the
session. The app must be a debug web build with
`--dart-define=PALLIJOB_USE_EMULATORS=true`.

## Owner approval for live staging

Before creating any live fixtures, have the owner approve the test window, two
dedicated email addresses, the synthetic CV and staging-visible test job, and
who will perform the Firestore Console edits. Confirm the signed-in Firebase
Console project and deployed browser app target `pallijob-staging-34849`.
Use an isolated browser profile for each test account, separate from the
operator's console session. If an approved address already has an account,
stop and obtain a fresh address. Leave fixture cleanup to a separately approved
owner action.

## Fixture and browser procedure

1. Register both dedicated accounts through the app, complete verification,
   and confirm they open their respective dashboards. Before making the
   profiles incomplete, save a Student CV and create an Employer test job
   labeled as synthetic. Record the exact CV path and job ID, and confirm the
   job's `employerId` equals the test Employer UID. Sign out both accounts.
2. In the emulator UI or, after approval, the staging Firestore Console,
   locate only the two recorded `users/<UID>` documents. Remove
   `fullName` from the Student and `businessName` from the Employer.
   Preserve the roles, the Employer's full name, and the associated records.
3. Sign in through the matching role entry as each tester. Expect the
   completion form for the original role, no role selector, and no dashboard.
   Refresh before saving, then open `/dashboard` on the same origin in a new
   tab. Expect the session gate to return to the role-locked completion form
   in both cases. The app currently has no registered dashboard URL, so this
   step checks the startup fallback from a dashboard-like path.
4. Try saving with the missing field blank or whitespace-only. Expect
   validation to keep the form open. In the local rules tests, direct reads
   and writes to the test CV or job are denied while the profile is incomplete,
   and an authenticated attempt to change the saved role is denied. The UI
   walkthrough alone does not exercise those backend assertions.
5. Enter a valid name and save. The current Employer form requires a full
   name entry too. Enter its original value for the walkthrough. Expect the
   matching dashboard to open under the original UID without another
   account-creation step. Refresh once more and confirm dashboard access
   persists. Compare the Auth UID, profile path, stored role, CV contents,
   job document ID and contents, and `employerId` against the baseline.
   Expect only the missing profile field to have been repaired.
6. Record each role's results, including any form errors, unexpected screen,
   changed document or UID, and observations after refresh. Capture only
   synthetic data and keep passwords and tokens out of the report.
