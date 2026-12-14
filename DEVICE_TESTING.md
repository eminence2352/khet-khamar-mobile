# Android device test checklist

For an ordered, tickable phone-testing session, start with
[PHONE_TEST_CHECKLIST.md](PHONE_TEST_CHECKLIST.md). This file retains the device
matrix and earlier regression context. All physical checks remain pending until performed.

Run this on the redesigned build before the Monday demo. Use the same APK on every device:
`artifacts/khet-khamar-lan-release.apk` (1.2.0, build 4; 2026-10-11 interaction update).

## Setup

1. Keep the laptop awake with XAMPP MySQL and the Node API running.
2. Connect each phone to the same home Wi-Fi as the laptop.
3. On each phone, open `http://192.168.0.128:5000/api/health` in its browser.
   Expect `"status":"ok"`. Recheck the laptop IPv4 with `ipconfig` if it changes.
4. Install the APK, open **Server connection**, and enter
   `http://192.168.0.128:5000/api`. The new APK defaults to this address;
   each phone may have its own saved override. Changing it signs that phone out.
5. Use separate app accounts on phones A and B for interaction tests. Keep one
   basic account to check role restrictions. Do not share account passwords in
   the results log.

This address is for the local network. Devices elsewhere need a separate hosting
or connection arrangement; remote access has not been configured.

If available, include a smaller-screen phone and a different Android version.
Two phones are enough to start; a third can check layout and compatibility.

## Device log

| Device | Model / Android version | Install + server | Account role | Basic checks | Two-phone checks |
| --- | --- | --- | --- | --- | --- |
| A: user's current phone | Not recorded | Home-network setup reported working, 2026-10-03 | Not recorded | Pending | Pending |
| B: second phone | Not recorded | Pending | Basic suggested | Pending | Pending |
| C: optional third phone | Not recorded | Pending | Any | Pending | Optional |

The user's connectivity confirmation does not verify all app features. Mark a
check passed only after performing its steps on the named device.

## Basic checks on every phone

| Check | Expected result |
| --- | --- |
| Install and open | App opens without a crash; server connection succeeds |
| Login and reopen | Login works; closing and reopening the app restores the session |
| Feed and photos | Existing posts and uploaded photos load; scrolling and refresh work |
| Post composer | Keyboard does not hide required controls; photo selection works after any requested Android permission |
| Weather and news | A district forecast and resource cards load; sharing opens a prefilled composer |
| Profile destinations | Edit Profile, Saved Posts, Messages, Groups, Notifications and Community open |
| Screen fit | Buttons and text remain usable on the smaller screen and with a larger system font |
| Account switching | Log out, log into another account, and verify profile, saved posts, notifications and inbox belong to that account |

## Two-phone interaction checks

Most lists update when reopened or manually refreshed. Open chats poll every six
seconds while active. Notifications poll every five seconds while the app is
foregrounded and refresh on resume; the feed bell displays the shared unread count.
Use clearly labelled test content and remove only content created for this test.

| Action | Expected result on the other phone |
| --- | --- |
| A creates a text/photo post; B refreshes Feed | B sees the post and photo |
| B likes, comments and replies; A refreshes/reopens the post | Counts and comments match; the author receives the relevant notification |
| B saves A's post | It appears in B's Saved Posts; it is not automatically saved for A |
| A requests a connection with B; B accepts | Both can see the accepted connection and open a conversation |
| A and B exchange chat messages; background and reopen the chat | Messages appear, unread state updates, and reopening catches up without duplicates |
| Disconnect the test accounts and attempt another message | New sending is rejected; earlier conversation history remains readable |
| A creates a public group; B joins and posts | Both see the post after refresh; only the owner has owner moderation controls |
| A or B likes and comments on a group post | Counts and comments update; liking again removes that account's like; a comment notifies the post author |
| B leaves the group and tries to post | Posting is unavailable or rejected until B joins again |
| Seller A creates a listing; B opens it, then A edits or marks it sold | Details refresh correctly; a sold item leaves the active browse list but remains under the seller's own listings |
| B reviews seller A and updates that review | Rating/content update as one review; A cannot review themselves |
| A attempts to edit/delete B's post or listing, or B attempts owner-only group actions | The controls are absent or the API rejects the action (test with non-admin accounts) |

Seller/expert tests require approved roles. No existing user account has been
promoted to admin by this setup. Use the admin instructions in `PHONE_TESTING.md`
once the admin account is chosen. Also test role request/approval/profile refresh,
expert help notifications, and reports with those accounts.

## Connection recovery

