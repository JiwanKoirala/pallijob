# PalliJob v1.0.4

## Responsive Web design

- Student dashboards add Korean-inspired desktop artwork, shortcuts for jobs and learning, and cards for Community, translation, interview preparation, and the Work & Visa Guide. The job feed remains in the central column and scrolls independently.
- Employer dashboards use the same layout with Korean-language shortcuts for job management, applications, notifications, and private messages.
- The Community button uses a people icon, a visible label where space allows, and an accessible name and tooltip. Wider navigation bars spell out **Applications**.
- Search, job details, applications, Community, Work FAQ, login, and registration use a consistent desktop background and bounded content width. Private chat keeps its existing layout.
- Tablets use a centered content column from 768 logical pixels. Compact desktop panels appear from 1100, with full panels from 1400. Large system text prioritizes the central column.
- Illustrations are drawn with Flutter vectors inside the deferred dashboard code. The artwork adds no asset download or database read.

## Visual review

The screenshots show local Chrome renders with synthetic job listings and names. The before and after desktop captures use the same 1440 × 900 viewport and fixtures.

| Preview | Screenshots |
| --- | --- |
| Student desktop | [Before at 1440 × 900](screenshots/v1.0.4/before-desktop-1440.webp) · [After at 1440 × 900](screenshots/v1.0.4/desktop-1440.webp) · [1920 × 1080](screenshots/v1.0.4/desktop-1920.webp) |
| Student laptop, tablet, and mobile | [1280 × 800](screenshots/v1.0.4/laptop-1280.webp) · [768 × 1024](screenshots/v1.0.4/tablet-768.webp) · [390 × 844](screenshots/v1.0.4/mobile-390.webp) |
| Employer desktop | [1440 × 900](screenshots/v1.0.4/employer-1440.webp) |

## Validation

- Flutter static analysis and 85 focused widget tests passed. The checks cover both roles, all five requested viewports, the compact breakpoint at 1100 pixels, long personalized names, long Korean and English listing titles, 2× mobile text, and navigation to Community, job search, job details, applications, and the Work FAQ.
- Local Chrome screenshots cover the five requested viewports. The desktop preview also resizes to 1152 and 960 logical pixels, the effective widths of a 1440-pixel viewport at 125% and 150% browser zoom.
- Local staging and production JavaScript release builds preserve the deferred dashboard chunks and the existing Hosting build pipeline. The Flutter WebAssembly dry run reports the existing `flutter_tts` JS interop warning.
- The v1.0.2 loading shell, SEO and cache setup remain in place. Existing Web and native translation continue to use the same providers. The API availability and first-use model download limits are documented in the [v1.0.3 release notes](RELEASE_v1.0.3.md).

## Cold startup

Three cold runs per version in Chrome 158 on macOS used locally served production artifacts, a 390 × 844 viewport, 4× CPU throttling, 150 ms latency, 200 KB/s download, and a fresh browser profile per run.

| Median | v1.0.3 | v1.0.4 |
| --- | ---: | ---: |
| Loading shell FCP and LCP | 0.208 s | 0.208 s |
| First Flutter frame | 16.835 s | 16.826 s |
| Signed-out Student welcome button available | 17.233 s | 17.225 s |

The initial JavaScript grew from 2,875,967 to 2,881,948 bytes raw, or about 1 KB with local Brotli compression. CanvasKit was byte-identical and dashboard code remains deferred. The measured cold-start delay is still about 17 seconds under these throttled conditions. These runs end at the welcome control and do not measure authenticated dashboard load or production CDN performance.

Staging deployment, live visual verification, merge, and production release are pending approval.
