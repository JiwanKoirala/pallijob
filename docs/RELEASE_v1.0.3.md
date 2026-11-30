# PalliJob v1.0.3

## Changes

- Web job details use the browser's on-device Translator API for Korean-to-English translation. English mode translates the title, description, location, requirements and Korean free-text schedule. Original mode immediately restores the source text. Structured schedules, work types, wages, visa codes and identifiers stay outside the translation request.
- Web chat can translate Korean messages to English and English messages to Korean on demand. The original message stays visible. PalliJob sends no listing or chat text to a translation service. The existing Android ML Kit and iOS Apple Translation channels still handle native translation.
- The first request can prepare browser language resources and shows progress while it does. Failed requests preserve the original and offer a retry. Unsupported browsers preserve the original and explain the limitation. The app keeps a bounded in-memory job translation cache keyed by exact source text and language pair and coalesces concurrent requests for the same text. A change to a listing's text prevents reuse of its old translation. Browse cards and search continue to use the original listing text. Chat results stay in the conversation view's existing in-memory state and are excluded from the shared cache.
- Student and Employer dashboards greet users by their saved name and show a role-specific subtitle. The greeting reuses the profile already read during sign-in and updates after a successful name edit. Profiles without a name still receive the generic greeting.

## Provider and compatibility

The original shared service rejected Web at its platform guard before invoking the native method channel. Job details and chat both delegated to that service. Job details also omitted location and free-text schedule from the translation request.

The browser adapter checks API presence and each direction at runtime. It uses a secure context and creates a translator from a user action, which matters when Chrome needs to download a model. Eligible desktop Chromium browsers can support the API. Availability depends on browser, device, policy, and the language pair. Safari, Firefox, and mobile Web users should expect the original-text fallback where the API is absent. The browser downloads its own model on demand. PalliJob adds no provider key, service dependency, or Firebase billing requirement. [Chrome Translator API and language support](https://developer.chrome.com/docs/ai/translator-api) · [Browser compatibility](https://developer.mozilla.org/en-US/docs/Web/API/Translator#browser_compatibility)

We evaluated browser-side OPUS-MT through Transformers.js. The reviewed quantized Korean-to-English merged decoder alone is about 60 MB and the reverse model's reviewed encoder alone is about 110 MB, before the other weights and runtime. Shipping those checkpoints would require wider device, model quality, licensing, and storage validation. A hosted translation fallback would add operational cost and require a separate privacy review for chat. [Korean-to-English ONNX weights](https://huggingface.co/Xenova/opus-mt-ko-en/tree/main/onnx) · [English-to-Korean ONNX weights](https://huggingface.co/noticemkjung/opus-mt-tc-big-en-ko-ONNX/tree/main/onnx)

## Validation and deployment

- Static analysis and 73 focused Flutter tests passed, including translated fields, Original switching, stale results after an edit, retry, duplicate requests, private-cache exclusion, and the Android and iOS channel contracts.
- Chrome 158 on macOS translated a Korean test listing copied read-only from staging in a local Flutter Web build. The browser translated a synthetic English chat sentence to Korean through the compiled chat service. A separate browser probe with the API absent kept the original listing and showed the unsupported message. A first-time model setup failure also showed the retry state.
- Local staging and production JavaScript Web builds succeeded. The translation-only production build increased the entrypoint by 701 uncompressed bytes from v1.0.2. The build keeps deferred dashboard chunks and adds no startup model download.
- The dashboard greeting follow-up passed 67 focused session, dashboard, and profile tests, including verified-name handoff without a reread, successful-save updates, and narrow layouts with long names at 2× text size.
- The owner manually confirmed that translation worked on the live v1.0.3 staging preview. The confirmation did not specify a browser, translation direction, or screen. Authenticated staging chat and the greeting were not verified by that check.
- Physical Android and iOS translation and additional browser/device combinations remain unverified.

The first model download requires an internet connection and sufficient device storage. When the API is missing or the requested pair is unavailable, users can continue to read the original. Job details offer Korean-to-English translation, and chat offers both directions.

Production rollout was approved for Firebase Hosting only on `pallijob-1`. The retained v1.0.2 Hosting rollback target is `1a29a8818da49ae0`. The deployed source commit and Hosting version are recorded in the [GitHub release](https://github.com/JiwanKoirala/pallijob/releases/tag/v1.0.3).
