# PalliJob Google sign-in

## Implementation

PalliJob uses Firebase Auth's Google provider popup on Web and the official
`google_sign_in` plugin on Android and iOS. Firebase Auth remains the authority
for the signed-in UID and the verified-email claim. A first-time Google user
must select Student or Employer and complete the matching profile before the
session can enter a dashboard. The profile is created transactionally at the
authenticated UID and only if it does not already exist.

Existing profiles keep their stored role. Google sign-in does not infer or
replace it from the role currently displayed by the login form. If Google
reports that an email belongs to another sign-in method, PalliJob asks the user
to sign in with that method and connect Google from profile settings. Linking
requires the existing account's password again, then links the Google
credential to that same Firebase UID. `credential-already-in-use` is reported
without merging, deleting, or migrating either account. CVs, jobs, applications,
messages, notifications, and community data remain attached to their existing
UIDs.

Google-only accounts cannot use the password reset or password-based email
correction flow. PalliJob directs those users to manage their Google account.
Logout clears the Firebase session and local Google Sign-In state; it does not
revoke Google access or unlink the provider.

## Firebase Console setup

Follow the [environment runbook](FIREBASE_ENVIRONMENTS.md) for registration,
OAuth consent, authorized domains, signing fingerprints, and build inputs.
The working staging native installation uses the original bundle/package
identifier. The integration staging flavors require new app registrations.

## Manual staging test plan

Use only approved tester accounts and synthetic PalliJob data.

1. Test a first-time Google account as Student and as Employer. Cancel partway
   through onboarding, return later, select a role, complete the profile, and
   verify no dashboard appears before profile creation. Confirm the Google
   name/email are prefilled when available and missing fields remain editable.
2. Sign in with existing Student and Employer Google accounts. Confirm the
   stored role is preserved even when entering from the other role's login
   screen. Confirm verified Google users pass the signed-token verification
   gate, and an unverified claim does not.
3. Test Google account-picker cancellation, web popup closure/blocking, network
   loss, repeated taps, provider disabled, and malformed/missing native OAuth
   configuration. Confirm no duplicate requests and no sensitive values in
   logs.
4. With an existing Email/Password account, sign in and connect Google from
   profile settings. Confirm the UID, role, CV, jobs, applications, messages,
   notifications, and community ownership remain unchanged. Repeat with a
   Google credential already owned by another Firebase UID; confirm it is
   rejected and neither account is merged or deleted.
5. Sign out, verify the Firebase session ends, then sign in again with each
   linked provider. Confirm Google-only users are directed to Google for
   password/email management and password-based users retain reset and secure
   email-correction flows.
6. In Firestore Rules Playground or the isolated rules emulator, confirm
   unverified reads/writes remain denied and the existing historical chat
   ownership checks still reject mismatched employers.

## Rollout

Portable source changes are the `google_sign_in` dependency, Flutter auth UI,
Google/Firebase Auth integration, profile linking and onboarding behavior, and
regression tests. Firebase provider enablement, OAuth consent settings,
authorized domains, Android SHA fingerprints and refreshed `google-services`
files, plus iOS client IDs and URL scheme values, are project/build
configuration. Keep staging identifiers out of the production configuration.

Before production rollout, register the production apps and OAuth clients
separately, collect and approve production signing fingerprints, configure the
production OAuth consent details and domains, refresh only production native
Firebase config, review account-per-email policy, and test account collisions
and linking using approved accounts. No production configuration or Firebase
project was accessed or changed for this feature.

## Profile completion and rollout compatibility

Student profiles require a full name. Employer profiles require a full name
and a business name. The startup gate checks the server profile before routing
to either dashboard. Users with a saved role and missing or invalid names
resume completion under their existing UID and role after email verification.
The repair writes only invalid or missing required fields. It preserves
existing names and does not move jobs, CVs, applications, messages,
notifications, or community data. A profile with an unsupported or missing
role still needs support.

