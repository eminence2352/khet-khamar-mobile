# Khet-Khamar Mobile: Build Plan and Handover

Last updated: 2026-11-08. This is the working project log for future sessions.
Condensed from Adeeb's original build log (history through 2026-09-06) and the
2026-09-11 Codex source review. The original in Downloads was left unchanged.
Historical completion claims and new review findings are distinguished below.

## 1. Start here

- **Purpose:** CSE 4104 / SDP II farmer-community course demo. Prioritize working
  features and clear UI. Follow the current user request, not the backlog.
- **Current mobile delivery:** 1.2.2 build 6 includes direct Open-Meteo
  requests, group photos, Cloudinary-compatible posts/listings, and highlighted
  help-request post navigation. APK: `artifacts/khet-khamar-1.2.2-lan-live.apk`;
  58,165,973 bytes; SHA-256 recorded beside it. LAN remains the build default;
  saved user server selection wins. Drive upload remains pending.
- **Previous delivery (1.2.0 build 4):** animated persistent save toggle; shared public
  profiles from feed/comments/groups/sellers; Connect/Connected/Message actions;
  unread badge and in-app message alerts; private listing-specific buyer/seller
  chats; floating glass navigation and responsive touch/route motion. Migration011
  applied locally. Backend: 32 tests passed; full Flutter suite: 59 passed; final targeted suite: 9 passed; analyzer clean. Release-mode APK built and signature verified; download below.
- **Previous delivery (1.1.0):** blue/pearl glass redesign, profile photo upload/change/remove,
  shared avatars, visual/hourly weather, custom Android launcher logo and new APK.
  Home has Discover in the top bar, Connections below and no For you/Following.
  Marketplace matches the theme. Weather menus include all 8 divisions, 64 district
  headquarters and 10 towns, with other Bangladesh towns still searchable.
- **User priority:** finish a workable APK without repeatedly verifying tiny details;
  then provide detailed documentation for every feature and connection process.
  APK completed first; APP_GUIDE.md now covers usage and connection in detail.
  UI_DESIGN.md explains implementation; PHONE_TESTING.md and DEVICE_TESTING.md
  cover setup/acceptance. New interaction checks are recorded in the 2026-10-11 session entry below.
  PHONE_TEST_CHECKLIST.md now provides an ordered, tickable physical-phone test
  session with task IDs, expected results, optional role checks and a bug log.
- **Monday / live:** Monday **2026-10-12** still uses the protected 1.2.0 LAN APK and laptop API. User authorized advancing live preparation today with fresh live data. Private backend-only repository: https://github.com/eminence2352/khet-khamar-live. Render/TiDB/Cloudinary accounts exist; cloud configuration and activation remain pending. See LIVE_LAUNCH.md for the launch checklist.
- **Live deployment status:** Render deployed commit 146dd44 successfully; user screenshot confirms migrations 009–011 completed and API started. User reports /api/ready returns status ok. Live signup/upload/two-account/restart acceptance remains pending.
- **Architecture:** Flutter/Riverpod -> Express port 5000 -> XAMPP MariaDB locally.
  Proposed later environment: Render Free + separate TiDB Starter + Cloudinary.
  Live DB TLS verification and persistent image storage are implemented requirements;
  actual provider credentials, migration compatibility and uploads remain untested.
- **Images:** current private laptop configuration defaults to local uploads, with
  no Cloudinary credentials configured. Existing external Cloudinary URLs remain
  external. Adapter supports either store; local files do not automatically migrate.
- **Historical 1.1.0 verification:** 26 backend tests passed, including all 74 preset-coordinate mappings,
  avatars, migrations and social/privacy regressions. Ten migrations applied locally.
  Actual forecast calls for all 8 division capitals returned 7 days/168 hours. LAN
  API health passed at 192.168.0.128. A 47-test Flutter run passed before the dropdown
  follow-up; later tests exposed asynchronous catalogue loading under the fake clock.
  The final menu uses synchronous generated data. Final full Flutter suite/analyzer
  were not rerun per user's delivery priority; final APK compiles and signature verifies.
  ADB listed no phone; no actual-device or measured-performance claim.
- **Current APK:** `artifacts/khet-khamar-1.2.2-lan-live.apk`, **1.2.2 (6)**, **58,165,973 bytes**, built 2026-10-23. SHA-256 `E0DFA63054E36034C530DDEFA469E96DF6973033B4A7665244C58967DEB739B2`. Android package `com.khetkhamar.app`, minimum Android 7/API24. Same demo signer as earlier artifacts; install-over update supported. Optimized release mode; store signing remains separate. Targets `http://192.168.0.128:5000/api`; saved overrides win.
- **Drive download:** https://drive.google.com/file/d/16rK13mlDs0Ry9_reuJAvG0nYDbYbkbSh/view?usp=drivesdk — new versioned APK, previous upload retained.
- **Previous APK:** `artifacts/khet-khamar-lan-debug.apk`, **1.1.0 (3)**, **182,885,645 bytes**,
  built/signature verified 2026-10-08. SHA-256 file beside it; exact hash in section 7.
  Targets `http://192.168.0.128:5000/api`; saved phone overrides take priority.
  Previous binary: `artifacts/khet-khamar-1.0.1-previous.apk`. Debug demo, not a store
  release. Current release-mode config also uses debug signing; private key pending.
- **Phone connection:** same Wi-Fi, laptop awake, XAMPP **MySQL** and API running.
  Apache is unnecessary. Current IPv4 checked 2026-10-10: **192.168.0.128**; recheck
  after changing Wi-Fi. Server connection is available on login/settings/startup errors
  in every build; it probes health and signs out before switching. A future live preset
  needs a real configured HTTPS URL; manual HTTPS and laptop addresses are supported.
- **Next:** user tests the LAN APK for Monday; finish provider configuration in the separate live environment and verify cloud migrations/uploads/restarts before activation. No further palette decision is needed. Physical gallery, multi-device, role/admin,
  dark-mode/TalkBack and release performance acceptance remain pending.
- **Historical evidence:** earlier 2026-10-03 build passed 25 Flutter and 19 backend
  tests; user reported same-Wi-Fi operation. This does not validate the redesigned APK.
  Earlier emulator/browser checks and limitations are retained in section 7.
- **Admin/repository:** local demo admin created on 2026-10-10 at the user's request;
  API login and protected admin access verified. Credentials are not recorded here.
  Backend-only private deployment repository created under artifacts/live-source; root/mobile remain outside Git.
  no firewall change. Safe ignore rules prepared. Added Cloudinary SDK, compatible
  backend dependency fixes and Node watch mode instead of nodemon; npm audit reported
  zero vulnerabilities. Flutter dependencies were not upgraded for the redesign.
- **Tool storage:** SDKs, Java, Gradle/Pub caches and redirected mobile build output
  reside on `F:\Development`; C: compatibility junctions remain. Earlier emulator
  Android-system ANRs are not evidence of app correctness.
