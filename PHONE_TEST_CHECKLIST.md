# Khet-Khamar: manual phone test tasks

Prepared 2026-10-11 for APK **1.2.0 (4)**, `artifacts/khet-khamar-lan-release.apk`.
All tasks start **untested**. Tick only after the expected result happens on your
phone. For a failure, leave the box empty and record its task ID below. Mark
unavailable roles/devices **Skipped**, not passed. Start with sections 1–3;
then use a second phone/account for section 4. You do not need to repeat passing
tasks unless a fix affects them.

Test date: ______  Phone/model: ______  Android: ______  Laptop IPv4: ______

Account A / role (no password): ______  Account B / role: ______

## Priority checks for version 1.2 — after setup, with two accounts

- [ ] **U01 Save:** Tap a bookmark: it bounces and fills. Reopen Saved Posts and restart the app; the saved post remains. Unsave and confirm removal.
- [ ] **U02 Profiles:** Tap names AND photos from feed, comments/replies, group posts/comments/members and marketplace seller. Each opens the correct person, without private email/phone or private-group posts.
- [ ] **U03 Connection:** Request from A; accept on B. A and B show Connected and can Message. Also try cancel and decline with an unconnected account.
- [ ] **U04 New message:** With B on the feed, send from A. Within roughly five seconds B gets a Messages badge and preview, not a bell notification. Open takes B to the correct chat.
- [ ] **U05 Read/background:** While viewing the same chat, incoming messages appear without duplicate previews. Leave/background it; unseen messages must remain unread. Resume and check the badge.
- [ ] **U06 Marketplace:** Without connecting, tap Message seller on a listing. Inbox clearly marks Marketplace and the listing title. Personal chat stays separate.
- [ ] **U07 Privacy/context:** Use two buyers on the same listing; neither can see the other's discussion. Use a second listing with the same seller; conversations remain distinct. Mark an item sold; existing chat remains and new enquiries are blocked.
- [ ] **U08 UI:** Switch tabs, scroll posts and open/back out of profiles. Check dark mode, large text and reduced motion. Note clipped controls or stutters rather than assuming device performance from automated tests.

## 1. Connect and install — do this first

- [ ] **S01** Start XAMPP **MySQL**; keep the laptop awake. Apache is unnecessary.
- [ ] **S02** Open `http://localhost:5000/api/health` on the laptop. Expect
  `"status":"ok"`. If the API is stopped, open PowerShell in the project folder,
  run `cd backend`, then `npm.cmd run dev`; leave that window open. Do not start
  another copy if the health page already works. See PHONE_TESTING.md for migrations/setup.
- [ ] **S03** Connect the phone and laptop to the same Wi-Fi. Run `ipconfig` on
  the laptop and find the active Wi-Fi adapter's IPv4 address. The last recorded
  address was **192.168.0.128**, but it may have changed.
- [ ] **S04** On the phone browser, open `http://YOUR_LAPTOP_IP:5000/api/health`
  using that address. Expect `"status":"ok"`. If this fails, resolve Wi-Fi,
  server or firewall connectivity before testing the app (PHONE_TESTING.md).
- [ ] **S05** Install the supplied APK over the previous app. Confirm the blue
  Khet-Khamar icon appears and the app opens. If installation fails, record the
  Android error; do not uninstall or clear data just to hide the problem.
- [ ] **S06** In **Server connection**, use `http://YOUR_LAPTOP_IP:5000/api`.
  Expect a successful connection. A saved old address overrides the APK default;
  changing servers signs you out. Log in and confirm actual feed data loads.

## 2. Quick first pass — one phone, about 15–20 minutes

- [ ] **Q01 — Account:** Log in, close and reopen the app. Expect the same account
  to remain signed in. With a test account, try an incorrect password once:
  expect an understandable error, then successful login with the correct password.
- [ ] **Q02 — Home:** Confirm Discover is at the top, Connections is below, and
  there is no For you/Following selector. Person-plus opens Discover; the people
  icon opens accepted Connections.
- [ ] **Q03 — Post:** Publish a clearly labelled `PHONE TEST` text post. Expect
  it in the feed after refresh. Open it, comment, like/unlike and save/unsave;
  expect counts and Saved Posts to follow your actions without duplicates.
- [ ] **Q04 — Photos:** Publish one portrait 3:4 photo and one landscape 4:3
  photo. Check feed, your profile posts and Saved Posts: full photos should keep
  their proportions rather than being forced into landscape crops.
- [ ] **Q05 — Scrolling:** Scroll down a populated feed, open a post and return;
  switch tabs and return. Expect the feed position to be retained and further
  scrolling/refresh to work without duplicate posts or a stuck loader.