Both rules variants require a complete profile for protected features and
enforce the same UID and role restrictions on profile writes. The standard
variant additionally requires a verified email claim for those features. Users
can still read their own profile and repair required fields. Legacy users on
older clients may see permission errors until they update to a client with the
completion screen. Coordinate the app and rules rollout and check this flow in
staging before integration.

In staging, register a fresh Email/Password Student and Employer. Verify
that both can save their required fields and that each dashboard opens after
email verification. Repeat as a returning user with a synthetic incomplete
profile. Restart the app and open a protected URL before completing the
profile. Verify the existing role and UID are retained, protected data is
inaccessible during completion, and historical data is available afterward.
Repeat the legacy recovery path with a Google-authenticated test account.

## Trusted-provider policy and staging matrix

The in-app **Connect Google** action reauthenticates the signed-in password
account, checks its UID, and links to that account. Firebase processes ordinary
Google sign-in separately. It can automatically link trusted providers or
replace an untrusted provider when the incoming provider is authoritative.
Google is trusted for Gmail addresses. Google identities for addresses outside
Google-hosted domains can return a collision instead. Firebase can resolve a
Google-hosted sign-in without asking for the existing PalliJob password.
See [Firebase Auth verified-email behavior](https://firebase.google.com/docs/auth/users#verified_email_addresses),
[Google sign-in collision behavior](https://firebase.google.com/docs/auth/web/google-signin#handling-account-exists-with-different-credential-errors),
and [explicit Flutter account linking](https://firebase.google.com/docs/auth/flutter/account-linking).

Confirm the owner-reported one-account-per-email setting in the staging
console. Use separate synthetic accounts for each row. Record the UID,
provider list, verification claim, password access and protected data access
before and after each case. Keep token and credential values out of logs.

| Existing account | Google identity or action | What to verify |
| --- | --- | --- |
| Verified password | Same Gmail via Google sign-in | Check whether Firebase admits Google to the existing UID without the password and whether both methods still work. |
| Unverified password | Same Gmail via Google sign-in | Check whether Google receives the existing UID and whether the old password, including a previously issued session, can still access protected data. |
| Verified password | Same external non-Google-hosted email via Google sign-in | Check collision handling, UID and provider state. If a collision occurs, sign in with the original method and explicitly link. |
| Unverified password | Same external non-Google-hosted email via Google sign-in | Check collision handling and whether the existing verification gate still blocks protected data. |
| Verified or unverified password | Same Google Workspace email via Google sign-in, if applicable | Record behavior separately because Google may be authoritative for the hosted domain. Run once for each verification state. |
| Verified password | Explicitly connect a Google credential already attached to another UID | Reject the link and verify both UIDs, provider lists and ownership remain intact. |
| Verified password | Explicit connection with a wrong password, a cancelled picker, then a correct password with an unused credential | The first two attempts preserve provider state. The successful attempt preserves the UID and signs in with either linked method. |

The corrected owner-run Gmail test supersedes the earlier inconclusive
attempt. A verified Password account followed by Google Sign-In preserved the
original Firebase UID. The completed unverified Gmail staging diagnostic then
confirmed protected reads and acknowledged writes were denied before and after
same-email Google Sign-In, forced refresh returned `auth/user-token-expired`,
the original browser redirected to login, and a fresh Password login was
rejected. Google retained the UID and saved/reopened the synthetic CV. This
validates the previous SDK session and its protected operations, not every
previously issued ID token in isolation. Keep browser contexts and synthetic
test accounts isolated.

Testing a Google identity on a non-Google-hosted domain remains deferred until
a suitable dedicated test identity is available. It is an accepted unverified
risk for Web v1.0.0; the live previous-session verification above passed in
staging. Use the [environment runbook](FIREBASE_ENVIRONMENTS.md) for
authorized deployment and rollback.

For the owner-run prior-session check and the exact proposed Git contents, see
[Final staging security and Git integration](GIT_INTEGRATION_CHECKLIST.md).