- **Context budget:** read this section, then relevant files only. Avoid general scans
  of node_modules, build and .dart_tool. Keep credentials out of output/documentation.

## 2. Settled decisions and scope

| Area | Current decision |
| --- | --- |
| App | Flutter/Dart, Material 3, Riverpod 2.x; Android-first testing |
| Backend | Node.js, Express 5, CommonJS; port **5000** |
| Local DB | XAMPP MySQL/MariaDB, normally port 3306; configuration via `DB_*` |
| Future hosting | Render + a separate TiDB cluster; do not reuse the older live demo DB |
| TiDB readiness | Verified TLS configuration now shared by pool and migration runner; actual current-cluster migration/GET_LOCK compatibility pending |
| Authentication | JWT access token **20 minutes**, refresh token **7 days**; bcrypt; secure device storage |
| Images now | Multer -> `backend/uploads/`; JPEG/PNG/WebP, 5 MB per file |
| Images later | Cloudinary adapter implemented; real credential upload pending. Production requires Cloudinary. Existing local files need separate transfer. |
| Weather | Live Open-Meteo forecast and Bangladesh geocoding, 10-minute cache, explicit upstream errors |
| App ID | Android `com.khetkhamar.app` |
| Environments | `API_BASE_URL` and optional HTTPS `LIVE_API_BASE_URL`; saved Server connection override in all builds; laptop remains supported |
| Roles | One role per user: `basic`, `seller`, `expert`, `admin` |
| Admin | Separate plain HTML/JS page served by Express; no Flutter admin surface |
| Offline support | No SQLite/Hive sync layer; client/server design retained |
| Messaging | Personal chats require accepted connections. Marketplace threads are scoped to listing/buyer/seller and need no connection. Global unread polling every 5s; active chat every 6s. Closed-app push is not included. |
| Groups | Public or private, chosen/edited by owner. Private group metadata stays discoverable; posts/comments/member list require membership. Private join requests need owner acceptance. Existing members remain when privacy changes. Members post/like/comment; owner moderates. |
| Notifications | In-app five-second polling while foregrounded; shared unread badge, row highlight, mark read/unread/remove; immediate fetch on resume. No Android background push in this pass. |
| News | Admin-managed dated news; initial official links are labelled resources, not invented current news |

- Both email and phone are required and unique at signup. District is optional
  free text. Email verification/OTP and stronger backend credential validation
  are deferred; Flutter currently requires a password of at least six characters.
- `requireAuth` checks JWT signature/expiry and reads the current DB role/ban
  status on every request. Bans and role approvals apply to existing tokens.
- Role requests have one row per user, seller/expert request, and
  pending/approved/rejected status. Basic users apply; admins approve/reject.
- Profile avatar upload/change/remove is implemented with migration010; initials are
  the fallback. See `UI_DESIGN.md`. Edit Profile changes name/district. Saved Posts,
  Notifications, Community, Messages, Groups and Help now have working destinations.
- Marketplace uses free-text district/thana per listing, BDT price/unit, optional
  photo, category and active/sold state. Reviews are one per reviewer/seller;
  self-reviews are rejected. Owners can edit/delete listings and reviews.
- Help-request posts notify all active experts except the author. Comments notify
  the post author and reply parent author without duplicate self-notifications.
- Upload responses now contain relative `/uploads/...` paths. Flutter rebases
  legacy localhost/private-IP upload URLs to the configured API origin.
- Chat retains the connections-only default. On 2026-10-03 the user explicitly
  chose discoverable private groups with member-only content and owner approval,
  plus foreground notification updates rather than Android background push.
- Team of record: Adeeb, Nusair Tasin, Taqi Tahmid, Sheikh Sifat Rahman. Adeeb has
  been implementing solo; teammates' presentation/viva preparation remains a
  course coordination topic, not an application feature.

## 3. Source map and API contracts

Paths below are relative to the project root. Read actual source before editing.

| Path | Responsibility |
| --- | --- |
| `backend/src/server.js`, `src/app.js` | LAN listener; middleware, route mounts, errors, health and static uploads/admin |
| `backend/src/db/pool.js` | mysql2 pool; current local DB configuration |
| `backend/src/db/migrations/` | Eleven migrations: accounts, social content, marketplace, resources, messages/groups/privacy, profile photos, listing conversation threads |
| `backend/src/middleware/auth.js` | `requireAuth`, `requireRole` |
| `backend/src/middleware/upload.js` | Multer disk storage and upload restrictions |
| `backend/src/routes/authRoutes.js` | Signup, login, refresh, auth smoke-test route |
| `backend/src/routes/userRoutes.js` | Own profile read/edit, public basic profiles and role requests |
| `backend/src/routes/postRoutes.js` | Create/list posts, like toggle, create/list comments |
| `backend/src/routes/commentRoutes.js` | Delete comment by comment owner or post owner |
| `backend/src/routes/uploadRoutes.js` | Multipart upload; returns local path or Cloudinary HTTPS URL |
| `backend/src/routes/marketplaceRoutes.js`, `reviewRoutes.js` | Listing CRUD/search/pagination and seller reviews |
| `backend/src/routes/weatherRoutes.js`, `newsRoutes.js`, `services/weather.js` | Live forecast, geocoding, cache and curated news/resources |
| `backend/src/routes/communityRoutes.js`, `services/notifications.js` | People, connections, follows, reports and notifications |
| `backend/src/routes/messageRoutes.js`, `groupRoutes.js` | Personal/listing conversations and public/private groups |
| `backend/src/routes/adminRoutes.js`, `backend/public/admin/` | Browser admin and authorized moderation/approval APIs |
| `backend/scripts/` | Checksummed migration runner and explicit admin grant CLI |
| `backend/test/`, `mobile/test/` | Backend integration/migration/weather and Flutter state/network/navigation tests |
| `mobile/lib/main.dart` | ProviderScope, AuthGate, IndexedStack four-tab NavShell |
| `mobile/lib/core/config/api_config.dart` | API environment and base URL |
| `mobile/lib/core/network/http_client.dart` | Shared ApiClient, JSON errors, refresh/retry, multipart |
| `mobile/lib/core/storage/token_storage.dart` | Secure access/refresh token storage |
| `mobile/lib/core/providers/app_providers.dart` | Shared API instances and UI role state |
| `mobile/lib/core/utils/` | JWT role decode for UI; image MIME signature fallback |
| `mobile/lib/features/auth/` | API/models and login/signup screens |
| `mobile/lib/features/feed/` | Post/comment API/models, providers, screens, shared PostCard |
| `mobile/lib/features/profile/` | Own/public profile API, relationship actions, providers and profile/settings screens |
| `mobile/lib/features/settings/screens/server_screen.dart` | Laptop/live API selection in all builds, health probe and server-switch sign-out |
| `mobile/lib/features/community/providers/notifications_provider.dart`, `widgets/notification_button.dart` | Shared unread state, foreground polling/lifecycle handling and bell badge |
| `mobile/lib/core/widgets/natural_image.dart` | Full-width uncropped photo rendering at the source aspect ratio |
| `mobile/lib/features/groups/screens/group_requests_screen.dart`, `group_comments_screen.dart` | Owner approval and member group-post comments/moderation |
| `mobile/lib/features/profile/model/user_profile.dart` | Directory is singular `model` |
| `mobile/lib/features/marketplace/screens/` | Browse, detail, editor and seller reviews |
| `mobile/lib/features/weather/screens/weather_screen.dart` | Weather, news/resources and share composer |
| `mobile/lib/features/community/`, `messages/`, `groups/` | Social screens, notifications, inbox/chat and groups |
| `mobile/lib/core/widgets/api_view.dart` | Session-scoped async API reads, retry and paging controls |

