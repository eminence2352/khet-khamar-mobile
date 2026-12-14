# Khet-Khamar: app and connection guide

Version **1.2.1 (build 5)** · Android demo · Updated **2026-10-11**

This guide explains what the app does, how to use each feature, how phones connect to the laptop, where data and images live, and how the later live version will work. It describes the implemented source; it does not mark every phone flow as tested. See [Build plan](BUILD_PLAN.md) for verification history and [device checklist](DEVICE_TESTING.md) for acceptance.

## 1. What the app is

Khet-Khamar is a farmer-community course project combining a social feed, agricultural marketplace, weather, resources, connections, private messages and groups. The Android app is the interface. An Express API handles accounts, permissions, data and uploads. MySQL/MariaDB stores the records.

The demo currently runs on the laptop. A phone does not need XAMPP, Node.js or a database installed. It needs the APK and a network connection to the laptop API. Weather additionally needs the laptop to reach Open-Meteo over the internet.

The redesign uses sky blue, pearl glass-like cards, dark readable text, Manrope with a Bengali font fallback, and a new sprout/field logo. Feed photos retain their original proportions; avatar photos use circular framing. The four main tabs remain **Feed, Market, Weather, Profile**.

## 2. Install and connect now

### Existing laptop setup

1. Open XAMPP Control Panel and start **MySQL**. Apache is not required.
2. Check `http://localhost:5000/api/health` in the laptop browser. If it returns `"status":"ok"`, an API is already listening; do not start a duplicate.
3. If the API is not running, open PowerShell in the project folder and run:

```powershell
Set-Location backend
npm.cmd run db:migrate
npm.cmd run dev
```

4. Keep that terminal open, or keep the existing background API process running. Keep the laptop awake.
5. Connect the Android phone and laptop to the **same Wi-Fi**.
6. Check the laptop's Wi-Fi IPv4 address using `ipconfig`. The address checked on 2026-10-08 was **192.168.0.128**.
7. On the phone's browser, open `http://192.168.0.128:5000/api/health`. A successful laptop-only check does not establish phone reachability.
8. Copy `artifacts/khet-khamar-lan-release.apk` to the phone, tap it and allow installation from that file-sharing app if Android asks. Install over the existing app to preserve its stored settings/session when Android accepts the same signing key.
9. Open Khet-Khamar. If necessary, choose **Server connection** on Login, select the laptop option and enter `http://192.168.0.128:5000/api`. Use your existing laptop account or sign up.

This is an optimized release-mode demo APK using the existing demo signing key, not a Play Store release. Its SHA-256 file is next to it. The previous 1.0.1 APK is retained in `artifacts/khet-khamar-1.0.1-previous.apk`.

### If the laptop IP changes

Switching between hall and home Wi-Fi commonly changes the laptop address. Run `ipconfig` and use the **IPv4 Address under the active Wi-Fi adapter**, not a gateway, VPN or disconnected adapter.

On the app, go to **Profile -> Settings -> Server connection**, or use the same option on Login/startup connection failure. Enter the new address ending in `/api`. The app checks health, signs out the old session and saves the new address on that phone. Log in again. You normally do not need another APK just because the IP changed.

Saved server settings take priority over the URL built into the APK. Updating the APK will not automatically replace an older saved address. `localhost` on a phone means that phone; `10.0.2.2` is the Android emulator bridge and is not the laptop address for a physical phone.

### What must remain running

| Component | Needed for laptop demo? | Why |
| --- | --- | --- |
| XAMPP MySQL | Yes | Holds accounts, posts, connections, messages, listings and other records |
| Express/Node API on port 5000 | Yes | Receives requests from the APK |
| Laptop awake and reachable | Yes | It is the server |
| Same Wi-Fi | Yes, for the normal LAN setup | Lets phones reach the private laptop address |
| XAMPP Apache | No | Express serves this API and its browser admin |
| Internet | For weather and cloud-hosted images | Local database features do not themselves require a cloud service |
| Android Studio or Flutter editor | No | A built APK runs independently |

Closing the API terminal, stopping MySQL or letting the laptop sleep can interrupt the demo. This does not normally erase stored records. Do not expose database port 3306 to phones or configure router forwarding for this demo.

## 3. How the connection works

```mermaid
flowchart LR
    Phone[Android APK] -->|HTTP on same Wi-Fi, port 5000| API[Express API on laptop]
    API --> DB[(XAMPP MySQL)]
    API --> Weather[Open-Meteo weather]
    API --> Local[Local uploaded images]
    API -. when configured .-> Cloud[Cloudinary]
```