- [ ] **Q06 — Profile photo:** Choose a gallery photo and cancel its preview:
  the old avatar must remain. Choose again, save, reopen Profile and confirm the
  new avatar persists. Change it, then remove it and confirm initials return.
- [ ] **Q07 — Profile details:** Edit name/district, save and reopen. Expect the
  saved values. Open Saved Posts, Messages, Groups, Notifications and Help from
  their available destinations; none should be a dead button.
- [ ] **Q08 — Weather:** Change from Dhaka to another division and district.
  Expect the selected place in the heading and a forecast, or an explicit error;
  it must not silently display Dhaka. Select a day and temperature/rain/wind:
  expect readable charts, icons, units and hourly details.
- [ ] **Q09 — Marketplace:** Browse, search, apply category/district filters,
  clear them and open a listing. Expect matching results, full image, BDT price,
  unit, seller/contact information and a useful empty state for no matches.
- [ ] **Q10 — Reopen:** Close/reopen the app once more. Expect your account,
  saved server and successfully saved posts/profile changes to remain.

## 3. Remaining single-phone checks

- [ ] **P01 — Signup:** Create a separate test account with its own email/phone.
  Expect required-field feedback and successful registration with valid details;
  retrying an already registered email/phone should show an error.
- [ ] **P02 — Account isolation:** Log out of A and into B. Profile, Saved Posts,
  inbox and notifications must belong to B. Switch back and confirm A's data.
- [ ] **P03 — Weather coverage:** Open each division: Barishal, Chattogram,
  Dhaka, Khulna, Mymensingh, Rajshahi, Rangpur and Sylhet. Sample a district in
  each and **Sylhet → Sreemangal**. Check district menus are populated and
  selections load the right named place. Headquarters forecasts are not district averages.
- [ ] **P04 — Weather search:** Search another Bangladesh town. Expect selectable
  matching results; a nonsense search must show no results/error rather than
  replacing your location with unrelated weather.
- [ ] **P05 — Resources:** In Weather → News & resources, copy a source link
  and open it in a browser. Share a card to the feed: expect an editable composer;
  cancel once to confirm it does not publish automatically.
- [ ] **P06 — Layout:** Check light/dark mode, larger Android font size,
  landscape and the keyboard on post/login/comment forms. Important buttons
  must remain reachable, text readable and content free of overflow.
- [ ] **P07 — Network recovery:** Turn phone Wi-Fi off, try refreshing, then
  reconnect and retry. Expect a useful error and recovery. Repeat while choosing
  a profile photo: a failed upload should allow retry and must not claim success.
- [ ] **P08 — Restart offline:** Close/reopen while offline, reconnect and retry.
  Expect recovery without losing the stored account. Record any login/session
  error verbatim; expired-session recovery has a known follow-up below.
- [ ] **P09 — Accessibility (if used):** Enable TalkBack and navigate the main
  tabs, photo controls and notification actions. Expect understandable labels
  and reachable controls. Restore your usual phone settings afterward.

## 4. Two-phone tests — A and B use different accounts

One phone can alternate accounts for basic checks, but automatic notifications
and chat arrival need two active devices to test properly. Most lists may need
reopening or refresh. **Foreground notifications poll about every 5 seconds;
open chats about every 6 seconds.** Allow roughly 10–15 seconds on a healthy
connection and record longer delays. No Android push is expected when closed.

- [ ] **T01 — Requests:** A finds B in Discover and sends a connection request.
  B declines once; repeat and accept. Also try cancelling an outgoing request.
  Expect correct pending/accepted state, without duplicate connections.
- [ ] **T02 — Notifications:** Keep A's app open while B comments on A's test
  post. Without pulling to refresh, expect A's bell count to update and a new
  unread row with visible emphasis/dot. Open it: expect the relevant discussion
  and updated read state/count.
- [ ] **T03 — Notification actions:** On test notifications, use Mark as read,
  Mark as unread, Remove and Mark all read. Expect row styling and badge to agree;
  removing a notification must leave the underlying comment/post intact.
- [ ] **T04 — Resume:** Background A, then have B comment again. Reopen A:
  expect notifications to catch up. Absence of an Android system notification
  while closed is expected for this build.
- [ ] **T05 — Shared content:** A posts a photo and changes their profile photo.
  B refreshes and checks the post, avatar, comments and likes. B saves the post:
  it should appear only in B's Saved Posts.
- [ ] **T06 — Chat:** With the connection accepted, exchange messages while both
  chats are open. Expect automatic arrival, correct sender/order and no duplicates.
  Reopen the conversation and check history and unread state.
- [ ] **T07 — Disconnect:** Disconnect A and B, then attempt a new message.
  Expect sending to be blocked while previous history remains readable. Following
  alone must not unlock messaging. Reconnect if needed for remaining tests.