All API paths below start with `/api`. Protected routes use a Bearer access token.

| Method and path | Contract |
| --- | --- |
| `GET /health` | Public health JSON; does not prove DB connectivity |
| `POST /auth/signup` | `name, email, phone, password`, optional `district`; tokens + user |
| `POST /auth/login` | **`identifier`**, not `email`, plus `password`; tokens + user |
| `POST /auth/refresh` | `refreshToken`; returns new `accessToken` only |
| `GET /auth/me` | Protected decoded-token smoke test; intentionally retained |
| `GET /users/me` | Own id/name/email/phone/district/avatar_url/role/created_at |
| `POST, DELETE /users/me/avatar` | Authenticated multipart own-photo upload or reference removal |
| `PUT /users/me` | Edit name/district |
| `GET, POST /users/me/role-request` | Read status / submit seller or expert request; no immediate grant |
| `GET /users/:id` | Authenticated public basic profile and viewer connection state; excludes email/phone |
| `GET /posts?page=1&userId=1` | Optional author, `saved=true`, `following=true`; 20/page |
| `POST /posts` | Nonempty `content`, optional relative `images`, optional `is_help_request`; full post |
| `POST /posts/:id/like` | Toggle; returns `{ liked, likeCount }` |
| `GET /posts/:id/comments` | `{ comments }`, flat list with `parent_comment_id`; client builds tree |
| `POST /posts/:id/comments` | `content`, optional integer `parent_comment_id`; full comment |
| `DELETE /comments/:id` | Comment owner or post owner; cascades replies; wired in Flutter |
| `DELETE /posts/:id`, `PUT, DELETE /posts/:id/saved` | Own-post deletion; save/remove bookmark |
| `POST /uploads` | Multipart field **`image`**; returns `{ url }` |

New API groups (all authenticated; pagination where lists are exposed):

| Prefix | Routes / behavior |
| --- | --- |
| `/listings` | GET browse/search/filter; POST seller creation; GET/PUT/DELETE `/:id` |
| `/sellers/:sellerId/reviews` | GET paged reviews/summary/mine; PUT/DELETE `/me` |
| `/weather?district=Dhaka` | Current, 7 daily and 168 hourly entries; checked presets for 64 district HQs and 10 towns; other Bangladesh-town searches; 404 unknown, 502 upstream failure |
| `/news` | Paged news/resources with source URL, kind and optional publication date |
| `/community` | people; connections create/list/accept/remove (`status=accepted` or `pending`); follows; notifications/read/unread/delete; reports |
| `/messages` | Scoped inbox; GET `/unread`; POST `/marketplace/:listingId`; GET/POST `/:userId`; PUT `/:userId/read`; optional thread_id and before/after cursors |
| `/groups` | Browse/create/detail/edit/delete, public/private visibility; membership join/request/cancel/leave; owner requests list/accept/reject; members/removal; posts/create/delete/like/comments |
| `/admin` | Users/bans, role requests/decisions, reports/status, whitelisted content deletion and news publishing; admin only |

API errors normally use `{ error: "..." }`. Post models require author name,
timestamp, image list, like/comment counts, and `liked_by_me`; comment models
require author name, timestamp, and parent ID. Preserve create/list consistency.
The original label "comment CRUD" overstates current scope: there is no comment update
endpoint; Flutter exposes viewing/adding/replying/deletion.

## 4. Build order and status

The evidence column distinguishes historical checks from current verification.
API/schema completion does not imply that every related phone flow was tested.
Open review issues are tracked in section 5.
Statuses: Not Started / In Progress / Done / Deferred / Blocked.