The app sends authenticated requests to an address ending in `/api`. The API checks the account and its current role before reading or changing data. The health endpoint is public and only confirms the API process responds; login or another database-backed operation is needed to establish that MySQL also works.

Each phone has its own secure login storage and server choice. Use different accounts on different phones to demonstrate requests, likes, messages, group approvals and notification delivery. The two environments do not automatically synchronize records.

## 4. Accounts, login and roles

### Signup, login and sessions

Signup asks for name, email, phone and password; district is optional. Email and phone are unique. Login accepts the email **or** mobile number through the same identifier field. The current mobile form requires a password of at least six characters.

The API issues a 20-minute access token and a seven-day refresh token. The app stores them securely and attempts refresh when necessary. Reopening the app restores an available session. A temporary startup network failure offers Retry/Server connection rather than immediately deleting stored credentials.

Use **Profile -> Settings -> Log out** before sharing a phone or changing accounts. Changing server also signs out, so a laptop token is not sent to the later live server. Email OTP, password-reset email and social sign-in are not implemented in this demo.

### Role permissions

| Role | Main capabilities |
| --- | --- |
| Basic | Feed, comments, connections, messages, groups, weather/resources, browse listings and review other sellers |
| Seller | Community features plus create/manage owned marketplace listings |
| Expert | Community features plus notifications for help-request posts |
| Admin | Browser administration: role approval, reports, bans, content moderation and news/resources |

A user has one role at a time. To apply, open **Profile -> Settings**, choose Request seller role or Request expert role, and wait for an administrator. The screen shows pending/approved/rejected status. Refresh your profile/current role after approval. Sending a request does not grant the role immediately. Existing admins are not created by an ordinary signup or by a button in the APK.

## 5. Feed and posting

### Home layout

The top bar contains **Discover** (person-plus), the notification bell and Messages. **Connections** (people icon) sits below the top bar. There is no For you/Following home selector, as requested.

The composer opens a new post. Feed posts load progressively while scrolling; pull down to refresh. Existing loaded content is retained where possible during retries. Main tabs keep their state after first opening, and returning from a post should retain feed position. The feed is not an automatically ranked recommendation engine.

### Create a post

Tap **Share with your community...** or the photo action. Enter content, optionally attach photos, and publish. A help-request option identifies a question for experts; relevant active experts receive an in-app notification, excluding the author.

Uploads use JPEG, PNG or WebP, up to 5 MB per file. Photo filenames are generated by the server. A failed upload/post displays an error and can be retried. Selecting a photo alone does not publish a post.

### Interact with posts

- **Like:** tap the heart; tap again to remove your like. Counts and your selected state update, with failure handling.
- **Comment:** open comments, add a comment or tap Reply on an existing comment. Replies form a nested conversation.
- **Save:** tap the bookmark or the post menu's save action. Open **Profile -> Saved Posts** to return later. The post menu provides removal from saved posts.
- **Delete:** an author can delete their own post. A comment author or the post owner can delete a comment and its replies. Confirm deletion when asked.

Editing published posts/comments is not part of the current interface. Feed/profile views share post mutation updates for likes, creation and comment counts. Other users generally see new feed content after refreshing; notification polling does not turn the whole feed into a live push stream.

## 6. Photos and profile

### View/edit profile

Profile shows your name, district, role where applicable, photo/initials and own posts. It also links to Edit Profile, Saved Posts, Messages, Groups, Notifications, Community, Help & Support and Settings.

**Edit Profile** changes name and district. Current email/phone/password editing is not provided there. Refresh the profile after an administrator changes your role.

### Add, change or remove your photo

1. Tap the camera on Profile or **Change photo** while editing the profile.
2. Choose from the Android gallery.
3. Review the circular preview. Choose another image if needed.
4. Tap **Use this photo** to save, or Cancel to retain the current photo.
5. To remove an existing photo, choose Remove photo and confirm. Initials replace it.

The gallery request bounds the chosen image to 1024 pixels and requests compressed quality before uploading. Upload validation also runs on the backend. Failed uploads leave the existing stored photo in place and allow retry. The API changes only the authenticated user's photo.

Shared identity surfaces use the photo or an initials fallback: feed authors, comments, community, inbox, notifications, group posts/comments/members/requests and marketplace seller detail. Other accounts or cached screens may need refresh to see a recent change. Circular avatar framing does not crop ordinary feed photos to a fixed ratio.

