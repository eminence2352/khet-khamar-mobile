# Current UI implementation and evidence

Updated 2026-10-08. The user authorized implementation after accepting the blue-glass direction. Source implementation and final APK are complete. Final signature verified; the final full Flutter suite was not rerun after the user prioritized delivery over repeated checks. Physical-device performance and gallery acceptance remain pending. See BUILD_PLAN.md for final build evidence and DEPLOYMENT.md for laptop/live environments.

## Accepted direction

Minimal, sky-blue/pearl glass surfaces, deep ink text and restrained peach reflection. No green UI palette. Preserve Flutter/Material navigation and all existing features. Use the supplied glass references as direction, not fixed screenshot dimensions.

Home has **no For you / Following selector**. Discover (person-plus) is in the top bar with notifications and messages. Connections (people) is below it, above the composer. Follow relationships/routes remain available; removing the home selector does not delete data. The marketplace uses the same design language.

Original generated proposals and prompts are under `design/proposals/2026-10-07/`. Their people, data and images are fictional. Their paired Discover/Connections controls and feed selector are superseded by the user's final layout decision. The new launcher logo was separately requested and implemented on 2026-10-08.

## Shared system

| Token | Implemented value |
| --- | --- |
| Primary | `#1765B1` (darkened from proposal blue for white-button contrast) |
| Sky / pearl | `#BDDDF2` / `#F4F8FC` |
| Ink / slate | `#182D44` / `#526C85` |
| Peach | `#F1C7B4`, decorative background reflection only |
| Typography | Bundled Manrope, with Noto Sans Bengali fallback; OFL licenses alongside font files |
| Spacing | 4/8/12/16/20/24/32 logical pixels |
| Surfaces | 20px radius, translucent pearl gradient, light rim, one soft shadow |
| Content width | Shared AppContent defaults to maximum 720 logical pixels |

Source: `core/theme/app_theme.dart`, `core/widgets/glass_surface.dart`, `core/widgets/user_avatar.dart`. Both light and dark themes are defined; most visual review covers light mode. Materials adapt to system brightness. No per-post blur filter, looping animation or decorative network bitmap. Reduced-motion preference disables the post-like switch animation. Standard Material controls retain semantics and pressed/focus states.

## Section-by-section changes

