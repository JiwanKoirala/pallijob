# PalliJob v1.0.2

## Release notes

- Google onboarding saves a new Student or Employer profile under the signed-in UID and advances automatically after the server acknowledges the write and the email verification check completes.
- Returning Google users keep their account data. Legacy profiles keep their existing role and show only their missing required fields.
- Save shows progress, blocks repeat taps, and offers a retry if the connection stalls. The app preserves the entered values and uses the saved role if an earlier attempt already committed the profile.
- The Web startup screen describes PalliJob while Flutter initializes and offers a reload when startup fails. The optimized artwork keeps the v1.0.1 design and reduces the initial image payload.
- The public Web entry adds a canonical URL, share metadata, structured data and a sitemap. Staging and non-root URLs receive a `noindex` header.

## Onboarding diagnosis

The pre-change Save handler awaited the Firestore transaction without a form-level deadline and caught Dart exceptions. A Chrome run against the local emulators reproduced a disconnected Firestore read emerging from FlutterFire as a JavaScript-wrapped error. The error escaped the form’s Dart exception handler, leaving the user without a retry message. A stalled-write regression test also reproduced the unbounded wait. After a successful write, the callback started token validation and another server profile read from the session gate. For an interactive Google sign-in the Welcome screen owned a pushed Auth route. While that second read was pending the route could keep covering the session gate's progress screen. Back could uncover it, making it look as though Back completed registration.

The form handles wrapped errors, gives a stalled save a 15-second deadline, and keeps the entered values during recovery. It hands off a complete server profile or an acknowledged create or repair for the active UID. The session gate discards the auth route before checking the verification claim and opening the appropriate dashboard. A retry after an uncertain commit reads the existing profile and uses its stored role.

A read-only comparison found that the deployed staging Firestore rules match the checkout. The deployed production rules predate the stricter required-field checks in staging, and both versions allow well-formed owner profile creates and UID-preserving repairs. The controlled reproduction establishes the client failure mode. The original production incident has no captured network trace, so its specific trigger remains unconfirmed.

## Verification

- The full Flutter suite passed 285 tests, including timeout, duplicate Save, preserved input, legacy profile repair, exact-role routing, route removal, and the email verification gate. Static analysis passed.
- The dedicated local Firestore emulator rules suite passed 38 checks.
- The live staging Email/Password flow registered a synthetic user, restored the session, and let the same user log in and sign out while enforcing the verification gate. Firebase throttled verification-link generation with `TOO_MANY_ATTEMPTS_TRY_LATER`, so verified Email/Password dashboard entry remains pending on staging. The synthetic accounts are in staging. No production user records were used.
- Both production and staging JavaScript Web release builds succeeded. The existing `flutter_tts` WebAssembly dry-run warning remains. The release continues to use the existing CanvasKit configuration and self-retiring service worker.
- Chrome and the local Firebase emulators verified both synthetic Google roles, the offline Student Save and retry, automatic dashboard navigation, restoration on reload and logout. Staging opened the real Google provider popup. Finishing live Google OAuth requires dedicated Google test accounts.

## Web performance and SEO

The fresh public v1.0.1 baseline used Chrome Lighthouse mobile with 150 ms latency, 1.6 Mbps down, 750 Kbps up and 4× CPU throttling. Three cold runs yielded median FCP 0.31 s, LCP 0.65 s, TBT 0 ms, CLS 0 and Speed Index 6.65 s. LCP was measurable. The historical report did not include a trace that could establish its `NO_LCP` cause.

The paired Lighthouse comparison used the same Chrome mobile profile, throttling and local compressed HTTPS server for three cold runs per artifact. The v1.0.1 HTML and Dart entrypoint matched the production responses byte for byte. Medians are below.

| Metric | v1.0.1 | v1.0.2 |
| --- | ---: | ---: |
| First Contentful Paint | 0.26 s | 0.25 s |
| Largest Contentful Paint | 0.60 s | 0.25 s |
| Total Blocking Time | 0 ms | 0 ms |
| Cumulative Layout Shift | 0 | 0 |
| Speed Index | 7.61 s | 4.44 s |
| Total transfer | 3.74 MB | 3.49 MB |
| Main-thread work | 2.19 s | 1.89 s |

