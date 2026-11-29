# Public repository and application release

## Audit result

**GitHub visibility: NOT READY.** Obtain contributor privacy and publication
approval before switching this private repository to public. Production
deployment is a separate decision.

The remote audit covered 47 commits and 508 unique reachable blobs from five
branches and the advertised pull request refs. No tags were advertised. The
local review also covered 122 commits and 562 unique reachable blobs,
including local tool checkpoint refs. Publish the reviewed branch only and
keep local checkpoint refs and reflogs local.

The authenticated GitHub review covered PRs #1–#4, including their titles,
bodies, discussions, reviews, and review comments. The API returned zero
comments, reviews, linked PR attachments, standalone issues, releases,
Actions runs, and Actions artifacts. PR #4 was open and mergeable with base
`main`. The repository API reported zero active repository webhooks and zero
GitHub deployments. Recheck if any of those surfaces change
before the visibility switch. The audit covers available repository and
GitHub API data. It cannot certify deleted or unadvertised server-side
objects or external services.

- Pattern scans found no private keys, service-account keys, common provider
  tokens, signed JWTs, or database-dump markers. The historical filename
  review found no signing files, credential exports, or packaged apps. The historical literal-password search
  matched a password visibility label only. No production user records were accessed during the audit.
- Firebase client API keys appeared in app registration files and Dart options.
  Project IDs, app IDs, and OAuth client IDs are client identifiers. Verify
  that the keys are restricted to appropriate Firebase APIs and that deployed
  Rules and IAM enforce data access. Keep OAuth client **secrets**, Admin SDK
  credentials, signing keys, provisioning files, passwords, and raw tokens
  outside Git. [Firebase API key guidance](https://firebase.google.com/docs/projects/api-keys)
- Git author and committer metadata contains two distinct non-noreply email
  addresses. Public visibility exposes old metadata. Changing Git settings
  affects future commits only. Obtain affirmative permission or leave this
  repository private and separately approve a publication approach that
  respects contributor privacy.
- All 36 tracked image and icon files examined before the README additions
  matched Flutter template assets byte-for-byte. The two new screenshots
  contain no account data. Preserve applicable third-party notices and
  confirm ownership of contributor work and the rights to distribute learning
  text and translations. The audit confirmed official links in the app. It
  did not prove authorship or grant permission to redistribute source material.
- No project-wide license is declared or selected. A public GitHub repository
  can be viewed and forked under GitHub's terms. Broader reuse rights require
  an appropriate license authorized by the rights holders.
  [GitHub licensing](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository) ·
  [GitHub visibility](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/managing-repository-settings/setting-repository-visibility)

## Public source-code publication

1. Obtain affirmative consent to expose the two historical email addresses and
   confirm contributor and institutional publication rights. Keep the address
   list private. Review the exact [redistribution inventory](THIRD_PARTY_NOTICES.md#publication-clearance-inventory).
   A decision to publish source visibly can be made without choosing a license.
2. Complete the publication baseline in the Firebase Console checklist below.
   This verifies the deployed access boundary before its client configuration
   and rules are easier to discover.
3. Approve the PR #4 merge and the repository visibility change separately.
   Reconfirm that any external CI or integration has no unapproved deploy
   trigger on `main`. Production deployment and the two live OAuth tests below
   are separate from publishing the source.

## Consolidated Firebase Console security checklist

Confirm the project ID before each review. Use `pallijob-staging-34849` for
staging and `pallijob-1` for production. The audit did not access the production
project.

| When | Console area | Verify |
| --- | --- | --- |
| Before publishing source | Google Cloud Console → APIs & Services → Credentials | For each current or historical client key that remains active, confirm it is restricted to the Firebase APIs it needs. Review platform application restrictions where supported and Auth quotas. Keep OAuth client secrets and service-account keys out of Git. |
| Before publishing source | Firebase Console → Firestore Database → Rules and Project settings → Users and permissions | Check the deployed rules in both projects for unintended public access to private records. Verify least-privilege Firebase and Google Cloud IAM. Check Storage rules and bucket IAM if a bucket is in use. |
| Before deploying production | Firebase Console → Authentication → Sign-in method, Settings, and Templates | Confirm Google and Email/Password configuration, one-account-per-email policy, authorized domains, verification and reset action URLs, and staging/production separation. |
| Before deploying production | Firebase Console → Project settings → General → Your apps | Verify app IDs, Android package and approved SHA-1/SHA-256 signers, iOS bundle ID and Google callback scheme, and the correct Web Auth domain. Refresh the production Android Google OAuth config and verify distribution signing. |
| Before deploying production | Firebase Console → Firestore Database → Rules and Indexes, Hosting → Release history | Compare deployed rules and indexes with the reviewed revision. Confirm the intended rules and required indexes, rollback snapshots, Hosting version, and existing-client readiness. |

## Production-only review

- Preserve the completed dedicated Gmail previous-session diagnostic evidence
  and the deferred non-Gmail Google identity collision test as an unverified
  risk. Retain prior successful build, onboarding, repair, and OAuth evidence.
  [Staging verification](GIT_INTEGRATION_CHECKLIST.md)
- Complete the production rows in the Firebase Console checklist. Confirm a
  privacy notice and staffed support and data deletion path before accepting
  real users. For store distribution, verify the stores' privacy, account
  deletion, and user-generated-content requirements. [Apple App Review](https://developer.apple.com/app-store/review/guidelines/) ·
  [Google Play User Data](https://support.google.com/googleplay/android-developer/answer/10144311)
- Obtain separate deployment approval and follow the rollout below.

### v1.0.0 Google Auth verification and remaining risk

The dedicated Gmail previous-session diagnostic later passed in staging. Its
unverified Password session could not perform protected reads or acknowledged
writes before or after forced refresh; forced refresh returned
`auth/user-token-expired`; same-email Google Sign-In retained the Firebase UID
and could save and reopen the synthetic CV; the original browser redirected to
login; and a fresh Password login was rejected. This covers the prior SDK
session and its operations, not every previously issued ID token in isolation.

The non-Gmail Google identity-collision and UID-preservation case remains an
accepted unverified risk for the Web v1.0.0 release because no dedicated
non-Gmail Google identity is available. This deferral does not change Firebase
Authentication behavior or the Firestore authorization boundary. Retest the
case with an isolated staging identity before broadening provider support or
relying on collision behavior in an account-recovery decision.

### v1.0.0 production Web verification

The owner approved and completed the v1.0.0 production Web release on
2026-11-29. The deployed source commit is `0630f60`, the Hosting version is
`a2a3038a0f673d5f`, and the build artifact version is
`b140bf5af05ae1eb8f05a9da`. All six owner-run human production smoke checks
passed, including normal rendering, visible Google Sign-In, and approved
Google and Email/Password login and sign-out. The immediate Hosting rollback
target is `f474a3032b64622c`.

## Production rollout checklist

After explicit authorization, build and inspect artifacts from the reviewed
commit and keep production and staging artifacts separate. Release
repair-capable clients before enforcement of complete profiles. Coordinate
retirement or support of older clients. Confirm the rollback snapshots preserve
the historical chat ownership fix. Then deploy Hosting and Firestore Rules
separately with explicit project arguments. Observe sign-in, profile repair,
protected reads, and moderation readiness using approved test accounts.
Restore the previous approved Hosting release or reviewed Rules snapshot if
needed. [Build, deploy, and rollback procedures](FIREBASE_ENVIRONMENTS.md)

Prior evidence remains available: 279 Flutter tests, 38 checkpoints per
Firestore rules variant, 13 Android signing checks, 5 native configuration
tests, inspected staging builds on Web, Android, and iOS, and six successful
owner-run production Web smoke checks. The two accepted Google Auth risks
above remain unverified.