| IDs | Work | Status | Evidence or remaining scope |
| --- | --- | --- | --- |
| 0.1 | Express scaffold and health check | Done | Historical local check; dotenv pinned to 16.4.5 |
| 0.2 | Separate TiDB cluster | Done | Historical connection/TLS verification; deployment integration pending |
| 0.3 | Flutter scaffold and four-tab shell | Done | Emulator confirmed; Android package renamed |
| 0.4 | Shared HTTP client | Done | Emulator connectivity and JSON refresh/retry historically tested |
| 0.5 | Image upload | Done | Local disk version; success and invalid-input/auth cases tested |
| 1.1-1.3 | Users schema, auth endpoints, middleware | Done | Historical backend success/failure checks |
| 1.4-1.5 | Signup/login, stored session and startup routing | Done | Historical emulator checks; auth route stack fixed; regression/device scope below |
| 1.6 | Role requests schema | Done | Historically applied to local DB and TiDB |
| 1.6a | Temporary self-service role grant | Done | Historical demo only; endpoint removed 2026-09-20 and replaced by admin approval |
| 1.7 | Profile update and real role approval | In Progress | Implemented 2026-09-20; API/analysis checks in session log; device verification pending |
| 1.8 | Settings, role UI, logout | Done | Original emulator verification; profile refresh/role-request flow updated |
| 1.8a | Reports schema/API/UI | In Progress | Implemented 2026-09-20; API/analysis checks in session log; device verification pending |
| 1.8b | Own profile/header/posts/shared PostCard | Done | Backend + emulator confirmed 2026-09-06 |
| 1.9-1.10 | Feed schema and backend routes | Done | Post/comment create response shapes corrected; see actual routes above |
| 1.11 | Feed list, pagination, pull-to-refresh | Done | Historically tested with 26 seeded posts |
| 1.12 | Optimistic likes and account-switch fix | Done | Toggle/count/revert and login cache invalidation confirmed |
| 1.12a | Create post and nested-comment UI | Done | Historical emulator checks, including photo posts |
| 1.13 | Marketplace ads and reviews tables | Done | Migration 005 applied; fresh DB migration, constraints and API tests passed 2026-09-26 |
| 1.14 | Listing CRUD and seller reviews API | Done | Authentication/ownership, sold filtering, search and review uniqueness/update/delete tested 2026-09-26 |
| 1.15 | Browse/listing detail screens | In Progress | Browse/empty state loaded on emulator 2026-09-20; populated detail/filter phone checks pending |
| 1.16 | Create listing and leave review UI | In Progress | Create/edit/photo/sold/delete plus review editor implemented; device test pending |
| 1.17 | Open-Meteo backend | Done | Live Dhaka forecast verified 2026-09-20; upstream/error fixtures passed again 2026-09-26 |
| 1.18 | Agricultural news schema/seeds | Done | Migration 006 and three labelled official resources verified in fresh DB, Android and admin browser |
| 1.19 | Weather/news/share-to-feed UI | In Progress | Live forecast, resources and prefilled composer checked on emulator; corrected units/separators; phone acceptance pending |
| 1.20 | Connections/requests/follows/notifications schema | Done | Migration 007 verified on fresh DB and through integration tests 2026-09-26 |
| 1.21 | Connection/follow/notification API | Done | Recipient permissions, reciprocal uniqueness, follows, notification privacy and help/comment notifications tested 2026-09-26 |
| 1.22 | Connections and notifications UI | In Progress | 2026-10-03: foreground polling, shared unread badge, highlight/actions, correct Discover/Connections routes and separate Requests tab; widget/lifecycle/account-reset tests pass; phone retest pending |
| 2.1-2.4 | DM schema/API/inbox/chat/access policy | In Progress | 2026-10-11: foreground unread badges/previews, per-listing buyer/seller chats, scoped read handling; backend/widget tests pass, two-phone acceptance pending |
| 3.1-3.4 | Group policy/schema/API/UI/moderation | In Progress | 2026-10-03: migration 009, public/private visibility, owner join-request review, member likes/comments and comment moderation. Privacy/API and Flutter create/request/accept/like/comment tests pass; two-phone retest pending |
| 4.1-4.2 | Express-served admin UI and actions | In Progress | API authority tests pass; browser login/approval/news form/logout checked 2026-09-26; remaining moderation/publishing UI checks and real admin selection pending |
| 5.1-5.2 | UI consistency and all-role end-to-end bug bash | In Progress | Multi-device checklist prepared 2026-10-03; user reports home-network connection works. Additional-device/role checks pending; redesign implemented; new physical-device and performance acceptance pending |

| 5.3 | Blue-glass theme/feed/market/weather/auth and launcher mark | In Progress | Implementation complete, headless layout/render/regression checks; actual-phone acceptance pending |
| 5.4 | Profile photos | In Progress | Migration010 locally applied; ownership/persistence/signature and retry tests; Android picker pending |
| 6.1 | Laptop/live environments and free-hosting handover | Done (preparation only) | TLS/storage adapter, Render/environment templates, live APK script and DEPLOYMENT.md; no deployment or Git push |

## 5. Review issues and remaining verification

| ID | Resolution | Evidence / remaining check |
| --- | --- | --- |
| R1 | Shared post mutation broadcasts synchronize Feed/Profile; session epoch resets account caches | Flutter like/create/comment/account-reset tests pass; multi-device refresh is manual |
| R2 | Profile refresh reloads user details; roles now use real requests/admin approval | Profile navigation widget tests and approval API test pass; real-device approval UI pending |
| R3 | Multipart requests are recreated for refresh/retry; refresh coalesced, requests guarded against session changes | Full file resend/new token and stale-session rejection pass; 2026-09-26 regression also rejects refresh after a server switch during secure-storage read |
| R4 | Login/signup clear auth navigation history | Source/build checked; signup/back-button device flow still pending |
| R5 | Replies migration renamed 004; checked baseline/checksums/locking and runner added | Existing schema migrated; fresh temporary DB and no-op rerun pass |
| R6 | New uploads use relative paths; local legacy links rebase to configured origin | URL unit tests pass; physical-phone photo display pending |
| R7 | Async screen/notifier guards, fetch generations, post composer scrollability | Disposed fetch and small-viewport/keyboard tests pass; device stress testing pending |
| R8 | Main INTERNET permission and debug HTTP policy added | Debug APK built/installed; physical-phone and release networking pending |
| R9 | Original unused imports removed | Current Flutter analysis: no issues |
| D1 | User-reported notifications need refresh and unread feedback | Five-second foreground polling, badge/highlight, read/unread/remove, lifecycle and account isolation tested 2026-10-03; no background push requested |
| D2 | Photos cropped to one fixed shape | Natural-ratio feed/detail/composer photos; marketplace thumbnails contain the whole image. Real 3:4 and 4:3 image layout widget tests pass |
| D3 | Person-plus and people icons were misleading | Person-plus opens Discover; people opens accepted Connections; pending requests have their own tab; home Following selector removed per final design. Navigation tests pass |
| D4 | Group posts lacked interactions and all groups were public | Likes/comments, member/owner moderation, discoverable private groups and owner-approved requests implemented and tested; old groups remain public |
| E1 | Android/Flutter storage relocated to F:; C: compatibility junctions retained | Copy comparisons, Studio startup/data paths, offline pub resolution, debug APK build and Pixel_6 boot passed 2026-10-03. Flutter doctor resolves F: tools but reports unknown Android license status: the installed replacement Android CLI says `--licenses` is no longer needed. Existing license file retained. Chrome/Visual Studio desktop checks also remain unmet; no unrelated tool installation or upgrades performed. Small Dart runtime/cache folders on C: resisted relocation or contain runtime reparse points and remain there. |

Remaining: physical Android connection/firewall check; all-role end-to-end
acceptance; admin account selection; physical UI/performance review; real cloud TLS,
release signing/hosting; final expired-refresh routing during an already-open
session (currently shows the API error). Startup network failures now preserve
stored credentials and offer Retry instead of silently clearing the session.

Earlier emulator runs showed Android **system** ANRs with low free RAM. A later
2026-09-20 smoke check succeeded for the specific flows listed in section 1.
On 2026-09-26 a rebuilt APK installed successfully, but System UI subsequently
stopped responding. The headless emulator was closed to free host memory; the
API and MySQL remain running. Final session-switch changes have automated
coverage, but have not been exercised on a physical phone.
No API/widget test result should be treated as a passed physical-device test.

## 6. Working conventions and checks

- Make focused changes directly in the workspace. Explain what changed and the
  verification result; full-file chat dumps from the old copy/paste process are
  no longer needed. Follow the user's requested scope.
- Preserve the current architecture and course-demo tradeoffs unless the user
  requests a change. Treat historical notes as context, not automatic tasks.
- Keep secrets in `backend/.env`; never copy passwords, tokens, or cloud keys
  into this log. `.env.example` documents configuration names, not real values.
- Keep dependencies/lockfiles stable unless a task needs changes. `dotenv` is
  intentionally pinned to exactly `16.4.5`; no automatic package upgrades.
