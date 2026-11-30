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
- The live staging Email/Password flow registered a synthetic user, restored the session, and let the same user log in and sign out while enforcing the verification gate. Firebase throttled verification-link generation with `TOO_MANY_ATTEMPTS_TRY_LATER`, so verified Email/Password dashboard entry remains pending on staging.
- Both production and staging JavaScript Web release builds succeeded. The existing `flutter_tts` WebAssembly dry-run warning remains. The release continues to use the existing CanvasKit configuration and self-retiring service worker.
- Chrome and the local Firebase emulators verified both synthetic Google roles, the offline Student Save and retry, automatic dashboard navigation, restoration on reload and logout. Staging opened the real Google provider popup. The owner approved the release and deferred end-to-end live Google Student and Employer onboarding. Both paths remain unverified on live staging.
- **Production Google Employer onboarding verified manually by the owner.** Using a newly created Google account on v1.0.2, the owner signed in, completed the Employer profile, saved it, and reached the Employer dashboard automatically. Production Google Student onboarding remains unverified.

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

Speed Index improved 42% and remains above the aspirational 4 s target. The first Flutter frame remained about 17.5 s cold and about 10.5 s warm in three paired Chrome Slow 4G traces. The candidate reached its first usable screen in about 17.8 s cold and 10.6 s warm. The older build had no equivalent usable-screen marker. The original staging release improved the visible wait and transfer size. The cold startup follow-up below measures the later Dart bundle change.

The signed-out startup trace recorded CanvasKit and the Dart entrypoint as the largest transfers. The public baseline downloaded about 1.54 MB of compressed Chromium CanvasKit and 0.76 MB of compressed Dart JavaScript. The entrypoint was 3.43 MB uncompressed in the v1.0.1 baseline and the original v1.0.2 staging artifact. Startup loaded FlutterFire’s Firebase JavaScript modules and Auth support, with zero Firestore document requests observed before the signed-out screen. Dashboard widgets start their own queries after the role and verification gates. The original staging artifact kept dashboard feature code in the entrypoint. The follow-up below records its deferred loading in the final release.

The Hosting build produces immutable paths for the two CanvasKit variants used by this JavaScript release. The build keeps the unversioned paths for previous clients and preserves revalidation for HTML, bootstrap and other unversioned resources. In the live Chrome check, production revalidated the warm CanvasKit WASM with a 263 B response. Staging used the disk cache with zero network bytes on both a new tab and reload. The loopback replay transferred WASM again on warm visits, so those paired timing measurements do not capture the live cache benefit.

| Branding asset | Before | After |
| --- | ---: | ---: |
| Startup mark | 37,702 B | 9,306 B |
| Flutter mark | 101,620 B | 20,862 B |
| Flutter wordmark | 168,776 B | 32,154 B |
| **Total** | **308,098 B** | **62,322 B** |

