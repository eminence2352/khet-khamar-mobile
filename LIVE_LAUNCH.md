# Live launch checklist — separate from Monday's LAN demo

Prepared 2026-10-11. Fresh live accounts/content selected by the user. No laptop data import.

Private preparation repository: https://github.com/eminence2352/khet-khamar-live (backend only).

## State

- [x] Render Free blueprint, Node 22, manual deploys, separate live startup.
- [x] Separate live configuration/commands with TLS, Cloudinary and DB-name guards.
- [x] Live-only login/signup rate limiting and response security headers.
- [x] Readiness endpoint checks the database; normal laptop health route stays unchanged.
- [x] Backend-only publication package, known-local-secret check and source checksums.
- [x] Reviewed source pushed to the separate private GitHub repository; older repositories unchanged.
- [ ] New empty TiDB database and zero spending cap confirmed in the dashboard.
- [ ] Cloudinary credentials configured privately and real upload verified.
- [ ] Live migrations/checksums verified on the selected TiDB instance.
- [ ] Render service activated with the correct secrets and HTTPS URL.
- [ ] Two-account smoke tests, image persistence after restart and cold-start check.
- [ ] Strong live admin account created and promoted; laptop admin not copied.
- [ ] Live APK built, installed and internet-only connection tested.

This is a preparation checklist, not a claim that an arbitrary percentage of deployment has been tested. Account ownership exists; active cloud service checks still need the real configuration.

## Preserve tomorrow's demo

Keep using `artifacts/khet-khamar-lan-release.apk` (1.2.0 build 4), XAMPP MySQL and the existing API on port 5000. Do not replace backend/.env, import live data, restart the laptop server for live work, or rebuild/overwrite the LAN APK. The live example uses port 5001 for an optional local cloud-connected process. Render assigns its own PORT.

The phone's Server connection setting is per installation. Switching clears login; live and laptop accounts differ. For tomorrow, leave it on the laptop URL. After launch, the live build retains the Laptop option, and the existing APK can already accept a custom HTTPS endpoint.

## Provider setup

1. GitHub: use the private backend-only preparation repository. The local publication source is artifacts/live-source; it is not the full Flutter source backup.
2. TiDB: create a separate empty database named `khet_khamar_live`. Keep Starter spending at zero and confirm the dashboard allowance. Use a dedicated account/instance where available. Do not point to an older project database.
3. Cloudinary: retain the free account, enter credentials only in private `.env.live` or Render's secret fields. Existing laptop uploads remain local; live content starts fresh.
4. Render: import render.yaml from the private repository. Confirm Free, Node 22 and automatic deploy off. The start command validates live configuration, applies migrations, then starts the live-only server. Health path is `/api/ready`. Do not add paid database/disk services.

## Commands, run from backend

Copy `.env.live.example` to `.env.live` and fill it privately. Never paste secret values into chat, docs or Git. Generate independent JWT secrets with a password manager or local cryptographic generator; use at least 32 random characters. Shell/Render environment mode is also supported without --env-file.

```powershell
node scripts/live.js check --env-file .env.live
node scripts/live.js connect --env-file .env.live
# Explicit write to the separate cloud schema, only after check/connect succeed:
node scripts/live.js migrate --env-file .env.live
node scripts/live.js migrate --env-file .env.live
node scripts/live.js connect --env-file .env.live
```

`check` is offline validation. `connect` queries DB/TLS, tests a short-lived advisory lock, checks migration checksums if present, and pings Cloudinary; it writes no users/content/images. It does not prove that DDL, foreign keys or real uploads work. A second migration run must do nothing. Never run `npm test` against the cloud database: integration tests are intended for local disposable fixtures.

Optional cloud-connected local preview: `node scripts/live.js start --env-file .env.live` (port 5001 from the example). No changes are needed to the existing port-5000 process.

Create a fresh live account with a strong unique password through the app. Promote only that account:

```powershell
node scripts/live.js admin YOUR_LIVE_EMAIL --env-file .env.live
```

