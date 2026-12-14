# Android testing with the laptop as server

The phone runs the Flutter app. The laptop runs Express on port 5000 and XAMPP
MySQL locally. Keep the laptop awake and MySQL/API running. If you start the API
in a terminal, keep that terminal open.
Apache is not needed. No cloud deployment or router port forwarding is needed.

## Start the server

The setup session on 2026-09-26 started MySQL and the API in the background.
Check `http://localhost:5000/api/health` first. If it returns `"status":"ok"`,
skip starting a second API process. After restarting the laptop, start MySQL
from XAMPP Control Panel, then use the commands below.

From the project root, in PowerShell:

```powershell
Set-Location backend
npm.cmd run db:migrate
npm.cmd run dev
```

The existing database has already been baselined and migrated. For a new empty
database use `db:migrate` normally. `--baseline-existing` is only for an older
database that already contains the first four migrations; it checks those
objects before recording the baseline. Never replay the old SQL files manually.

## Install the phone build

The laptop Wi-Fi address checked on 2026-10-08 was **192.168.0.128**. Check
`ipconfig` again if Wi-Fi changes. Connect the Android phone to the same Wi-Fi.
Open `http://192.168.0.128:5000/api/health` in its browser; it should show
`"status":"ok"`. A laptop-only health check does not verify phone reachability.

Copy `artifacts/khet-khamar-lan-release.apk` to the phone and tap it to install.
Allow installation from the file-sharing app when Android asks. This is a release-mode demo APK with the existing demo signing key, not a store release. Alternatively enable USB debugging, connect the
phone, and install it using the Android SDK's `adb install -r` command.

The updated APK is version 1.2.0 (build 4), built for the laptop demo with public profiles, animated saves, message badges and separate marketplace threads.
Install it over the previous app on every test phone to keep accounts/settings.
Current automated evidence: 32 backend tests and the full 59-test Flutter suite passed. Final analyzer reported no issues; all nine focused interaction tests passed after the final route/accessibility changes. Earlier emulator checks covered feed photos, marketplace, live weather and news. Physical-phone acceptance is still required.
A later emulator run hit an
Android System UI ANR; it is not recorded as a passed app test.

The updated APK defaults to `http://192.168.0.128:5000/api`. A saved **Server connection**
override takes precedence; check it if a phone still connects to an old address.

If the laptop address changes, use **Server connection** on the app login or
Settings screen (also available after a startup connection failure). Enter the
new address ending in `/api`; the app checks connectivity and signs you out
before switching servers. The choice is saved on that device. You can also
rebuild from the project root:

```powershell
.\scripts\build-phone.ps1 -ServerIp 192.168.0.128
```

The underlying build command, from `mobile`, is:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=http://192.168.0.128:5000/api
```

Without `API_BASE_URL`, Android builds keep using the emulator bridge
`http://10.0.2.2:5000/api`. That address does not work on a physical phone.
Old localhost/emulator photo links are rebased to the selected server by the app.

## If the phone cannot reach the health page

Check the Wi-Fi, laptop IP, running backend, and Windows Firewall. Guest Wi-Fi
may isolate devices. Do not expose MySQL port 3306 or configure router forwarding.
To allow this API on the local Wi-Fi subnet, run this in **administrator
PowerShell** (adjust the interface/program path only if yours differ):

```powershell
New-NetFirewallRule -DisplayName 'Khet-Khamar local API' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 5000 -RemoteAddress LocalSubnet -InterfaceAlias 'Wi-Fi' -Profile Any -Program 'C:\Program Files\nodejs\node.exe'
```

The setup session did not change Windows Firewall. This rule is restricted to
the Node program, Wi-Fi interface, local subnet and API port. To remove it:

```powershell
Get-NetFirewallRule -DisplayName 'Khet-Khamar local API' | Remove-NetFirewallRule
```

For USB-only testing without Wi-Fi, use `adb reverse tcp:5000 tcp:5000` and run
Flutter with `--dart-define=API_BASE_URL=http://127.0.0.1:5000/api`. Keep the USB
connection attached; use `adb -s DEVICE_ID` when multiple devices are connected.

## Admin and test flows

Start with `PHONE_TEST_CHECKLIST.md` for ordered, tickable manual tasks.
Use `DEVICE_TESTING.md` to track multiple phones with separate accounts.

Open `http://localhost:5000/admin/` on the laptop. Admin sign-in uses an existing
app account. To grant that account admin access, from `backend` run:

```powershell
npm.cmd run admin:grant -- YOUR_ACCOUNT_EMAIL
```

No existing account was automatically promoted. Basic accounts apply for
seller/expert access in Settings; the admin approves them. Refresh Profile
after approval. Roles and bans are enforced from the database on every request.

Test signup/login/logout and account switching; posts/photos/likes/replies;
saved posts; marketplace create/edit/sold/reviews; district weather and news
sharing; connection acceptance, follows and notifications; expert help requests;
chat between accepted connections; public group joining, posting and moderation.
Use a second account to exercise permissions. The news tab starts with clearly
labelled official resources; an admin can add sourced, dated news.

Chat polls while the conversation is open. Notifications update every five
seconds while the app is open, with an unread bell count and highlighted rows.
Public groups allow immediate joining. Private groups remain discoverable, but
only approved members can read posts/comments and the member list. The owner
accepts/rejects requests and moderates posts/comments. Members can like/comment.
Physical-phone, release-build and final visual acceptance remain separate from
the automated checks documented in BUILD_PLAN.md.

References: [Flutter Android builds](https://docs.flutter.dev/deployment/android),
[Android local server access](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server),
[Open-Meteo forecast API](https://open-meteo.com/en/docs).


## Current redesign and future live option

Version 1.1.0 adds a blue-glass interface, custom Android logo, profile photos and weather dropdowns for all eight divisions, all 64 district headquarters and ten additional towns. Keep using the laptop for Monday 2026-10-12. The live preset remains unavailable until a real endpoint is configured; the laptop option remains available afterward. See `DEPLOYMENT.md` for separate environments, free-tier limits, signing and Cloudinary/local-image persistence.

## Delivered build

Current delivery: version 1.2.0 (4), release-mode laptop demo, 58,002,137 bytes. Signature verified; signer matches the previous APK. Exact size, SHA-256, signing verification and delivery link are recorded in BUILD_PLAN.md. Full Flutter suite: 59 passed; backend suite: 32 passed. Physical phone testing remains pending. See APP_GUIDE.md for every feature and the connection process.

The build-phone.ps1 script now defaults to release mode. Use -BuildMode debug only when troubleshooting with Flutter debugging. Apply all 11 migrations before running the new API. Do not point the new APK at an older API missing marketplace threads/public profiles.


## 1.2.1 server-switch update — 2026-10-11

The updated APK enables Live server at https://khet-khamar-demo-api.onrender.com/api. Install over the existing app, then open Profile > Settings > Server connection (or the server button on Login). Choose Live server and Connect and sign in. The free server may take about a minute to wake. Create a fresh live account; laptop accounts are separate.

For Monday, choose Laptop / demo server, confirm the current laptop address and connect with your laptop account. The laptop address is remembered separately; changing Wi-Fi still requires updating it. The selected server survives app restarts. The old 1.2.0 APK remains available as a fallback; uninstalling is unnecessary. Check both directions on the phone and verify live avatar/post images before calling the cloud setup accepted.