### Where images live

Current laptop configuration defaults to **local storage** under `backend/uploads/`. This checkout does not currently have Cloudinary credentials configured. Existing external Cloudinary URLs remain external and are not rewritten to the laptop.

A photo actually uploaded to Cloudinary remains there independently of the laptop API. The backend now supports Cloudinary using server-only credentials and `UPLOAD_DRIVER=cloudinary`. Merely choosing that future deployment plan does not move existing local files. Back up the database and local upload folder together. Later transfer local files and update their references, or start the live demo with fresh content.

Replacing/removing an avatar detaches its reference; it does not automatically delete old/shared image assets. See [deployment guide](DEPLOYMENT.md) for configuration, persistence and cleanup limitations.

## 7. Discover, connections and following

**Discover** searches people and shows their name, role, district and avatar. Its actions include Connect, Follow/Unfollow, Posts and Report.

A connection is a request that the other person accepts. **Connections** shows accepted relationships; **Requests** separates pending requests. Incoming requests can be accepted or declined. Outgoing requests can be cancelled. Accepted relationships can be disconnected.

**Follow** is separate from an accepted connection. Following alone does not grant messaging permission. The home Following selector has been removed, but the existing follow/unfollow relationship remains supported.

Tap **Posts** to view that person's posts. The people icon represents existing connections; person-plus represents discovery/new connections.

## 8. Messages

Open Messages from the top bar, Profile or an accepted connection. The inbox lists conversations. Open a conversation to read its history and send text messages. Open chats poll for new messages every six seconds; the UI supports reading newer/older messages and unread state.

Personal chats require an accepted connection. Listing-specific marketplace discussions do not require a connection. Disconnecting stops new sending while preserving readable existing conversation history. Group conversations are represented through group posts/comments rather than a separate group-chat messenger. Calls, voice notes, message attachments and Android background push are not implemented.

## 9. Notifications

The bell shows a shared unread count. Notifications are fetched approximately every five seconds while the app is in the foreground and refreshed on resume. Polling pauses when the app is backgrounded. This update includes **in-app notifications only**; it does not add Android notifications while the app is closed.

Unread rows have visual emphasis and an unread marker. Open a notification to mark it read and navigate to its supported destination, such as a post's comments, connection requests, a group or group-post discussion. Use the row menu to mark read/unread or remove it. **Mark all read** clears your remaining unread state.

Notifications cover supported social events such as comments/replies, connection activity, help requests, role decisions and group activity. They are recipient-owned; another account cannot mark your notifications read. Removing a notification does not delete the post, message or relationship that caused it.

## 10. Groups and private membership

Open **Profile -> Groups** to browse or create a group. Creation asks for a name, description and public/private visibility. The creator becomes its owner and can later edit its details/privacy.

| Group type | Discoverability and membership |
| --- | --- |
| Public | Signed-in users can see content/member information and join directly |
| Private | Name/description remain discoverable; posts, discussions and member list require membership; joining creates a request |

For a private group, a visitor taps Request to join. The owner opens **Join requests** and accepts or rejects it. A waiting user can cancel a request; a rejected user can request again. Changing privacy does not remove existing members.

Members can create text posts, like/unlike group posts and add comments. The UI exposes counts and discussion access. Owners can review requests, manage members, moderate supported content and delete their group; authors have their own permitted deletion actions. A non-member must not see private group posts or member data simply by opening a direct link. Leaving a group removes membership access according to its visibility.

## 11. Marketplace

### Browse and contact

Open **Market** to search listing titles/descriptions. The filter sheet supports category, district and your own listings. Categories are crops, livestock, equipment, supplies and other. Clear filters to broaden results.

Each card shows a photo when available, title, price in **BDT**, unit, district, seller and availability. Open it for full description, district/thana, seller details, phone number and reviews. Copy the seller's phone number to contact them through your preferred phone app. Product detail photos preserve their natural ratio.

This is a classifieds demo: there is no checkout, online payment, delivery tracking or order-management system. Seller contact information is deliberately visible in listing detail.

### Sell/manage listings

An approved seller can tap **Sell** and enter a title, description, category, price, unit, district, thana, optional image and status. Owners can edit their listings, mark them sold or delete them. Public browsing shows active listings; your own-listings filter also allows management of your sold entries.