On one test phone, briefly disable Wi-Fi, try refreshing, then reconnect and
retry. Expect an understandable connection error and recovery without losing
the stored account. Also close and reopen the app while offline, then retry
after reconnecting. Keep the laptop API running for the other test phone.

Known follow-up: an expired refresh token during an already-open session shows
an API error rather than automatically returning to Login. Record its impact
if encountered; this behavior has not been marked complete.

## Retest the 2026-10-03 fixes

1. Keep B on Feed while A sends a connection request or comments on B's post.
   The bell count should update within about five seconds without pulling to
   refresh. Open Notifications: unread rows have a tinted background, bold text
   and a dot. Check the menu's Mark as read, Mark as unread and Remove actions;
   check that the bell count follows each change. Background and reopen the app
   to check immediate catch-up. Android system push is not part of this build.
2. Post a portrait 3:4 image and a landscape 4:3 image. Feed, profile posts,
   saved posts and listing detail should show each full image without cropping.
3. Person-plus must open Discover; the two-person icon must open accepted
   Connections. Pending connection requests are on Requests. The redesigned
   home no longer shows a For you/Following selector; follow/unfollow remains
   available in Discover.
4. Create a private group as A. B can discover it but cannot see posts or the
   member list. B requests to join; A opens Join requests and rejects it. Check
   B stays outside. Request again and accept; after reopening/refreshing the
   group, B can read, post, like and comment. Cancel a pending request too.
5. Remove B from that private group; after refresh, posts/comments/member list
   must be inaccessible. Change privacy as A and check the public/private
   behavior. Existing members remain members; a private-to-public edit asks the
   owner to confirm because existing content becomes visible.

Record these as pending until performed on physical phones. Earlier automated
checks do not replace this two-device retest. The final full Flutter suite was
not rerun after the location-menu follow-up; see BUILD_PLAN.md for exact evidence.

## Record a failure

Record the phone model, Android version, account role, screen, steps, expected
result and actual result. Include a screenshot or short recording when useful;
omit passwords, tokens and unrelated personal notifications.

| Device / version | Steps | Expected | Actual | Status / fix |
| --- | --- | --- | --- | --- |
| User phone; model/version not recorded | Receive a notification without refreshing | Badge, new row and unread styling appear | Manual refresh required; no clear unread feedback | D1 fixed in 1.0.1; physical retest pending |
| User phone; model/version not recorded | View a 3:4 image | Original proportions and full content | Cropped into a fixed landscape shape | D2 fixed in 1.0.1; physical retest pending |
| User phone; model/version not recorded | Tap person-plus / people icons | Discover / existing connections | Person-plus opened Following feed | D3 remapped in 1.0.1; physical retest pending |
| User feedback / feature request | Interact with group posts and choose private membership | Likes/comments and owner-approved joining | Text-only posts and public-only groups | D4 added in 1.0.1; physical retest pending |

The redesign is delivered in 1.2.0 (4). Before the demo, prioritize blocking
bugs found by the basic and interaction checks. Keep untested roles and flows
explicitly pending in `BUILD_PLAN.md`.


## Redesign checks for 1.2.0 (4)

- Confirm the blue sprout/field launcher logo replaced Flutter's icon. If the launcher caches an old icon, reopen the launcher before reinstalling or deleting data.
- Home: Discover in the top bar, Connections underneath, no For you/Following selector. Scroll a populated feed; open a post and return; switch tabs and return. Position should be retained. Like/comment/save and notification menu must still work.
- Profile: choose a portrait image, preview, cancel, retry after a network failure, save, reopen, then remove after confirmation. A second account should see the new identity photo after refresh. Selecting a photo alone must not save it.
- Weather: choose every division in the dropdown, then sample another district and a town (for example Sylhet -> Sreemangal). The heading and readings must change; unavailable data must show an error, never silently revert to Dhaka. Switch days and temperature/rain/wind; check units and hourly detail values.
- The dropdown includes all 64 district headquarters plus ten towns. A district forecast refers to its headquarters, not an average over the entire district. Other Bangladesh towns can be searched.
- Marketplace: search, filter, open an image, create/edit/sold/delete an owned listing and leave a review from another account.
- Check 320/360-width phones, large system font, landscape, keyboard, light/dark mode and TalkBack. Headless layout tests do not replace this step.
- Record actual frame timing/memory in profile or release mode before claiming performance gains; this APK runs in release mode but has not been profiled on a phone.

Automated and headless evidence is recorded in BUILD_PLAN.md. No connected Android device was available during the 2026-10-08 implementation. The previous connectivity report does not mark this checklist complete.