- Planned Git convention: `feature/<name>` branches and `<feature>: <change>`
  commits. There is no local Git setup yet; do not claim commits/branches exist.
- Use numbered SQL migrations. Existing dependency order is `001_users.sql`,
  `002_role_change_requests.sql`, `003_posts.sql`, then `004_comment_replies.sql`.
  The runner now tracks migrations 001-009. Do not blindly replay SQL on an
  existing database or apply migrations to the older live demo database.
- **Current provider pattern:** set the new access token, then advance
  `sessionEpochProvider` at successful login/signup. Authenticated providers watch
  that epoch. Do not invalidate fetched state during logout while old screens
  remain mounted. Shared FeedNotifier instances listen for post mutations;
  profile post families are auto-disposed. Generic feature reads use ApiView.
- Preserve full create/list API response shapes. The previous missing
  `author_name`/`created_at` bugs in posts/comments were fixed on 2026-09-05.
- Before marking a new feature Done: apply/verify its schema if applicable;
  check backend success and relevant failure cases; verify Flutter wiring and
  affected UI on emulator/device; check account switching for cached user data.
  Record the actual date, tester, commands/flows, and any checks not run.
- After work, update the start-here summary, affected status/issue rows, and add
  one short session entry. Keep history concise; do not repeat long bug narratives.

Local commands (PowerShell; working directories shown explicitly):

```powershell
# Project root; XAMPP MySQL must already be running for DB routes.
Set-Location backend
npm run dev
# In another terminal at the project root:
Invoke-RestMethod -Uri 'http://localhost:5000/api/health'
Set-Location mobile
flutter devices
flutter run
# Static analysis without dependency resolution:
flutter analyze --no-pub
```

Use `Invoke-RestMethod` for JSON API checks; use `curl.exe -F` for file uploads
on PowerShell versions without multipart `-Form`. Avoid inline JSON escaping in
`curl.exe -d`. Backend JS syntax can be checked with `node --check <file>`.
Run `npm.cmd test` from backend with local MySQL running, and `flutter test
--no-pub` from mobile. Backend integration fixtures are created then removed;
the migration test creates and drops only its unique `khet_verify_*` database.

Last known emulator: Pixel 6 profile, API 34 standard x86_64 image. A previous
16 KB/API 37 image caused black-screen rendering; broad ANRs once coincided with
95% host memory and improved after reducing AVD RAM to 3 GB and cold booting.
Use these as diagnostic clues, not proof that future errors are environmental.
Physical-device tests use the laptop LAN IP, same Wi-Fi, and suitable firewall
access; `10.0.2.2` is the Android emulator bridge, not a phone address.

Deferred UX: refresh-token failure mid-session currently surfaces an API error
without automatically routing to Login. AuthGate clears storage for rejected/expired refresh tokens; transient startup
network failures preserve the session and show Retry. Physical-device and release testing remain
pending; iOS execution has not been verified in this Windows workflow.

## 7. Compact session history

| Date | Outcome |
| --- | --- |
| 2026-08-22 to 08-26 | Backend setup, separate TiDB cluster, Flutter shell and API connectivity |
| 2026-08-29 | Users/auth verification, Riverpod auth screens, replacement emulator |
| 2026-09-04 | JWT middleware/session refresh, role schema/demo/settings, paginated feed |
| 2026-09-05 | Fixed login cache leak and create response shapes; likes, posting, nested comments and local image upload completed |
| 2026-09-06 | Real profile and own-post list; original next step 1.13 |
| 2026-09-11 | Codex reviewed application source/config. All 9 JS syntax checks passed. `flutter analyze --no-pub`: 2 unused-import warnings, no errors. Health request timed out; no fresh DB/emulator verification and no source fixes. |
| 2026-09-11 handover | Created this condensed project-local log and a short `AGENTS.md` entry point. Application code and database unchanged. |
| 2026-09-19 stability/marketplace | Implemented R1-R9 fixes (shared post mutations/session epoch, lifecycle guards, upload refresh retry, auth navigation, numbered migration baseline, portable image paths, INTERNET permission, imports). Local API health and DB query pass. Existing four migrations baselined after schema checks; 005 applied; rerun is a no-op. Marketplace API integration: 4 tests pass, fixtures removed. Flutter analysis: no errors, 7 style infos pending cleanup. Flutter regression tests and emulator UI checks pending. Next: weather/news. |
| 2026-09-20 weather/community | Migration 006 applied; source-labelled resource seeds, forecast/news UI and share-to-feed implemented. Six backend tests and three Flutter regression tests passed. Live Open-Meteo Dhaka lookup returned seven days outside sandbox. Migration 007 applied; connections/follows/notifications/reports/saved posts/help flags implemented; community/profile/admin UI and tests underway. Real role request flow replaces the demo grant. |
| 2026-09-20 community/admin | Connections, follows/following feed, notifications/read controls, expert help broadcasts, reports, saved posts, profile edit and real role requests wired. Browser admin provides approvals/bans/reports/content/news. 9 backend tests passed; Flutter analysis clean and 3 regressions passed before stretch additions. Added public-group and connections-only messaging schema (008 applied), APIs and screens; checks underway. Admin account choice pending; setup CLI provided, no existing account promoted. |
| 2026-09-20 final verification | 12 backend tests pass (auth/roles/ownership, community, comment/expert notifications, messaging privacy, group moderation, weather errors, fresh DB and migration rerun). 14 Flutter tests pass (shared state/session resets, upload refresh with full file resend, account-switch protection, profile destinations, chat navigation, required listing fields and small-screen keyboard layout). Analysis clean; LAN debug APK rebuilt. Fixtures and temporary migration DB removed. MySQL startup repaired by preserving malformed log-filled multi-master.info as multi-master.info.corrupt-20260920; app tables retained. Physical-device/admin-browser acceptance and visual redesign pending. |
| 2026-09-26 resumed completion | Restarted local API/MySQL normally; Wi-Fi remains 192.168.0.128. Fixed weather units and marketplace separators; finished debug Test server setting and guarded refresh while switching servers (15 Flutter tests, clean analysis). All 12 backend tests passed again. Browser admin sign-in, seller approval with DB confirmation, news form/list and logout passed using two disposable accounts; both removed. APK rebuilt for LAN testing; installation succeeded before the final session fix, but Android System UI ANR prevented new app-flow acceptance. Earlier 2026-09-20 feed/photo/market/weather/news/composer smoke evidence retained separately. Phone guide and status table updated; physical phone, remaining all-role flows, real admin selection and visual redesign remain. |
| 2026-10-03 network check | `ipconfig` confirms Wi-Fi IPv4 changed from 192.168.0.128 to 192.168.1.111. Existing APK can use the new address through Test server without rebuilding. No application code, firewall or service changes; backend/phone connectivity not tested. |
| 2026-10-03 multi-device preparation | User reports home-network setup works and requests several-device testing before UI changes. Laptop API health passed at 192.168.1.111; ADB lists no attached devices. Added DEVICE_TESTING.md with device/results logs, per-phone smoke checks, two-account interaction and recovery checks. Updated PHONE_TESTING.md for the current IP and saved per-device Test server setting. No application code or APK changes; no additional device flow claimed as tested. |
| 2026-10-03 device feedback fixes | D1-D4 implemented: foreground notification polling/badge/highlight/read-unread-remove; original-ratio images; Discover/Connections/Requests navigation; group likes/comments, public/private setting and owner join approval. User explicitly chose in-app notifications and discoverable private groups. Migration 009 applied; existing groups remain public. All 19 backend tests and 25 Flutter tests pass; analysis clean. Live port-5000 smoke confirms private access before/after approval and notifications; fixtures removed. APK 1.0.1 (2), home-LAN default, built and signature/version verified. Updated phone checklist; physical retest pending, no device attached at completion. Broader visual redesign remains deferred. |