| Section | Source and behavior | Evidence / limitations |
| --- | --- | --- |
| Theme and navigation | `main.dart`, shared theme/widgets. Fixed backdrop; styled cards, inputs, buttons, sheets and navigation. Main tabs instantiate on first visit and retain state; notification listener no longer rebuilds all tabs every poll. | Analyzer/widget coverage; physical frame timings not measured. |
| Feed | `feed_screen.dart`, `post_card.dart`: top Discover, lower Connections, avatar composer, lazy continuous list, near-end pagination, explicit retry/load-more fallback, retained scroll position, like/comment/save controls. | Existing feed mutation/account reset tests retained; new narrow/large-text render checks. |
| Photos in content | `natural_image.dart`: original aspect ratio, contain layout, decode size near displayed width capped at 2048px. Marketplace thumbnails contain full product images; detail uses natural ratio. | Existing real 3:4 and 4:3 layout tests pass; remote slow-network photos need phone review. |
| Profile photo | `profile_photo_sheet.dart`, `user_api.dart`, profile/model/widgets; preview, progress, retry, cancel, remove confirmation, initials fallback. Gallery requests at most 1024px and quality 88; backend maximum 5MB. | Backend ownership/signature/persistence tests; widget failed-upload retry test. Actual Android picker not exercised this session. |
| Avatar propagation | User/profile/feed/comment models and API fields; feed, comments, community, inbox, notification actors, group posts/comments/members/requests and marketplace seller detail share UserAvatar. Own feed/comment avatars follow current profile state. | Backend join fields source-reviewed; user update/post propagation tested. Some off-screen cached data refreshes when revisited/refreshed. |
| Marketplace | Browse/search/filter sheet, adaptive listing card, BDT price/unit, status, detail, seller reviews, editor. Same surfaces and typography as feed. | Existing required-field/navigation coverage; fixture render and narrow/large-text checks. Full two-user buy/seller flow pending. |
| Weather backend | `services/weather.js`: validates current, 7 daily entries and 168 hourly entries; explicit Celsius/mm/km/h, Asia/Dhaka; current day/night; preserves 10-minute cache. | Upstream fixtures/error/unit checks; live Dhaka service returned 7 days and 168 hours on 2026-10-08. |
| Weather UI | `weather_dashboard.dart`, `weather_data.dart`, `weather_condition.dart`, `hourly_chart.dart`: actual-condition artwork, current/day selection, daily strip, temperature/rain/wind chart, tap/drag/slider, expandable hourly values. Rain mm and probability % are separate; missing values use an em dash. | Metric switching and missing-value tests; chart includes zero for rain/wind, selected hour labels, actual timezone/fetch timestamp. Forecast data is never synthesized from daily ranges. |
| Weather/news shell | Existing town selection, Weather and News & resources tabs, source links and share-to-feed preserved. | New actual WeatherScreen layout fixtures; live upstream check is service evidence, not phone UI acceptance. |
| Auth/settings | Branded login/signup; removed hardcoded demo login shortcuts; scrollable forms; server selector available in all builds. Settings role header no longer has a fixed clipping height. | Login/server small-screen checks; old navigation/session tests retained. |
| Secondary social screens | Global theme applies to groups, community, messages, notifications and comments. Community segmented navigation can scroll horizontally at large text sizes. Reply indentation stops growing after depth three. | Existing notifications/private-group/navigation regressions; no claim that every secondary view received manual visual review. |
| Brand | `assets/brand/app-icon.png`, Android mipmap launchers, login/signup. Blue/pearl sprout over field/book shapes; density-specific Android icons. | Source and packaged APK checks; launcher masking/cache still requires actual phone review. |
| Backend environments | Migration010 avatar column, image storage adapter, verified DB TLS configuration, laptop/live environment examples, Render blueprint, live-demo build script. | Local backend tests; real Cloudinary/TiDB/Render pending. Details in DEPLOYMENT.md. |

## Profile/upload contracts

- Migration `010_profile_photos.sql` adds nullable `users.avatar_url`; existing users keep initials.
- `GET /users/me` includes `avatar_url`; ordinary profile editing cannot inject arbitrary avatar URLs.
- `POST /users/me/avatar`: authenticated multipart `image`, JPEG/PNG/WebP <=5MB; signature checked, own-user update, returns `avatar_url`.
- `DELETE /users/me/avatar`: authenticated own-user reference removal.
- Upload failures preserve the previous avatar; duplicate submit is disabled. Session epoch prevents old-account completion from refreshing new-account UI.
- Content/avatar upload uses `services/image_storage.js`: local or server-side Cloudinary; new filenames are UUIDs. Client secrets never ship in the APK.
- Replacement/removal does not delete old/shared image assets. Orphan cleanup is a documented future limitation, not a tested retention policy.

## Responsive and performance evidence

New `mobile/test/redesign_test.dart` covers real app widgets with fixture data and the bundled fonts. It checks small widths, 2x text, real weather metric interactions, photo-preview upload failure/retry and strict private-IP recognition. It also renders review PNGs under `artifacts/ui-review/`. PNGs are headless Flutter widget renders with fixture content, **not physical-device screenshots or performance measurements**. Final exact checks/totals live in BUILD_PLAN.md.

The code reduces likely work through lazy lists/tabs, bounded image decoding, scoped notification rebuilds and cheap glass fills. These are implementation choices, not measured speed gains. No FPS, memory or before/after baseline claim is made. Remaining device work:

- Two Android phones, ordinary and large text, portrait/landscape, keyboard and gallery.
- Real populated feed and marketplace: scroll, tab-return position, uploads, offline/retry.
- TalkBack navigation, contrast on actual composited surfaces and dark-mode visual pass.
- Profile/release-mode frame timing and memory on a physical phone; record model/OS/refresh rate. Debug APK performance is not release evidence.
- Local and Cloudinary image persistence after API restart and eventual deployment; local and cloud stores are separate.

No Android device was attached in `adb devices -l` on 2026-10-08. Prior user-reported same-Wi-Fi success applies to the earlier build. Continue with DEVICE_TESTING.md before calling the redesigned phone experience accepted.

## Implementation log

2026-10-08: read project plan and relevant source; applied the installed redesign skill and approved direction. Implemented shared system, avatar API/UI, feed/navigation, marketplace, visual/hourly weather, auth/server settings and custom launcher mark. Applied migration010 locally. Added environment/storage/TLS preparation while retaining laptop defaults. Removed vulnerable nodemon dependency in favor of Node's watch mode; compatible dependency fixes yield zero npm audit findings. No cloud deployment, Git push, role promotion or firewall change.

Test development caught a widget-test file-IO timing issue and a duplicate weather helper import; both corrected. Screenshot rendering explicitly loads icon and text fonts. Final analyzer/tests/build and physical limitations are recorded separately, so early failed checks are not presented as passes.


### Weather location follow-up, 2026-10-08

Added dependent Division and City/district dropdowns for all 8 divisions, 64 district headquarters and 10 towns, retaining a custom Bangladesh-town search. The generated synchronous catalogue makes menus available immediately offline; run `node scripts/sync-weather-locations.cjs` after updating the canonical JSON. The app menu is generated from the API catalogue; the JSON copy equality and all backend mappings passed tests. Selecting a division defaults to its capital, while selecting another entry fetches that entry's own forecast. Menu controls scroll with the page and stack on narrow/large-text screens.

Primary files: `backend/src/data/weather_locations.json`, its documented sources in `backend/src/data/README.md`, bundled copy under `mobile/assets/data/`, `weather_locations.dart` and `weather_screen.dart`. Reviewed geocoding resolved wrong first-result name matches for five districts and spelling variants. Noakhali uses Maijdi; Cox's Bazar uses the town rather than the airport. Division membership follows the government list. Forecasts are point estimates for the selected town/HQ, not division/district-wide averages. No new database migration is required.


## 2026-10-11 interaction refinement

Audit: existing sky blue/pearl, Manrope/Bengali typography, 20px cards and fixed
blue backdrop preserved. Navigation had a flat attached bar; bookmarks had no
persisted saved state or feedback; inbox had no global unread signal; seller names
were plain text. The native mobile scope follows Apple HIG and Flutter controls,
not the taste skill's web/marketing layout prescriptions. Design read: premium
social/marketplace mobile; variance 6, motivated motion 5, density 4. Preserve the
logo, four tabs, existing features and natural media ratios. Refine floating
navigation, bounded glass blur, tactile save/press feedback, route transitions,
inbox hierarchy and listing context. No perpetual decorative animation. Reduced
motion and high contrast get simpler opaque/still controls. Inspiration:
https://developer.apple.com/videos/play/wwdc2025/219/

Implemented: 420ms bookmark response; 140ms press feedback; 320ms navigation selection; short fade/slide routes with their own opaque backdrop. Only the clipped navigation surface uses a sigma-16 blur; scrolling cards use gradients, rims and soft shadows. High-contrast/accessible navigation uses opaque fills; reduced-motion settings suppress movement. The profile, inbox and marketplace-chat fixtures under artifacts/ui-review use real bundled fonts and an explicit app backdrop. Final targeted checks include 320px width, 2x text and both light/dark themes. These are headless fixtures, not phone screenshots; actual motion smoothness remains a phone acceptance task.