The three files are 79.8% smaller. Native and PWA icons and the 634 × 333 social artwork retain their PNG format. The public HTML includes an accessible heading, a viewport, a canonical URL, Open Graph and Twitter metadata, and `WebApplication` structured data. The production sitemap lists only the root. The staging build omits a sitemap and sends `noindex` for the root and deep links. Private data remains behind Firebase Auth and Firestore rules. [Flutter Web deployment guidance](https://docs.flutter.dev/deployment/web) · [Firebase Hosting headers](https://firebase.google.com/docs/hosting/full-config)

## Cold startup follow-up

Chrome DevTools first profiled the original v1.0.2 staging release, then used three fresh browser sessions per artifact against the same loopback HTTPS server and Brotli settings. Both runs used 150 ms latency, 1.6 Mbps down, 750 Kbps up, 4× CPU throttling, and the same mobile viewport. The browser tapped **Continue as Student**, found the login controls, and tapped **Log in** with empty fields. The validation response confirmed the Flutter form handled input without making an authentication request. A fixed 400 ms allowance between observing the form controls and the validation tap was included in both runs.

| Cold median | Original v1.0.2 staging artifact | Deferred dashboard build |
| --- | ---: | ---: |
| Shell FCP / LCP | 0.21 s / 0.21 s | 0.20 s / 0.20 s |
| Flutter engine ready | 15.12 s | 14.44 s |
| Firebase initialization complete | 17.29 s | 16.60 s |
| First Flutter frame | 17.50 s | 16.81 s |
| Welcome screen ready | 17.76 s | 17.10 s |
| Login controls appeared after role tap | 18.52 s | 17.79 s |
| Login form responded to the validation tap | 19.07 s | 18.34 s |
| Initial Dart JS | 3,436,318 B | 2,874,327 B |
| Entrypoint transfer in the replay | 901,184 B | 766,660 B |

The live staging baseline used Firebase Hosting’s compression and reached the login controls at 16.97 s and the validation response at 17.55 s in one run. CanvasKit transferred 1.54 MB and took 12.35 s from request start through download. The Dart entrypoint transferred 765 KB in parallel. In the replay, the entrypoint download finished about 0.1 s before Flutter reported it ready. That interval includes parsing, evaluation, and callback scheduling. Chrome’s total script execution through the validation response declined from 1.73 s to 1.64 s. Firebase initialization remained about 2.15 s, with the Firestore module taking about 1.57 s. The candidate measured about 0.33 s between starting Auth restoration and receiving the first signed-out state.

On the updated staging release, three fresh browsers received a validation response at 17.60 s, 16.71 s, and 16.18 s. The latter two traces recorded Brotli and about 650 KB for the entrypoint. The first trace transferred 837 KB without recording the encoding. The controlled replay above is the comparison to use for the measured improvement. The live probe also confirmed the versioned part had an immutable cache header and `noindex`.

Web builds load the matching dashboard and its feature code only after the existing authentication, role, and verification checks. Chrome requested zero dashboard parts through login. Native builds still construct the same dashboard directly. The hosting build places Dart JS and its deferred parts under the same content-addressed path. A release-mode Chrome probe with a synthetic session loaded the Student and Employer dashboards from their pinned parts. Blocking the parts showed the retry screen, and Retry loaded the dashboard once Chrome could reach them again. An old tab can reload after a deployment removes its pinned parts.

CanvasKit remains the largest cold transfer. A future release can evaluate a smaller renderer or compatible WebAssembly build after resolving the existing plugin limitation. Deferring Firebase’s Firestore SDK would require a supported loading boundary for every Firestore caller. The signed-out interactivity measurements do not establish a speedup for restoring an authenticated dashboard. [Flutter deferred components](https://docs.flutter.dev/perf/deferred-components) · [Flutter Web deployment and caching](https://docs.flutter.dev/deployment/web)

## Screenshots

- Mobile initial loading under Slow 4G. [v1.0.1](screenshots/v1.0.2/loading-before.png) · [v1.0.2](screenshots/v1.0.2/loading-after.png)
- Synthetic Google Student. [Profile](screenshots/v1.0.2/google-student-profile.png) · [Offline Save](screenshots/v1.0.2/google-student-offline.png) · [Dashboard](screenshots/v1.0.2/google-student-dashboard.png)
- Synthetic Google Employer. [Profile](screenshots/v1.0.2/google-employer-profile.png) · [Dashboard](screenshots/v1.0.2/google-employer-dashboard.png)

## Production deployment and rollback

1. Staging Hosting release `c211525a1350e93f` includes the startup follow-up and supersedes `3b2e8bbcc14543e9`. The live HTML matches the staging build. The staged crawler and cache headers were checked. The owner approved the merge and Hosting-only production deployment and deferred the remaining live Google onboarding tests. For amendments, regenerate the staging artifact with `node tool/build_hosting_web.mjs staging` and use `firebase.hosting.staging.local.json` with project `pallijob-staging-34849`.
2. The approved v1.0.1 rollback target is Hosting version `54d355a083add8dc`. Build from the merged commit with `node tool/build_hosting_web.mjs production` and verify `version.json`, the bootstrap hash, the project IDs, and staging and production indexing headers.
3. Deploy the approved production artifact using `firebase deploy --only hosting --config firebase.hosting.production.local.json --project pallijob-1`. Check the signed-out landing page, retry behavior, canonical metadata, social image, sitemap and release identifiers. Monitor aggregate startup and authentication errors without inspecting real account records.
4. If a regression requires rollback, select v1.0.1 Hosting version `54d355a083add8dc` in Firebase Console → Hosting → Release history and choose **Roll back**. Check a fresh visit and a warmed browser for the restored version and bundle. Firestore rules and user profiles require no rollback. [Firebase Hosting rollback instructions](https://firebase.google.com/docs/hosting/manage-hosting-resources#roll-back)

The [GitHub release](https://github.com/JiwanKoirala/pallijob/releases/tag/v1.0.2) records the deployed source commit and Hosting version.