| 2026-10-03 development storage | Relocated Android Studio/Java, SDK, AVD data, Gradle, Flutter, Pub cache, IDE settings/caches and project build output to F:\Development; retained old-path junctions and project source location. Updated user environment, Flutter config, local.properties and Start menu shortcut. Verified copies and key equality, Studio welcome/startup data paths, offline dependency resolution, debug APK compilation and Pixel_6 boot; emulator then closed. Confirmed all 11 primary redirects and removed old C: backups, recovering 30.14 GiB (46.27 GiB free). No application source changes, dependency upgrades, DB checks or new UI acceptance. Existing distributed APK in artifacts was not replaced. Small Dart runtime/cache folders remain on C:; about 125 MiB of unused F: copies retained after automatic cleanup rejection. Flutter/new Android CLI license diagnostic mismatch documented as E1. |

| 2026-10-07 UI proposals | Confirmed installed taste skill access; its native-mobile exclusion makes the mobile image skill the screen-layout guide. Source-reviewed current theme/feed/profile/weather and API limits. Generated three sky-blue glass proposals after user rejected green; saved images and exact prompts. Added UI_DESIGN.md covering palette, interactions, avatar/hourly-weather additions, responsive/accessibility/performance acceptance and section-by-section documentation. Images visually inspected only; no new app code, DB, runtime tests or APK. Design feedback and implementation pending; historical test evidence remains dated. |

| 2026-10-08 design feedback handover | Recorded user's final corrections: remove For you/Following, Discover in top bar, Connections below, familiar social-feed behavior and matching Marketplace. Remaining blue-glass direction accepted; older feed PNG explicitly superseded by written instructions. Updated UI_DESIGN.md and opening plan. Documentation-only continuation after user deferred implementation; no source/API/DB/APK changes, no new images or runtime tests. |

Future entry format: date | work/IDs | completed or still pending | validation |
next step. Keep the current state in section 1 accurate so the whole history
does not have to be read at each new session.



### 2026-10-08 — implemented redesign, laptop APK, logo and deployment handover

- User authorized the previously deferred blue/pearl redesign and requested a
  custom logo. Implemented shared theme/fonts/glass controls, retained lazy tabs,
  corrected home shortcuts, continuous feed and matching marketplace; visual
  current/daily/hourly weather; authenticated profile photos and shared avatars;
  branded auth and persistent laptop/live connection selection. Detailed source
  decisions are in UI_DESIGN.md, feature/connection usage in APP_GUIDE.md.
- Migration010_profile_photos applied locally. Backend image storage now supports
  server-side Cloudinary or existing local storage; production requires Cloudinary.
  Current private laptop configuration remains local with no Cloudinary credentials
  present. Existing external URLs are preserved; no image/data migration occurred.
- Added verified-TLS DB configuration, separate live environment example, Render Free
  blueprint, build-live.ps1 and DEPLOYMENT.md. Monday 2026-10-12 stays on the laptop;
  actual GitHub/Render/TiDB/Cloudinary activation is later. No Git init/push, paid
  resource, role promotion or firewall change. Dependency audit reported zero after
  compatible fixes and removal of nodemon in favor of Node watch mode.
- Weather follow-up: all 8 divisions, 64 district HQs plus 10 towns in dependent
  dropdowns, with custom search retained. Reviewed GeoNames/Open-Meteo records and
  official division membership. Pinned coordinates avoid wrong fuzzy matches for
  Gopalganj, Rajbari, Chuadanga, Meherpur and Kurigram; documented Jhalakati's stale
  upstream admin metadata. Generated synchronous Flutter catalogue via
  scripts/sync-weather-locations.cjs avoids an unnecessary loading step.
- Actual checks: 26 backend tests pass; all preset mappings and copy consistency,
  avatars/storage, migration fresh/no-op and prior social/privacy features covered.
  Real forecast calls for all 8 divisional capitals returned 7 days/168 hours.
  LAN health at 192.168.0.128 passed; MySQL and the updated background API were
  started for the demo. Health does not itself verify database availability.
- Flutter evidence: 47 tests passed before the added location dropdown follow-up.
  Later wider/landscape/dropdown runs exposed asynchronous asset loading under the
  widget-test clock; the final menu uses generated synchronous data. A decoded-image
  test was updated to precache the actual resized image provider. Final full tests
  and final analyzer were not rerun after the user asked to stop repeated detailed
  verification and finish the APK. Do not report the final source as a fully green
  Flutter suite. Earlier analysis findings were fixed; the final build compiles.
- Headless fixture renders reviewed for home, market, profile, login and earlier
  weather layout; fonts/icons explicitly loaded. Final avatar hit-area alignment
  and weather dropdown layout changed after those renders. These images are not
  final physical-device screenshots. `adb devices -l` listed no device. Actual
  gallery, multi-device/UI/TalkBack/dark mode and release performance remain pending.
- Final delivered APK: **1.1.0 (3)**, `artifacts/khet-khamar-lan-debug.apk`,
  **182,885,645 bytes**. Built successfully after the synchronous menu change;
  final signature verified. SHA-256:
  `74C924E99D6ED1DA347D4092594C12F2C3C76FA567F3539F8CAF2AE97F1EB22A`.
  Debug demo, same package `com.khetkhamar.app`; launcher label Khet-Khamar and new
  icon. Base API `http://192.168.0.128:5000/api`; saved per-phone overrides win.
  Previous binary preserved as `artifacts/khet-khamar-1.0.1-previous.apk`.
- Delivered detailed APP_GUIDE.md after finishing the APK, per user's priority.
  PHONE_TESTING.md, DEVICE_TESTING.md, UI_DESIGN.md and DEPLOYMENT.md updated.
  Next work: user installs/retests this APK; cloud activation after Monday with
  actual provider credentials, zero-spend caps and live migration/upload checks.


