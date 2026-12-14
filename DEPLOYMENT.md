# Laptop demo and later free hosting

Updated 2026-10-11. **Monday 2026-10-12 still uses the unchanged laptop APK/API. Live preparation is separate; see LIVE_LAUNCH.md for current activation status.** The user has already confirmed the existing same-Wi-Fi setup works. The redesigned APK still needs a phone retest.

## Two environments

| | Laptop demo | Later live demo |
| --- | --- | --- |
| Android connection | `http://LAPTOP_IP:5000/api` | `https://YOUR_SERVICE.onrender.com/api` |
| API | Node/Express on laptop | Render Free web service |
| Database | Existing XAMPP MariaDB | Separate TiDB Cloud Starter database |
| Images | Current local uploads; optional Cloudinary | Cloudinary required |
| Configuration | Private `backend/.env` | Render environment variables; private `.env.live` for checks |
| Availability | Laptop awake; phone on same Wi-Fi | Internet; free service can sleep |
| Accounts/data | Existing laptop data | Separate unless deliberately migrated |

The phone talks to Express, never directly to MySQL. XAMPP **MySQL** must run for the laptop demo; Apache is unnecessary. The live version will not need XAMPP or the laptop.

Login, Settings and startup connection errors expose **Server connection** in every build. A change first probes `/api/health`, clears the old login, then saves the new address. Private-IP HTTP is supported for the laptop; remote servers require HTTPS. A future build can include `LIVE_API_BASE_URL` to enable the preset Live option. Until a real URL exists, that preset is disabled; entering a verified HTTPS URL remains possible. Accounts are separate across environments.

## Monday checklist

1. Start MySQL in XAMPP. From `backend`, run `npm.cmd run db:migrate`, then `npm.cmd run dev`. Do not start another API if `/api/health` already answers.
2. Check the laptop IPv4 address with `ipconfig`. On 2026-10-08 it was **192.168.0.128**; it can change.
3. Keep laptop and phones on the same Wi-Fi. Open `http://192.168.0.128:5000/api/health` on each phone.
4. Install the new APK over the old one. In **Server connection**, correct any saved old address. Keep the laptop awake.
5. Before presenting, use two accounts to check photo upload, feed/notifications, a private-group request, marketplace and weather. See `DEVICE_TESTING.md`.

Rebuild after changing Wi-Fi if desired:

```powershell
.\scripts\build-phone.ps1 -ServerIp 192.168.0.128
```

Changing the saved server address does not require rebuilding.

## Images and Cloudinary

**A photo actually uploaded to Cloudinary is stored independently of the laptop/API.** Keep the same Cloudinary account and URL references. Deleting assets/account or exceeding service limits can affect availability; storage is not a permanent backup guarantee.

Configuration inspection on 2026-10-08 found this checkout defaults to `UPLOAD_DRIVER=local`, with neither the three Cloudinary credentials nor `CLOUDINARY_URL` configured in its `.env`. Values were not printed. Existing photos may nevertheless use external Cloudinary URLs; the app preserves those URLs unchanged. This inspection does not establish where every existing DB image lives.

The new storage adapter supports:

- `UPLOAD_DRIVER=local`: writes under `backend/uploads/`, returns `/uploads/...`. Preserve that folder together with the database for laptop backups.
- `UPLOAD_DRIVER=cloudinary`: requires `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` in the backend environment. Uploads server-side, stores the returned HTTPS URL, and removes the temporary local file. Never embed the secret in Flutter or GitHub.
- Both paths validate JPEG/PNG/WebP signatures and retain the existing 5 MB limit. Profile upload updates only the authenticated user. Removing/replacing an avatar clears/replaces its reference; it does not delete shared or older assets. Periodic orphan cleanup is future work.

Existing local images **do not move automatically**. For a later database import, first transfer local files to Cloudinary and replace references in `post_images.filename`, marketplace image URLs and `users.avatar_url`. Back up first; preserve existing HTTPS references. Alternatively start the live demo with fresh accounts/content. No bulk migration was performed.

Do not store permanent uploads on Render Free: its filesystem is ephemeral and files can disappear after restart, redeploy or sleep. Production startup therefore requires Cloudinary storage.

## Free hosting choice and limits

For this 2–4-user demo, keep the current Express/MySQL stack and use **Render Free + TiDB Cloud Starter + Cloudinary Free**. This avoids rewriting the database for a different service. It is a candidate configuration, not an already-tested live deployment.