A nonnegative valid price is required. The API enforces ownership, rather than relying only on whether the edit button is visible.

### Reviews

Open Seller reviews from a listing. Choose a rating from 1–5 and write a review. Each reviewer has one review per seller; submitting again updates that review. You can remove your own review. Self-review is rejected. The screen includes average/count and existing reviews.

## 12. Weather: all divisions and districts

Open **Weather** and use **Division**, then **City / district**. Selecting a division defaults to its capital. District entries represent their town/headquarters; this is not a whole-district or whole-division average. Additional Bangladesh towns can be searched with **Find another town**.

The catalogue includes:

| Division | Districts |
| --- | --- |
| Dhaka | Dhaka, Faridpur, Gazipur, Gopalganj, Kishoreganj, Madaripur, Manikganj, Munshiganj, Narayanganj, Narsingdi, Rajbari, Shariatpur, Tangail |
| Chattogram | Chattogram, Bandarban, Brahmanbaria, Chandpur, Cumilla, Cox's Bazar, Feni, Khagrachhari, Lakshmipur, Noakhali, Rangamati |
| Rajshahi | Rajshahi, Bogura, Chapainawabganj, Joypurhat, Naogaon, Natore, Pabna, Sirajganj |
| Khulna | Khulna, Bagerhat, Chuadanga, Jashore, Jhenaidah, Kushtia, Magura, Meherpur, Narail, Satkhira |
| Barishal | Barishal, Barguna, Bhola, Jhalokati, Patuakhali, Pirojpur |
| Sylhet | Sylhet, Habiganj, Moulvibazar, Sunamganj |
| Rangpur | Rangpur, Dinajpur, Gaibandha, Kurigram, Lalmonirhat, Nilphamari, Panchagarh, Thakurgaon |
| Mymensingh | Mymensingh, Jamalpur, Netrokona, Sherpur |