### 2026-10-10 — Manual phone testing handoff

- Added PHONE_TEST_CHECKLIST.md: setup, quick first pass, remaining single-phone
  checks, two-account notifications/chat/private-group flows, optional seller/expert/
  admin checks, recovery, responsive layout, cleanup and an ID-based bug report log.
- Corrected stale Following-selector and pre-redesign wording in DEVICE_TESTING.md;
  corrected PHONE_TESTING.md's overly broad claim that final Flutter checks pass.
- Documentation only. Reviewed against the saved app guide and delivery status;
  no app/database behavior tested, no new build, no server/role/deployment changes.
  Physical acceptance remains pending. Existing 1.1.0 (3) APK is still the test build.

### 2026-10-10 — Drive APK delivery

- User requested the checklist in chat and APK in Google Drive. Direct APK upload
  exceeded the connector's 104,857,600-byte limit. Compressed the existing APK,
  unchanged, into artifacts/khet-khamar-1.1.0-build3-laptop-demo.zip (80,238,620 bytes).
- Uploaded ZIP to My Drive using the Google Drive connector; returned success:
  https://drive.google.com/file/d/1eXUIILhr6SnovKwEUaECAmL_UcL17HSQ/view?usp=drivesdk
- Phone installation requires downloading and extracting the ZIP, then opening
  khet-khamar-lan-debug.apk. No new app build or app tests, and no sharing changes.

### 2026-10-10 — Requested local administrator account

- Created the user-requested demo administrator in the laptop database, with a
  bcrypt-hashed password. No credentials are stored in documentation or source.
- Required phone field uses the non-contact placeholder demo-admin-local; no real
  phone number was invented. No email mailbox was created or email sent.
- Actual checks: API login returned the admin role; authenticated GET to the
  protected admin users endpoint returned HTTP 200. Browser UI was not retested.
- Initial sandbox database connection returned EACCES; permitted elevated local
  execution succeeded. No APK rebuild needed. Replace demo credentials before
  public deployment.


### 2026-10-11 — Social profiles, listing messages and interaction polish

- Implemented user-requested profile links from names/avatars in feed, comments,
  group posts/comments/members/requests/owner, marketplace seller, inbox and chat.
  Public profile excludes email/phone/password; shows name, avatar, role, district,
  join year, post/listing counts, posts and seller listings/reviews. Connection
  actions cover request/cancel/accept/decline/disconnect; Message requires accepted
  connection. Only public posts appear here; private group posts are not aggregated.
- Added migration011, marketplace_threads and nullable messages.thread_id. One
  listing/buyer thread is reused; server verifies both participants and recipient.
  Sold/deleted items retain existing discussions; sold items reject new enquiries.
  Different buyers and personal chats stay separate. No message events go to bell.
- Added session-scoped foreground message polling, badges on main-tab message
  buttons, in-app message alert with Open, and marketplace labels in inbox/chat.
  Hidden/background chat routes do not mark incoming messages read.
- Saved state now comes from API and synchronizes across feed/profile/list views.
  Bookmark fills/unfills with bounce/haptics, prevents double taps and restores
  prior state on failure. Clears earlier feedback before showing save errors.
- Flutter approximation of Apple Liquid Glass: bounded navigation blur, floating
  pill with animated selection, brighter sky-blue accent, layered card shading,
  button feedback and route transitions. Scrolling cards avoid per-cell blur;
  reduced motion and high contrast have still/opaque treatments. No measured
  device-performance claim. Kept existing logo, four tabs and natural photo ratio.
- Evidence so far: 32 backend tests passed including new thread authorization,
  unread/read scope, old personal-chat constraints, public-profile privacy, saved
  state, sold/deleted/banned edge cases and fresh/no-op migrations. Existing 50
  Flutter tests passed; focused new tests caught queued save-error feedback, fixed.
  Final full Flutter checks and APK delivery results follow below.
- Resumed after automatic approval review hit a usage limit on the prior server
  start. That attempt was not executed. Normal approved retry on 2026-10-11 started
  updated API (PID 17212). No cloud deployment or credential/sharing changes.

- Final source checks on 2026-10-11: full Flutter suite 59/59 passed before final route/high-contrast refinements; following those refinements, analyzer had no issues and all 9 targeted interaction/layout/render tests passed. The screenshot harness initially left a debug shadow flag changed; fixed test cleanup, then reran the targeted suite successfully. Reviewed headless home, public profile, inbox and marketplace-chat images; physical appearance/motion remain unverified.
- Approved laptop API health check succeeded at http://192.168.0.128:5000/api/health. The restricted sandbox probe could not open a socket; normal approved build script health check succeeded. Migration011 remains applied.

- Packaging: first release attempt hit Kotlin incremental-cache cross-drive paths (project C:, PubCache F:). Disabled Kotlin incremental compilation in mobile/android/gradle.properties; retry recorded in artifacts/apk-1.2.0-build.log. This affects build caching, not runtime behavior or database records.

- Delivery completed 2026-10-11: release APK built successfully after the Kotlin cache adjustment. Verified signature and matching previous certificate, package/version/minimum SDK, size and SHA-256. Uploaded versioned APK to Google Drive; file metadata readback verifies delivery. No public sharing settings changed. Phone installation and two-account acceptance remain user tasks; this is not a live deployment.
- Updated APP_GUIDE.md (public profile/connection/save/message/marketplace contracts), PHONE_TESTING.md, DEVICE_TESTING.md, PHONE_TEST_CHECKLIST.md (U01-U08), UI_DESIGN.md and DEPLOYMENT.md. build-phone.ps1 now defaults to release mode, retains explicit debug option and emits a checksum.


### 2026-10-11 — Isolated live preparation; LAN demo preserved

- User selected fresh live accounts/content and confirmed GitHub, Render, TiDB and Cloudinary accounts exist. Do not import laptop records or reuse the laptop admin. Render browser requires user sign-in; credentials must stay out of chat/docs.
- Added scripts/live-config.js and scripts/live.js for explicit production config, separate khet_khamar_live DB name, TLS/Cloudinary/secrets validation, isolated file env, provider checks, migrations/start/admin. No fallback to laptop .env. Admin CLI respects ENV_FILE while keeping laptop defaults.
- Added live_server.js entry point only for Render: bounded per-IP auth limiter, security headers, DB readiness, graceful shutdown. LAN server.js/app.js are unchanged. Render blueprint uses live wrapper and /api/ready, automatic deployment off. Example local cloud preview uses port 5001.
- Added scripts/prepare-live-package.cjs: backend-only allowlist, known local secret-value guard, normalized source hashes; publication source is artifacts/live-source. Created private GitHub eminence2352/khet-khamar-live; initial commit 7a8ce42. Two older public repositories were not changed. No actual credentials, uploads, APKs or DB dumps were included. This is not a full Flutter source backup.
- Actual checks: 3 new offline tests passed (unsafe configs rejected, no inherited laptop credentials, auth limiter/IP/reset/polling behavior); live entry/CLI syntax checks passed. Approved laptop health probe returned ok. Hash comparison confirmed backend/.env, delivered LAN APK and all 11 migrations unchanged. No database writes or phone rebuilds performed in this preparation. Earlier 32 backend /59 Flutter results remain historical for the app version.
- Current cloud checks pending: selected TiDB instance/schema and zero cap, real TLS/DDL/migration checksums, Cloudinary ping/upload/restart durability, Render HTTPS/cold start, fresh strong admin and live APK. User is signing in to provider sites. Do not describe deployment as verified or fully live.
- Official free-tier/blueprint/locking references rechecked; DEPLOYMENT.md and LIVE_LAUNCH.md document remaining gates and rollback. Three live unit tests are not a substitute for cloud smoke tests.