- [ ] **T08 — Public group:** A creates a test public group; B joins and posts.
  Both like/unlike and comment. Expect updated counts after refresh; B must not
  have A's owner controls. B leaves: posting should require membership again.
- [ ] **T09 — Private visibility:** A creates a private group with a test post.
  B can discover its name/description but cannot read posts, comments or members.
- [ ] **T10 — Private requests:** B requests then cancels; requests again and
  A rejects; requests once more and A accepts. Expect correct state each time.
  After acceptance/reopening, B can see content, post, like and comment.
- [ ] **T11 — Removal/privacy:** A removes B from the private group. After
  refresh/reopening, B must lose private content/member access. A changes the
  group to public: expect the confirmation and public behavior. Change back to
  private and check non-member access is blocked again.
- [ ] **T12 — Ownership:** As a normal non-admin account, check the other user's
  post/group/listing: editing/deleting their content and owner-only management
  must not be available. Test only your own disposable accounts/content.

## 5. Role-dependent tasks — skip if accounts are unavailable

Do not change a real user's role just for this checklist. Admin setup and role
details are in APP_GUIDE.md and PHONE_TESTING.md. Record skipped coverage.

- [ ] **R01 — Seller application:** A basic account requests seller access.
  An existing administrator reviews it in the laptop admin page. Check rejection
  or approval feedback/status; after approval and profile refresh, seller controls
  should become available. Basic accounts must not create listings as sellers.
- [ ] **R02 — Listing lifecycle:** An approved seller creates a test listing
  with a photo. B finds it; seller edits price/details, then marks it sold.
  Refresh: expect updated details, removal from active browsing and retention
  in the seller's own listings. Delete only the disposable listing at the end.
- [ ] **R03 — Reviews:** B reviews the seller, edits the review and removes it.
  Expect one review per reviewer/seller with updated rating/count. The seller
  must not review themselves. Check copying the contact phone number works.
- [ ] **R04 — Expert/help:** If an approved expert is available, exercise the
  expert help-request flow and check its recipient notification. Record the
  request/status you actually see; general Help & Support is guidance, not live chat.
- [ ] **R05 — Report/admin:** Report your disposable test account with a clearly
  labelled test reason. An existing admin should see and resolve/dismiss it.
  Reporting alone must not instantly ban the account. If testing ban/unban,
  use only the disposable account and restore it afterward.
- [ ] **R06 — Admin news:** If needed for the demo, publish a labelled test news
  item with its date from the admin page and check it in the app. Remove only
  the test item afterward. Ordinary accounts must not access admin actions.

## 6. Finish and choose what to fix

- [ ] **F01** Repeat sections 1–2 on a second Android device if available;
  record its model/version separately. Do not assume the first phone covers it.
- [ ] **F02** Remove disposable test posts/listings/groups/reviews if desired;
  retain anything needed to reproduce a bug. Restore changed phone settings.
- [ ] **F03** Log failures below, with a screenshot or short video when useful.
  Never include passwords, tokens or private configuration files.
- [ ] **F04** Before the demo, repeat only the connection/login and the exact
  presentation route. Keep laptop power, Wi-Fi, MySQL and API ready.

**Fix first:** cannot install/connect/log in, crashes, lost data, private group
data visible to non-members, or another user's data/actions exposed. Next fix
broken demo features. Cosmetic spacing/animation issues can follow afterward.

| Task ID | Phone / Android | Steps and actual result | Expected result | Severity | Screenshot / status |
| --- | --- | --- | --- | --- | --- |
| | | | | | Untested |

Copy this for each bug:

```text
Task ID:
Phone / Android / APK version:
Account role (no password):
Steps:
Expected:
Actual / exact error:
Happens every time or sometimes:
Screenshot/video:
```

Known limits: this is a debug APK, so do not use its frame rate to claim release
performance. Android background push, offline synchronization, payments and
live hosting are not included. An expired refresh token during an open session
may show an API error instead of taking you to Login; record it if encountered.
No physical-phone tests were performed when this checklist was written. Historical
automated checks and the final APK build are documented separately in BUILD_PLAN.md.


## 1.2.1 server-switch update — 2026-10-11

The updated APK enables Live server at https://khet-khamar-demo-api.onrender.com/api. Install over the existing app, then open Profile > Settings > Server connection (or the server button on Login). Choose Live server and Connect and sign in. The free server may take about a minute to wake. Create a fresh live account; laptop accounts are separate.

For Monday, choose Laptop / demo server, confirm the current laptop address and connect with your laptop account. The laptop address is remembered separately; changing Wi-Fi still requires updating it. The selected server survives app restarts. The old 1.2.0 APK remains available as a fallback; uninstalling is unnecessary. Check both directions on the phone and verify live avatar/post images before calling the cloud setup accepted.