Additional towns: **Savar, Tongi, Bhairab, Akhaura, Ishwardi, Mongla, Benapole, Kuakata, Sreemangal and Saidpur**. District membership follows the [Bangladesh National Portal](https://bangladesh.gov.bd/views/district-list/District-List/); checked coordinates come from [Open-Meteo's GeoNames-based geocoder](https://open-meteo.com/en/docs/geocoding-api). Noakhali uses Maijdi. Menu choices use reviewed coordinates to avoid similarly named places in the wrong district.

The weather view provides:

- Current temperature, condition artwork and day/night appearance.
- High/low temperatures, humidity, precipitation amount and wind speed.
- A seven-day strip; tap a day to inspect its forecast.
- Hourly **Temperature, Rain and Wind** metrics from 168 actual hourly forecast entries.
- Tap/drag on the chart, an accessible slider, and expandable hourly details.
- Explicit °C, mm, km/h and percentage units. Rain amount and rain probability are different measurements.
- Asia/Dhaka forecast times, update time and source attribution. Missing readings appear as unavailable rather than fabricated zeroes.

Pull down to refresh. The backend caches forecasts for ten minutes. Location menus are bundled and immediately available offline; fetching weather still requires the API and internet. Unknown custom searches show an error. No crop-treatment recommendations are inferred from these forecasts.

## 13. News, resources and sharing

Inside Weather, switch to **News & resources**. Cards show title, summary, source name/link, type and publication date when applicable. News and evergreen resources are distinguished; seeded official resource links are not presented as invented current news.

Use Copy link to open a source in a browser, or Share to feed to open a prefilled post composer. Review/edit the text and publish it yourself; merely opening the composer does not publish. Administrators manage this content through the browser admin interface.

## 14. Reports, help and settings

To report a person, open Community, choose **Report**, describe the issue and submit. Settings also points to this flow. Reports go to administrators; reporting does not instantly ban or disconnect the person.

Help & Support provides in-app guidance. It is not an external support-ticket or live-chat service. Settings shows the current role, role application/status, a profile refresh action, Server connection, reporting access and Log out.

## 15. Browser administrator

On the laptop, open `http://localhost:5000/admin/`. Sign in with an existing account that has the admin role. To grant that role to a chosen existing active account, an operator can run from `backend`:

```powershell
npm.cmd run admin:grant -- YOUR_ACCOUNT_EMAIL
```

No account was promoted automatically in this update. Do not distribute an administrator's password to demo users.

The browser admin provides user lookup and ban/unban, seller/expert request approval/rejection, report resolution/dismissal, deletion of supported content, and news/resource publishing. News requires a valid publication date; resource links must use HTTP/HTTPS. The server checks administrator authority on every protected action. Ordinary mobile users cannot gain this access by hiding/showing a UI control.

## 16. Later live deployment

Monday **2026-10-12** remains a laptop demonstration. Afterward the proposed small-demo setup is **Render Free for Express, separate TiDB Cloud Starter for the database, Cloudinary Free for images**. No cloud service has been deployed or GitHub repository pushed during this preparation.

In the live arrangement, phones reach an HTTPS API through the internet and no longer require your laptop or XAMPP. Free services have quotas and can sleep; the first request may take time. Confirm zero spending caps/Free plans before activating resources.

The app keeps Server connection in every build. Once an actual live URL is available, a build can include its Live preset while still allowing a laptop address for later update sessions. Switching signs out; local and live accounts/posts are separate unless deliberately migrated.

See [DEPLOYMENT.md](DEPLOYMENT.md) for exact environment variables, TLS, Cloudinary setup, image migration, free-tier source links, repository preparation, live checks and rollback. `scripts/build-live.ps1` checks an HTTPS endpoint and produces an optimized demo APK. Its current signing configuration is still the debug key, so Play Store signing remains separate work.

## 17. Troubleshooting

| Symptom | What to check/do |
| --- | --- |
| Phone cannot open `/api/health` | Same Wi-Fi, current laptop IPv4, laptop awake, API port 5000 and Windows Firewall; guest Wi-Fi may isolate devices |
| Health works but login fails | MySQL is running, database settings/migrations, correct account credentials and selected environment |
| App still connects to hall/old Wi-Fi | Correct the saved Server connection URL; a saved choice overrides the newly installed APK default |
| API says address already in use | An API is already on port 5000; use that process or intentionally stop the old one before restarting |
| Images missing after moving live | Local upload files were not migrated, or references were not updated; Cloudinary URLs and local paths are different storage cases |
| Photo rejected | Use JPEG/PNG/WebP <=5MB; try another gallery image; wait for upload success before leaving |
| Notifications appear only after reopening | Check app foreground state, network and server; closed-app Android push is not part of this build |
| Cannot message someone | Personal chat needs an accepted connection; use Message seller on an active listing for a marketplace enquiry |
| Private group content hidden | Membership requires owner approval; refresh after acceptance |
| Cannot create a listing | Request/obtain seller approval, then refresh your profile/current role |
| Weather unavailable | API/laptop internet, upstream service response, custom place spelling; try a known dropdown entry and retry |
| Old launcher icon remains | The launcher may cache icons; reopen it. Do not clear app data merely to refresh the icon |
| Login expired in an already-open screen | Return to Login/log out and sign in again if refresh cannot recover; automatic routing for every expired-session screen remains pending |

Firewall and USB-only details are in [PHONE_TESTING.md](PHONE_TESTING.md). The app's same-Wi-Fi connection is already user-reported working on an earlier build; the redesigned build needs the normal phone retest.

## 18. Data, source and maintenance reference

| Area | Main location |
| --- | --- |
| Flutter app / version | `mobile/lib/`, `mobile/pubspec.yaml` |
| Shared visual system | `mobile/lib/core/theme/`, `core/widgets/` |
| Feature screens/providers/models | `mobile/lib/features/` |
| API routes | `backend/src/routes/` |
| Schema and upgrades | `backend/src/db/migrations/`, `backend/scripts/migrate.js` |
| Image validation/storage | `backend/src/middleware/upload.js`, `services/image_storage.js` |
| Weather and location catalogue | `backend/src/services/weather.js`, `backend/src/data/` |
| Refresh generated offline location menu | `node scripts/sync-weather-locations.cjs` after editing/reviewing canonical JSON |
| Laptop/private configuration | `backend/.env` (never publish) |
| Live example and Render setup | `backend/.env.live.example`, `render.yaml` |
| APK building | `scripts/build-phone.ps1`, `scripts/build-live.ps1` |
| App icon/fonts | `mobile/assets/brand/`, `mobile/assets/fonts/` |
| Delivery APK, hash and logs | `artifacts/` (ignored by Git) |

All protected API routes use a Bearer token. Major groups are `/api/auth`, `/users/me`, `/posts`, `/comments`, `/uploads`, `/listings`, `/sellers/:sellerId/reviews`, `/weather`, `/news`, `/community`, `/messages`, `/groups` and `/admin`. Only the first example includes the `/api` prefix for brevity; all groups are mounted under it. Exact contracts and source mapping are in BUILD_PLAN.md. The public browser page is `/admin/`; its protected API is `/api/admin`.

Migration010 adds profile photos; migration011 adds marketplace conversation threads. Run the migration command before using this APK with an older laptop database. Migrations are checksummed; do not edit an already-applied SQL file or replay old scripts by hand. Back up records and local images before later imports/migrations.

## 19. Current delivery evidence and remaining limits

- APK 1.2.0 (4) built 2026-10-11: 58,002,137 bytes, signature verified and matches the previous installed demo. Exact SHA-256 and Drive download are recorded in BUILD_PLAN.md.
- Backend: 32 tests passed, including marketplace conversation authorization, scoped reads/unread counts, profile privacy, saved state and fresh/no-op migrations.
- Real weather service calls succeeded for all eight division capitals, returning seven days and 168 hours each.
- Flutter: full 59-test suite passed on 2026-10-11; final targeted interaction checks and analyzer status are recorded in BUILD_PLAN.md.
- Headless fixture renders and earlier layout checks are development evidence, not actual Android screenshots. No phone was attached to ADB. Physical gallery, two-device flows, dark mode/TalkBack and frame-time/memory profiling remain pending.
- Offline synchronization, closed-app push, payments/orders, password-reset email, store signing and actual live deployment are not included.

Use this guide for app behavior; use BUILD_PLAN.md for evidence/status, UI_DESIGN.md for design decisions, PHONE_TESTING.md for connection setup, DEVICE_TESTING.md for acceptance and DEPLOYMENT.md for the later cloud transition.


## 20. Version 1.2 interaction update

**Public profiles:** Tap a person's name or photo in the feed, comments/replies, group posts/comments/member lists/join requests, seller details or chat. The same profile shows name, avatar, role, district, joining year, public posts and active listing counts. Seller profiles include listings and reviews. Private email, phone and private-group posts are not exposed here. Your own profile has no self-connect action.

**Connections:** Connect sends a request. Pending outgoing requests can be cancelled; incoming requests can be accepted or declined. Accepted relationships show Connected, with a disconnect confirmation. Message opens personal chat once connected. Following alone does not grant personal-chat permission.

**Save:** The bookmark fills with a short bounce and touch feedback. Tap again to unsave. State persists on the server and synchronizes with Saved Posts. A failed request restores the previous state and shows an error. Reduced-motion settings suppress the animation.

**Message alerts:** The Messages button has an unread count. While signed in and the app is foregrounded, a five-second check refreshes the count and shows an in-app preview for a new incoming message, with Open to the correct conversation. Initial existing unread messages show a badge without replaying old popups. The active conversation suppresses duplicate previews; background/hidden conversations do not clear unread state. The general bell continues to show social notifications, not messages. Closed-app Android push is not included. Open chat refreshes every six seconds.

**Marketplace discussion:** Open an active listing and choose Message seller. A conversation is created or reused for that listing and buyer/seller pair. No connection is needed. The inbox adds a Marketplace label, shop marker and listing title; chat keeps a listing context banner. Personal chat and each listing conversation remain separate, as do different buyers. Existing discussion history remains usable after an item is sold or deleted; sold items cannot start new enquiries. Banned accounts cannot send. Listing creation, sold state, contact copying and reviews remain available.

**Visual behavior:** Floating glass navigation, animated tab selection, short page transitions, rounded touch controls and blue message bubbles preserve the sky-blue/pearl theme. Scrolling cards avoid individual blur filters. Reduced motion and high contrast use simpler treatments. These are Flutter materials inspired by Apple guidance, not native iOS Liquid Glass.


## 1.2.1 server-switch update — 2026-10-11

The updated APK enables Live server at https://khet-khamar-demo-api.onrender.com/api. Install over the existing app, then open Profile > Settings > Server connection (or the server button on Login). Choose Live server and Connect and sign in. The free server may take about a minute to wake. Create a fresh live account; laptop accounts are separate.

For Monday, choose Laptop / demo server, confirm the current laptop address and connect with your laptop account. The laptop address is remembered separately; changing Wi-Fi still requires updating it. The selected server survives app restarts. The old 1.2.0 APK remains available as a fallback; uninstalling is unnecessary. Check both directions on the phone and verify live avatar/post images before calling the cloud setup accepted.