### 2026-10-11 — First Render migration failure and recovery fix

Render service khet-khamar-demo-api was created on Free at https://khet-khamar-demo-api.onrender.com. User created the fresh khet_khamar_live schema and configured provider secrets directly. Deployment 640197e applied 001–008, then failed in 009 with ER_KEY_COLUMN_DOES_NOT_EXIST; retry hit ER_DUP_FIELDNAME. TiDB validates dependent ALTER clauses against the pre-statement schema.

Added TiDB-only compatibility execution for 009/011: split column/key additions; resume already-created objects using metadata checks of column types/nullability, named indexes and foreign-key targets/delete rules. Mismatches fail rather than being silently recorded. Historical migration SQL/checksums are unchanged; MySQL/MariaDB keep the original execution path. The migration lock still surrounds recovery, and completion is recorded only after all steps succeed. No DROP/TRUNCATE or manual schema_migrations edits are required.

Actual verification: 2 focused tests passed on disposable local MariaDB databases: original fresh/no-op migration runner and partial-009 recovery/repeated-011/schema-drift rejection. This validates the recovery logic locally, not actual TiDB deployment. User must choose Manual Deploy > Deploy latest commit on Render; live retry result pending. Laptop server/config/APK were not changed or restarted.


### 2026-10-11 — Enable phone Live server selection (1.2.1 build 5)

- User reports server selection blocked. Source cause: previous APK had no LIVE_API_BASE_URL, so Live dropdown entry was disabled. Added deployed HTTPS endpoint as default live preset while retaining LAN/emulator startup defaults and per-device selected URL. No credentials embedded.
- Laptop address is stored separately when switching and restored from live; editable laptop input survives dropdown changes. Clear old tokens before changing origin; existing server-probe and sign-out flow retained. Added cold-start guidance.
- Checks actually run: 28 redesign/upload-isolation regression tests passed; 2 new live-selection/laptop-restoration tests passed; final analyzer no issues. Physical phone switching and real live uploads still pending. New artifact uses a separate 1.2.1 filename so the 1.2.0 LAN fallback stays intact. No backend/cloud changes in this task.

- Delivery complete: 1.2.1 (5) release APK built; package/version/signature verified, signer matches previous APK. SHA-256 EAEBD7CBE81B19556A6B31710951FF902E523745EFD37305841FEA072CB30816. Uploaded to Drive and metadata readback confirmed 58,002,137 bytes. Prior 1.2.0 artifact was not overwritten. Test total this change: 30 targeted tests, analyzer clean; real-phone acceptance remains pending.

### 2026-10-14 — Help-notification post destination

- User reported that an expert tapping a `help_request` notification was sent
  directly to comments and could not see the original question. Added the
  authenticated `GET /api/posts/:id` endpoint, including author, engagement
  state and ordered post images.
- Flutter now routes only `help_request` notifications to `PostDetailScreen`.
  The complete post appears first and receives a brief primary-colour outline
  and glow. Comment notifications retain their existing comments destination;
  the highlighted post still exposes its normal comment action.
- Verification this session: `flutter analyze` passed with no issues. The new
  widget test was started but did not finish within the execution window. The
  backend integration test could not start because local MySQL at port 3306
  refused connections; it did not exercise the new route. No APK or cloud
  deployment was made.

### 2026-10-23 — Publish source and package 1.2.2

- Published backend commit `95f7eb8` (`Open help notifications on their
  original post`) to the private `eminence2352/khet-khamar-live` repository.
  Render automatic code deployment remains off, so the user must select Manual
  Deploy > Deploy latest commit in the Render dashboard.
- Built `artifacts/khet-khamar-1.2.2-lan-live.apk` as version 1.2.2 (6), with
  LAN URL `http://192.168.0.128:5000/api` compiled as the initial default.
  Size, SHA-256 and APK signer were checked. The user can change the saved
  Laptop / demo server address in the app without rebuilding.
- No Google Drive connector was available in this session, so the completed APK
  remains local and needs manual Drive upload. No cloud deployment or physical
  phone acceptance was performed in this session.


### 2026-11-07 — CSE 4104 Academic Project Report Generation

- Prepared the full academic project report in LaTeX (`report.tex`) strictly following the CSE 4104 Software Development Project - II syllabus.
- Included all required chapters: Introduction, Literature Review, Requirement Analysis, System Design, Implementation with code snippets, Testing, Results and Discussion, Conclusion and Future Work, and References.
- Configured placeholders for AI-generated diagrams (`1.png` to `5.png`), application screenshots (`6.png` to `16.png`), and live demonstration results (`17.png`).
- Created a comprehensive Image and Diagram Catalog (`IMAGE_CATALOG.md`) with detailed descriptions, exact app navigation steps, and ready-to-use AI prompts/Mermaid code.
- Generated all 17 initial placeholder PNG images (`1.png` to `17.png`) via `scripts/make_placeholders.ps1` so `report.tex` compiles out-of-the-box without missing-file errors.
- All LaTeX syntax, escaped characters, and listings were verified for seamless compilation. No code, APK, or cloud environment changes were made in this task.

### 2026-11-08 — CSE 4104 Technical Presentation Plan

- Created `PRESENTATION_PLAN.md` providing a detailed, 20-slide technical breakdown tailored for a 4-member, 20-minute presentation in front of course instructors.
- Structured the presentation strictly into 4 equal segments (5 slides each, ~4 minutes per speaker): Introduction/Architecture/Security, Feed/Profile/Notifications, Marketplace/Groups, and Weather/News/Admin/Verification.
- Added a full System Feature Matrix slide in the Introduction and integrated technical deep-dives (exact functions, endpoints, Riverpod state updates, SQL queries, and constraints) for each module.
- Preserved exact image numbering (`1.png` to `17.png`) aligned with `IMAGE_CATALOG.md`. Included ready-to-deliver verbal scripts and transition cues for each speaker.