This is an intentional role change against the live DB. Do not reuse/copy the demo admin password. Existing laptop admin remains unchanged.

## Acceptance before giving out the live URL

- Open `/api/health` and `/api/ready`; both should return status ok.
- Sign up two disposable live demo accounts; test login, refresh, logout and personal data separation.
- Upload avatar/post/listing images, restart/redeploy Render, and verify images still load from HTTPS Cloudinary URLs.
- Test connection requests, personal messages, listing-scoped discussions and unread badges.
- Test private-group join approval and denial of private content to nonmembers.
- Test weather, marketplace filters and seller/profile links.
- Sign in to browser `/admin/` with the fresh live admin; verify protected API access.
- Leave service idle, then open health in a browser and allow about a minute for wake-up before opening the app. The app's current request timeout is 30 seconds, so a cold service may need Retry. No automatic keep-alive traffic is configured.
- Confirm provider usage remains within the free allowance; review dashboard costs.
- Build using `scripts/build-live.ps1 -ApiBaseUrl https://YOUR_SERVICE.onrender.com/api`, then test from mobile data rather than laptop Wi-Fi.

Live guard: 30 combined login/signup attempts per IP per 10 minutes, in-memory for one Render instance. Shared Wi-Fi users share that allowance. Counters reset on restart. Other app polling is not limited by this guard. Broader anti-abuse controls remain a future requirement for public-scale use.

## Rollback

Choose Laptop in Server connection and log in with the laptop account. Keep the laptop awake and MySQL/API running. Live records will not appear locally. Disable the live service if needed; do not delete databases to roll back a demo. Automatic deploy is off. Never attempt to undo an applied SQL migration by editing its file.

## Verification record

2026-10-11: 3 offline preparation tests passed; live CLI/server syntax checks passed. LAN API health returned ok; hashes confirm laptop .env, delivered LAN APK and all 11 migration files unchanged. No cloud DB writes, service activation or live APK build yet. Provider sign-in/configuration is pending.


### 2026-10-11 — First Render migration failure and recovery fix

Render service khet-khamar-demo-api was created on Free at https://khet-khamar-demo-api.onrender.com. User created the fresh khet_khamar_live schema and configured provider secrets directly. Deployment 640197e applied 001–008, then failed in 009 with ER_KEY_COLUMN_DOES_NOT_EXIST; retry hit ER_DUP_FIELDNAME. TiDB validates dependent ALTER clauses against the pre-statement schema.

Added TiDB-only compatibility execution for 009/011: split column/key additions; resume already-created objects using metadata checks of column types/nullability, named indexes and foreign-key targets/delete rules. Mismatches fail rather than being silently recorded. Historical migration SQL/checksums are unchanged; MySQL/MariaDB keep the original execution path. The migration lock still surrounds recovery, and completion is recorded only after all steps succeed. No DROP/TRUNCATE or manual schema_migrations edits are required.

Actual verification: 2 focused tests passed on disposable local MariaDB databases: original fresh/no-op migration runner and partial-009 recovery/repeated-011/schema-drift rejection. This validates the recovery logic locally, not actual TiDB deployment. User must choose Manual Deploy > Deploy latest commit on Render; live retry result pending. Laptop server/config/APK were not changed or restarted.


## 1.2.1 server-switch update — 2026-10-11

The updated APK enables Live server at https://khet-khamar-demo-api.onrender.com/api. Install over the existing app, then open Profile > Settings > Server connection (or the server button on Login). Choose Live server and Connect and sign in. The free server may take about a minute to wake. Create a fresh live account; laptop accounts are separate.

For Monday, choose Laptop / demo server, confirm the current laptop address and connect with your laptop account. The laptop address is remembered separately; changing Wi-Fi still requires updating it. The selected server survives app restarts. The old 1.2.0 APK remains available as a fallback; uninstalling is unnecessary. Check both directions on the phone and verify live avatar/post images before calling the cloud setup accepted.