Speed Index improved 42% and remains above the aspirational 4 s target. The first Flutter frame remained about 17.5 s cold and about 10.5 s warm in three paired Chrome Slow 4G traces. The candidate reached its first usable screen in about 17.8 s cold and 10.6 s warm. The older build had no equivalent usable-screen marker. The release improves the visible wait and transfer size, with no demonstrated cold Flutter startup improvement.

The signed-out startup trace recorded CanvasKit and the Dart entrypoint as the largest transfers. The public baseline downloaded about 1.54 MB of compressed Chromium CanvasKit and 0.76 MB of compressed Dart JavaScript. The entrypoint was 3.43 MB uncompressed before and after. Startup loaded FlutterFire’s Firebase JavaScript modules and Auth support, with zero Firestore document requests observed before the signed-out screen. Dashboard widgets start their own queries after the role and verification gates. This release keeps the existing renderer and SDK, and leaves chat, community, and learning code within the existing application bundle. Splitting the bundle would require release-compatible deferred chunk URLs for tabs left open across deploys.

The Hosting build produces immutable paths for the two CanvasKit variants used by this JavaScript release. The build keeps the unversioned paths for previous clients and preserves revalidation for HTML, bootstrap and other unversioned resources. In the live Chrome check, production revalidated the warm CanvasKit WASM with a 263 B response. Staging used the disk cache with zero network bytes on both a new tab and reload. The loopback replay transferred WASM again on warm visits, so those paired timing measurements do not capture the live cache benefit.

| Branding asset | Before | After |
| --- | ---: | ---: |
| Startup mark | 37,702 B | 9,306 B |
| Flutter mark | 101,620 B | 20,862 B |
| Flutter wordmark | 168,776 B | 32,154 B |
| **Total** | **308,098 B** | **62,322 B** |

The three files are 79.8% smaller. Native and PWA icons and the 634 × 333 social artwork retain their PNG format. The public HTML includes an accessible heading, a viewport, a canonical URL, Open Graph and Twitter metadata, and `WebApplication` structured data. The production sitemap lists only the root. The staging build omits a sitemap and sends `noindex` for the root and deep links. Private data remains behind Firebase Auth and Firestore rules. [Flutter Web deployment guidance](https://docs.flutter.dev/deployment/web) · [Firebase Hosting headers](https://firebase.google.com/docs/hosting/full-config)

## Screenshots

- Mobile initial loading under Slow 4G. [v1.0.1](screenshots/v1.0.2/loading-before.png) · [v1.0.2](screenshots/v1.0.2/loading-after.png)
- Synthetic Google Student. [Profile](screenshots/v1.0.2/google-student-profile.png) · [Offline Save](screenshots/v1.0.2/google-student-offline.png) · [Dashboard](screenshots/v1.0.2/google-student-dashboard.png)
- Synthetic Google Employer. [Profile](screenshots/v1.0.2/google-employer-profile.png) · [Dashboard](screenshots/v1.0.2/google-employer-dashboard.png)

## Production deployment and rollback

1. Staging Hosting release `3b2e8bbcc14543e9` was deployed with approval. The live HTML matches the staging build, and the staging crawler and cache headers were checked. Complete the remaining live synthetic-account tests before production approval. For amendments, regenerate the staging artifact with `node tool/build_hosting_web.mjs staging` and use `firebase.hosting.staging.local.json` with project `pallijob-staging-34849`.
2. Obtain separate approval for the merge and production deployment. Record the known-good v1.0.1 Hosting version in production Release history. Build from the approved merged commit with `node tool/build_hosting_web.mjs production` and verify `version.json`, the bootstrap hash, the project IDs, and staging and production indexing headers.
3. Deploy the approved production artifact using `firebase deploy --only hosting --config firebase.hosting.production.local.json --project pallijob-1`. Check the signed-out landing page, retry behavior, canonical metadata, social image, sitemap and release identifiers. Monitor aggregate startup and authentication errors without inspecting real account records.
4. If a regression requires rollback, select the recorded v1.0.1 Hosting version in Firebase Console → Hosting → Release history and choose **Roll back**. Check a fresh visit and a warmed browser for the restored version and bundle. Firestore rules and user profiles require no rollback. [Firebase Hosting rollback instructions](https://firebase.google.com/docs/hosting/manage-hosting-resources#roll-back)