- [Render Free](https://render.com/docs/free): sleeps after 15 minutes idle; wake-up can take about a minute; 750 free instance hours per workspace/month. Open health before presenting. Do not add keep-alive pings. Free Postgres expires after 30 days, so it is not the recommended database here.
- [Render billing FAQ](https://render.com/docs/faq): use the free plan and avoid paid add-ons. Without a payment method, exceeding applicable limits can disable service instead of charging overages; confirm the current dashboard behavior before activation.
- [TiDB pricing](https://www.pingcap.com/pricing/): current Starter pricing advertises an organization-level monthly free allowance of 25 GiB row storage, 25 GiB column storage and 250 million request units. Confirm the console's allowance and keep the spending limit at **$0**; quotas, tiers and eligibility can change. Do not provision Dedicated or import the old shared demo DB.
- [Cloudinary pricing](https://cloudinary.com/pricing/): Free currently advertises 25 monthly credits shared across storage, delivery and transformations. This is not 25 GB of each. Its dashboard-user limit is not a limit of three app users. Monitor the account usage.

No free provider promises permanent unlimited hosting or uptime. The laptop remains the fallback.

## Prepare today, activate separately

1. **Repository:** create a private GitHub repository when ready. The backend-only snapshot is now in private https://github.com/eminence2352/khet-khamar-live. The mobile/root workspace remains separate; existing repositories were not changed. Review staged files before the first push. Root `.gitignore` excludes `.env*` except examples, uploads, APKs/artifacts, caches, logs, signing keys and local SDK paths. Do not upload a database dump with real users.
2. **Database:** create a separate Starter database named `khet_khamar_live`. Use provider-issued host/user/password and verified TLS on port 4000. Set `DB_SSL=true`; `DB_SSL_CA_PATH` optionally supplies a provider CA. Certificate verification is never disabled. Set the provider spending cap to zero.
3. **Secrets:** configure the three Cloudinary variables and two independent, random JWT secrets of at least 32 characters. `.env.live.example` contains only placeholders. For checks, copy it to private `.env.live` and run `node scripts/live.js check --env-file .env.live`, then `connect`. The wrapper isolates inherited laptop values and refuses the laptop config/database. Do not overwrite `.env`.
4. **Migrations:** run all eleven migrations against the empty live database and run them again to confirm a no-op. Check foreign keys, indexes and the migration runner's `GET_LOCK` behavior on the actual TiDB cluster. Local MariaDB tests do **not** prove live compatibility. Resolve any difference before importing data; never edit a migration already applied to a shared database.
5. **Render:** connect the private GitHub repository and use `render.yaml`. It specifies Node 22, the `backend` root, Free plan, `npm ci`, validated live migration then live startup, `/api/ready`, generated JWT secrets and externally supplied DB/Cloudinary values. Automatic redeploy is off so future commits do not unexpectedly change the demo. Verify the Free selection before creating the service. The app binds `0.0.0.0` and honors `PORT`.
6. **Smoke check:** health, signup/login/refresh, two-user isolation, upload/profile/feed display, notifications, group approval, marketplace and weather. Restart/redeploy the API and confirm images remain available. No real Cloudinary upload, TiDB migration or Render lifecycle check has been run here.
7. **APK:** once the HTTPS endpoint works, run the script below. Keep the Laptop option for future update sessions.

```powershell
.\scripts\build-live.ps1 -ApiBaseUrl 'https://YOUR_SERVICE.onrender.com/api'
```

That script rejects non-HTTPS addresses and checks health before building. The resulting optimized release-mode **demo APK currently uses the existing debug signing key**, so it is not a Play Store release. Preserve the signing key for install-over updates. Before public/store distribution, configure a private release keystore, complete actual-device testing and review user/data handling. A keystore change can prevent installation over the current APK.

The live APK's configured URL is public information; DB credentials and Cloudinary/JWT secrets remain exclusively on the backend. Same-origin browser admin works without opening CORS to all sites.

## Evidence and rollback

Local evidence: eleven migrations applied; fresh/no-op migration tests and backend tests passed. Cloudinary SDK behavior is covered with a mock, not real credentials. Flutter includes explicit laptop/live selection and authenticated-session clearing. Current APK/hash and final test totals are recorded in `BUILD_PLAN.md`.

Rollback for a demo: choose the laptop URL in Server connection and log into the laptop account. Live data will not appear there automatically. Keep the previous APK and back up the database plus local uploads before any future data migration. A private backend-only GitHub repository was published. No cloud service activation, paid subscription, firewall change or database import was performed.


## 2026-10-11 preparation update

Fresh live accounts/content are selected; no laptop import. The Render-only entry point adds security headers, a bounded single-instance login/signup rate limit, database readiness and graceful shutdown. Existing LAN server.js/app routes are unchanged. The admin CLI now respects explicit ENV_FILE; ordinary laptop use still defaults to backend/.env. Live commands refuse the laptop database name, require verified DB TLS and persistent Cloudinary configuration, and print no credential values.

Run `node scripts/prepare-live-package.cjs` from the project root to generate the backend-only source snapshot in artifacts/live-source. It copies an explicit allowlist, includes a SHA-256 source manifest and refuses known local secret values in included files. Review staged filenames before publishing; the secret check is not a general-purpose security audit. Do not copy the whole working directory to GitHub.

Official documentation rechecked 2026-10-11: [Render blueprint](https://render.com/docs/blueprint-spec) supports automatic deploy off; [TiDB locking](https://docs.pingcap.com/tidb/stable/locking-functions/) supports GET_LOCK with a 1–3600-second timeout, including the migration runner's 10 seconds. Actual target-cluster DDL/FK behavior remains to be verified. [TiDB pricing](https://www.pingcap.com/pricing/) lists organization-level 25 GiB row + 25 GiB column + 250M RUs, while [Starter FAQ](https://docs.pingcap.com/tidbcloud/serverless-faqs/?plan=starter) also describes per-instance allocations; the dashboard cap/allowance governs the chosen instance. [Cloudinary pricing](https://cloudinary.com/pricing) still lists 25 shared monthly credits. Keep all plans free and spending caps at zero.
