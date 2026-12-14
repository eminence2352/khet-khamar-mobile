# Khet-Khamar: Comprehensive Presentation Plan & Technical Slide Guide

**Course:** CSE 4104 -- Software Development Project -- II  
**Project:** Khet-Khamar Mobile Application & Web Administration Backend  
**Duration:** ~20 Minutes (4 Members $\times$ 5 Slides each $\approx$ 4--5 Minutes per Speaker)  
**Total Slides:** 20 Content Slides + 1 Title Slide  
**Associated Files:** [`report.tex`](report.tex), [`IMAGE_CATALOG.md`](IMAGE_CATALOG.md)  
**Last Updated:** 2026-11-08  

---

## Master Presentation Overview

| Slide \# | Speaker | Section / Topic | Focus & Main Technical Feature | Image / Asset |
|:---:|:---:|---|---|:---:|
| **0** | All | Title Slide | Project Title, Course (CSE 4104), Team Members, Supervisor | -- |
| **1** | **Speaker 1** | Introduction & Problem | Rural agricultural challenges, information disconnect & intermediaries | -- |
| **2** | **Speaker 1** | Target Users & Roles | Role-Based Access Control (RBAC): `basic`, `seller`, `expert`, `admin` | **`2.png`** |
| **3** | **Speaker 1** | Feature Matrix | Complete high-level system feature overview across all 4 subsystems | -- |
| **4** | **Speaker 1** | System Architecture | Flutter (Riverpod) $\leftrightarrow$ Express 5 REST API $\leftrightarrow$ MySQL + Open-Meteo | **`1.png`** |
| **5** | **Speaker 1** | Security & Auth Pipeline | Dual-token JWT (20-min access, 7-day refresh), bcrypt, Keystore storage | **`3.png`** |
| **6** | **Speaker 2** | Community Feed | Infinite-scroll feed, natural 3:4/4:3 image layout, Riverpod optimistic likes | **`7.png`** |
| **7** | **Speaker 2** | Post Composer & Help Alerts | `is_help_request` pipeline & automated notification dispatch to experts | **`8.png`** |
| **8** | **Speaker 2** | Profile & Role Applications | User profile management, avatar updates, role upgrade state machine | **`13.png`** |
| **9** | **Speaker 2** | In-App Notifications | Foreground 5s polling, unread count badge, active-route banner suppression | -- |
| **10** | **Speaker 2** | Direct Messaging & Inbox | End-to-end 1-on-1 personal chat, 6s poll interval, unread counters | **`14.png`** |
| **11** | **Speaker 3** | Agricultural Marketplace | Classifieds board, 5 category ENUMs, 64-district filter, BDT currency | **`9.png`** |
| **12** | **Speaker 3** | Product Detail & Reviews | Contact seller phone action, 1--5 star reviews, anti-duplicate constraint | **`10.png`** |
| **13** | **Speaker 3** | Seller Flow & Validation | `requireRole('seller')`, Multer image processing, 1024px mobile downscale | -- |
| **14** | **Speaker 3** | Community Groups | Public vs. Private group isolation, membership access subqueries | **`15.png`** |
| **15** | **Speaker 3** | Group Moderation | Join request approval lifecycle, owner moderation & member removal | -- |
| **16** | **Speaker 4** | Weather Engine | 64-district geocoded coordinates, 168-hour parsing, 10-min in-memory cache | **`11.png`** |
| **17** | **Speaker 4** | News & Extension Guides | Official advisory cards, deep linking, direct "Share to feed" composer intent | **`12.png`** |
| **18** | **Speaker 4** | Web Admin Dashboard | Express-hosted single-page portal (`/admin/`), user bans, request approvals | **`16.png`** |
| **19** | **Speaker 4** | Testing & Verification | 32 backend tests (`node --test`), 59 Flutter tests, live Wi-Fi physical test | **`17.png`** |
| **20** | **Speaker 4** | Conclusion & Roadmap | Achievements against SDP-II objectives, FCM push, bKash, on-device AI | -- |

---

## Detailed Slide-by-Slide Content & Technical Reference

---

### Slide 0: Title Slide (Cover)
* **Presenter:** Lead / Speaker 1
* **Slide Header:** Islamic University of Technology (IUT) / Department of Computer Science and Engineering
* **Course Code & Title:** CSE 4104: Software Development Project -- II
* **Project Name:** Khet-Khamar (ক্ষেত-খামার)
* **Subtitle:** A Mobile Community and Agricultural Marketplace Platform for Farmers
* **Team Details:** [Student Name 1 & ID], [Student Name 2 & ID], [Student Name 3 & ID], [Student Name 4 & ID]
* **Supervised By:** [Supervisor / Course Instructor Name & Designation]
* **Presentation Cue:** Introduce the project name, team members, and the core purpose of Khet-Khamar.

---

### SECTION 1: Introduction, Architecture & Security (Speaker 1)
**Speaker 1 Time Allocation:** ~4.5 to 5 Minutes (Slides 1 to 5)

---

#### Slide 1: Project Motivation & Problem Statement
* **Presenter:** Speaker 1
* **Visual Layout:** Split conceptual card (Problem vs. Solution)
* **Slide Bullet Points:**
  * **Exploitative Middlemen:** Smallholder farmers lose up to 40--50% of harvest value to intermediaries (*farias* and *arotdars*) due to zero direct market visibility.
  * **Scattered & Delayed Advisory:** Urgent crop pest/disease outbreaks lack timely agricultural extension advice, leading to improper chemical pesticide use.
  * **Generic Weather Forecasts:** Commercial media broadcasts broad division-level weather, lacking localized, actionable rainfall and wind readings for sowing and harvest planning.
  * **Khet-Khamar Solution:** An integrated Android platform connecting farmers directly to buyers, verified agronomists, and district-level weather metrics.
* **Technical Highlights:**
  * Client-server design engineered for low-bandwidth rural networks.
  * Zero platform transaction fees on agricultural listings.
* **Presenter Talking Points:**
  *"Good morning respected instructor. Our project, Khet-Khamar, addresses three critical bottlenecks in the agricultural supply chain of Bangladesh: the loss of profit to middlemen, lack of timely agronomist advice during pest attacks, and the absence of localized hourly weather data. Khet-Khamar combines social learning, peer-to-peer commerce, and meteorological tracking into a single, lightweight mobile client."*

---

#### Slide 2: Target Users & Role-Based Access Control (RBAC)
* **Presenter:** Speaker 1
* **Visual Asset:** **`2.png`** *(System Use Case Diagram)*
* **Slide Bullet Points:**
  * **Single-Role Architecture:** Every registered account maintains exactly one active role at a time, strictly enforced at the database level.
  * **`basic` (Farmer):** Browse social feed, publish farm updates, like/comment, join groups, view weather, browse marketplace, and review sellers.
  * **`seller`:** All `basic` capabilities plus permission to create, edit, and mark marketplace listings as sold.
  * **`expert`:** Verified agronomists receiving automated in-app alerts whenever a post is tagged as a "Help Request".
  * **`admin`:** Web portal access for role review, content moderation, user suspension, and news publishing.
* **Technical Deep Dive:**
  * **Database Table:** `users.role` defined as `ENUM('basic', 'seller', 'expert', 'admin') DEFAULT 'basic'`.
  * **Role Upgrade Pipeline:** Farmers submit role upgrade requests via mobile settings (`POST /api/users/me/role-request`), creating records in `role_change_requests (user_id, requested_role, status)`. Status follows the lifecycle `pending` $\rightarrow$ `approved` / `rejected`.
* **Presenter Talking Points:**
  *"To maintain platform safety, Khet-Khamar implements strict Role-Based Access Control. Rather than allowing anyone to post commercial listings or claim to be an agronomist, users register as basic farmers and must apply for Seller or Expert roles through our audit pipeline. The Use Case diagram on the right illustrates the operational boundaries of each actor."*

---

#### Slide 3: System Feature Matrix & Functional Scope
* **Presenter:** Speaker 1
* **Visual Layout:** 4-Quadrant Technical Matrix
* **Slide Bullet Points:**
  * **1. Community & Advisory:** Real-time social feed, natural aspect ratio photos (3:4 portrait, 4:3 landscape), threaded comments, post bookmarking, and targeted "Help Request" tagging.
  * **2. Direct P2P Marketplace:** Classifieds categorized into Crops, Livestock, Equipment, and Supplies. Dynamic 64-district filtering, transparent BDT pricing, direct seller calling, and 1--5 star reviews.
  * **3. Meteorology & Advisory:** Live 7-day and hourly weather forecasting for all 8 divisions and 64 districts in Bangladesh with in-memory caching; official extension news bulletins.
  * **4. Communications & Administration:** One-on-one personal messaging, listing-specific inquiry chat threads, public/private farming interest groups, and a browser-based admin portal.
* **Technical Scope Boundaries:**
  * Classifieds model: direct buyer-seller phone & in-app communication (no third-party payment gateway commission).
  * Foreground polling architecture: lightweight client execution without closed-app battery drain.
* **Presenter Talking Points:**
  *"Here is the complete functional matrix of Khet-Khamar. Instead of requiring three separate apps for social networking, trading, and weather forecasting, our platform consolidates these four modules into a unified mobile client backed by a single REST API."*

---

#### Slide 4: System Architecture & Technical Stack
* **Presenter:** Speaker 1
* **Visual Asset:** **`1.png`** *(System Architecture Diagram)*
* **Slide Bullet Points:**
  * **Client Tier (Mobile):** Flutter 3.13 / Dart SDK 3.13+. Uses **Riverpod 2.6** for reactive compile-time state management and `flutter_secure_storage` for encrypted token persistence.
  * **Application Server (API):** Node.js 22 LTS with **Express 5.2.1** running modular route controllers, security middlewares, and file streaming.
  * **Data Tier:** Relational **MySQL 8.0 / MariaDB 10.4** with connection pooling via `mysql2` (pool size: 10 connections) and versioned SQL schema migrations.
  * **External Services:** **Open-Meteo REST API** for live weather models and **Cloudinary** / local Multer disk storage for multipart image payloads.
* **Technical Flow:**
  * Android APK $\xrightarrow{\text{HTTP / REST over Port 5000}}$ Express API Router $\xrightarrow{\text{Connection Pool}}$ MySQL DB.
* **Presenter Talking Points:**
  *"Our architecture follows a clean three-tier client-server model. As shown in Figure 4.1, the Flutter frontend communicates with our Node.js Express 5 API over port 5000 using standard JSON REST endpoints. Riverpod handles unidirectional data flow on the device, while Express interacts with our MySQL database through a connection pool to optimize query throughput."*

---

#### Slide 5: Authentication & API Security Pipeline
* **Presenter:** Speaker 1
* **Visual Asset:** **`3.png`** *(Core Activity Flowchart)*
* **Slide Bullet Points:**
  * **Dual-Token JWT Architecture:**
    * **Access Token:** Short-lived (20 minutes), signed with `JWT_ACCESS_SECRET`, transmitted via `Authorization: Bearer <token>`.
    * **Refresh Token:** Long-lived (7 days), signed with `JWT_REFRESH_SECRET`, stored securely in device hardware Keystore.
  * **Password Hashing:** Passwords hashed with **bcrypt** (salt rounds: 10) prior to database insertion.
  * **Backend Route Protection:**
    ```javascript
    // requireAuth middleware in backend/src/middleware/auth.js
    const [[user]] = await pool.query(
      'SELECT id, role, is_banned FROM users WHERE id=?', [decoded.id]
    );
    if (!user || user.is_banned) return res.status(403).json({ error: 'Access denied' });
    req.user = { id: user.id, role: user.role };
    ```
  * **Client Auto-Refresh:** Flutter `ApiClient` intercepts HTTP 401 responses, silently requests a new access token via `/api/auth/refresh`, and transparently replays the original request.
* **Presenter Talking Points:**
  *"Security in Khet-Khamar is built on industry-standard JSON Web Tokens. Access tokens expire after 20 minutes to prevent unauthorized reuse, while refresh tokens are encrypted on the phone using Android Keystore. Our middleware strictly validates that the user exists and has not been banned before processing any database write."*

---

### SECTION 2: Home Feed, Profile & Notifications (Speaker 2)
**Speaker 2 Time Allocation:** ~4.5 to 5 Minutes (Slides 6 to 10)

---

#### Slide 6: Community Feed Architecture & Optimistic State
* **Presenter:** Speaker 2
* **Visual Asset:** **`7.png`** *(Community Feed Screenshot)*
* **Slide Bullet Points:**
  * **Feed Layout:** Material 3 card list with author avatar, district badge, post timestamp, and description.
  * **Natural Photo Aspect Ratio:** Supports 3:4 portrait and 4:3 landscape photos without forced square cropping or distorted stretched scaling.
  * **Optimistic UI Updates:** Likes update the UI instantly (bouncing heart and incremented count) before network roundtrip confirmation.
* **Technical Implementation:**
  * **File:** `mobile/lib/features/feed/providers/feed_provider.dart`
  * **State Logic:**
    ```dart
    // Riverpod StateNotifier optimistic update
    state = state.copyWith(
      posts: state.posts.map((p) => p.id == postId 
        ? p.copyWith(isLiked: !p.isLiked, likesCount: p.isLiked ? p.likesCount - 1 : p.likesCount + 1)
        : p).toList(),
    );
    ```
  * **Rollback Mechanism:** If the API returns an error, the local state reverts automatically and displays a subtle error banner.
* **Presenter Talking Points:**
  *"Moving to the social community module, Figure 7 shows the main feed. Because farmers post real photos of crops and livestock, we avoided rigid square image containers and built an adaptive layout that preserves original photo proportions. Furthermore, our Riverpod feed provider uses optimistic state mutation—meaning tapping the like heart updates the count immediately on screen, rolling back only if the network fails."*

---

#### Slide 7: Post Composer & Expert "Help Request" Pipeline
* **Presenter:** Speaker 2
* **Visual Asset:** **`8.png`** *(Post Composer with Help Request)*
* **Slide Bullet Points:**
  * **Composer Capabilities:** Multi-line text input, gallery image picker (`image_picker`), and multi-photo preview.
  * **"Help Request" Toggle:** Distinguishes normal farm updates from critical disease/pest questions.
  * **Automated Notification Dispatch:**
    * When `is_help_request == true`, the backend executes an asynchronous query finding all active users where `role = 'expert'`.
    * Inserts notification records into the `notifications` table for every qualified agronomist.
* **Technical Backend Logic:**
  * **Endpoint:** `POST /api/posts`
  * **SQL Query (`postRoutes.js`):**
    ```sql
    INSERT INTO notifications (user_id, type, source_id, message)
    SELECT id, 'help_request', ?, 'A farmer needs expert assistance on a crop issue.'
    FROM users WHERE role = 'expert' AND is_banned = FALSE;
    ```
* **Presenter Talking Points:**
  *"In Slide 7, we see the post composer. The key technical innovation here is the 'Help Request' switch. When toggled on, the Express server tags the post in the database and triggers an automated notification broadcast to all registered agricultural experts, ensuring that urgent crop diseases get immediate attention."*

---

#### Slide 8: User Profile & Role Upgrade State Machine
* **Presenter:** Speaker 2
* **Visual Asset:** **`13.png`** *(User Profile & Role Settings)*
* **Slide Bullet Points:**
  * **User Profile Hub:** Displays user name, district, active role badge, profile photo, and own post history.
  * **Avatar Upload Pipeline:**
    * Camera or gallery selection with client-side image downscaling to maximum 1024px to minimize data transmission.
    * Server validation: JPEG, PNG, or WebP format, maximum 5 MB.
    * Updates `users.profile_photo_url` in the database.
  * **Role Upgrade Request Lifecycle:**
    * Farmers tap *Request Seller Role* or *Request Expert Role* in Settings.
    * Client invokes `POST /api/users/me/role-request`.
    * UI shows persistent status: `Pending Review`, `Approved`, or `Rejected`.
* **Presenter Talking Points:**
  *"Figure 13 displays the user profile screen. Profile photos are downscaled on the device to 1024 pixels before upload to protect mobile data plans. Inside settings, users can initiate a role change. The screen reflects their audit status in real time and automatically unlocks marketplace selling permissions once approved by an administrator."*

---

#### Slide 9: In-App Notification Polling & Active-Route Suppression
* **Presenter:** Speaker 2
* **Visual Layout:** Sequence / Architecture Flow Box
* **Slide Bullet Points:**
  * **Foreground Polling Engine:** Background poller executes every 5 seconds while the mobile app is active; pauses immediately when backgrounded to conserve battery and memory.
  * **Shared Unread Counter:** Live badge on the top navigation bar reflecting unread notification count.
  * **Smart Route Suppression (Bug Fix):**
    * *Problem:* When user A was actively chatting with user B, the 5-second poller was showing duplicate banner alerts for messages user A was already reading.
    * *Solution:* We registered an `appRouteObserver` in Flutter. If the currently focused navigator route matches `ChatScreen(recipientId)`, notification banners for that active chat are suppressed.
* **Technical Implementation:**
  * **Provider:** `notificationsProvider` in `mobile/lib/features/community/providers/notifications_provider.dart`.
  * **Endpoint:** `GET /api/community/notifications` with `PUT /api/community/notifications/:id/read`.
* **Presenter Talking Points:**
  *"Our notification system runs a lightweight 5-second polling loop while the app is in the foreground. A key bug we discovered and resolved during phone testing was alert spam: if you were already inside a chat screen, the poller would trigger duplicate banners for messages on your screen. We resolved this by linking our route observer to the notification provider to silence alerts for the active conversation."*

---

#### Slide 10: Direct 1-on-1 Messaging & Inbox Architecture
* **Presenter:** Speaker 2
* **Visual Asset:** **`14.png`** *(Direct Messaging & Chat Screenshot)*
* **Slide Bullet Points:**
  * **Two Distinct Conversation Types:**
    1. *Personal Chats:* Permitted only between users who have accepted connection requests (`connections.status = 'accepted'`).
    2. *Marketplace Inquiry Chats:* Tied to a specific product listing via `messages.listing_id`, allowing buyers to inquire without a prior social connection.
  * **Chat Engine:**
    * 6-second polling loop inside active chat screens.
    * Chronological message rendering with bubble distinction (sender vs. receiver).
    * Automated `read_at` timestamp updates upon screen visibility.
* **Database Schema:**
  * Table `messages`: `(id, sender_id, receiver_id, listing_id, content, read_at, created_at)`.
* **Presenter Talking Points:**
  *"Figure 14 shows our direct messaging interface. To protect user privacy, personal chats require an accepted connection request. However, to keep commerce frictionless, we engineered a second messaging flow: listing-specific buyer-seller chats. A buyer can tap 'Message Seller' on any product to open a dedicated inquiry thread linked to that listing ID."*

---

### SECTION 3: Agricultural Marketplace & Community Groups (Speaker 3)
**Speaker 3 Time Allocation:** ~4.5 to 5 Minutes (Slides 11 to 15)

---

#### Slide 11: Agricultural Marketplace & Dynamic Query Engine
* **Presenter:** Speaker 3
* **Visual Asset:** **`9.png`** *(Marketplace Listings & Filters)*
* **Slide Bullet Points:**
  * **Zero-Commission Trading:** Free classifieds portal built for agricultural trade.
  * **5 Core Categories:** `crops`, `livestock`, `equipment`, `supplies`, `other`.
  * **Dynamic Filtering:** Multi-parameter search supporting keyword search, category selection, district filtering, and own-listing filtering.
* **Technical Query Construction (`marketplaceRoutes.js`):**
  ```sql
  SELECT l.*, u.name AS seller_name, u.phone AS seller_phone
  FROM listings l
  JOIN users u ON l.seller_id = u.id
  WHERE l.status = 'active'
    AND (? IS NULL OR l.category = ?)
    AND (? IS NULL OR l.district = ?)
    AND (? IS NULL OR l.title LIKE CONCAT('%', ?, '%'))
  ORDER BY l.created_at DESC LIMIT 20 OFFSET ?;
  ```
  * Database indexing: Composite index `idx_listings_status_created (status, created_at)` for fast sub-50ms query response.
* **Presenter Talking Points:**
  *"Moving to the commercial core of Khet-Khamar, Figure 9 shows our agricultural marketplace. Farmers can browse locally harvested crops, cattle, or farming tools. To enable instant filtering across Bangladesh's 64 districts and 5 product categories, our Express API constructs dynamic SQL queries backed by composite database indexes."*

---

#### Slide 12: Product Details, Direct Calling & Seller Reviews
* **Presenter:** Speaker 3
* **Visual Asset:** **`10.png`** *(Product Detail & Reviews)*
* **Slide Bullet Points:**
  * **Product Details Card:** Title, full harvest description, price in BDT, measurement unit (e.g., kg, mon, sack), and thana/upazila location.
  * **Direct "Call Seller" Action:** Native phone dialer integration (`tel:<seller_phone>`), matching the real-world communication preference of rural farmers.
  * **Seller Rating & Review System:**
    * 1 to 5 star rating with written feedback.
    * Database integrity: `chk_review_rating CHECK (rating BETWEEN 1 AND 5)`.
    * Unique constraint: `UNIQUE KEY uq_seller_reviewer (seller_id, reviewer_id)` guarantees one review per buyer, preventing vote manipulation.
    * Self-review prohibition: API blocks sellers from reviewing their own accounts.
* **Presenter Talking Points:**
  *"In Slide 12, we see the product details screen. While we provide in-app messaging, real-world farmer testing showed that farmers prefer calling directly. We added a one-tap dialer shortcut alongside seller ratings. To prevent rating manipulation, our MySQL schema enforces a unique constraint ensuring that each buyer can only rate a specific seller once."*

---

#### Slide 13: Selling Flow, Validation & Image Pipeline
* **Presenter:** Speaker 3
* **Visual Layout:** Process Workflow Box + Code Snippet
* **Slide Bullet Points:**
  * **Permission Gating:** Only accounts with `role === 'seller'` or `admin` can access the listing composer (`requireRole('seller', 'admin')`).
  * **Strict Data Validation:**
    * Price must be a strictly non-negative decimal (`price >= 0`).
    * Title, category, district, and thana are mandatory fields.
  * **Multipart Image Processing:**
    * Express handles image uploads via `multer` in `backend/src/middleware/upload.js`.
    * Validates MIME type (`image/jpeg`, `image/png`, `image/webp`).
    * Mobile app downscales original camera photos before dispatch, reducing payload size by ~85% (from ~6 MB to under 450 KB).
* **Presenter Talking Points:**
  *"Slide 13 details our selling pipeline. To eliminate fake listings and spam, ordinary users cannot list items until they are approved as sellers. The backend verifies permissions, checks for non-negative prices, and processes uploaded product images through Multer, enforcing strict MIME validation before saving to storage."*

---

#### Slide 14: Community Groups: Public vs. Private Isolation
* **Presenter:** Speaker 3
* **Visual Asset:** **`15.png`** *(Farming Groups Screenshot)*
* **Slide Bullet Points:**
  * **Interest-Based Farmer Collectives:** Farmers can form localized interest groups (e.g., *Bogura Potato Growers*, *Rajshahi Mango Cultivators*).
  * **Privacy Separation:**
    * **Public Groups:** Open discovery, open post viewing, and direct joining.
    * **Private Groups:** Group metadata is discoverable, but posts, discussions, and member lists are strictly locked behind accepted membership.
* **Backend Security Enforcement (`groupRoutes.js`):**
  ```sql
  -- Strict membership verification for private group content
  SELECT 1 FROM group_members 
  WHERE group_id = ? AND user_id = ? AND status = 'accepted';
  ```
  * Non-members attempting to query private group posts receive HTTP 403 Forbidden.
* **Presenter Talking Points:**
  *"Figure 15 shows our community groups module. Farmers can join collectives based on their crop type or district. We support both public and private groups. For private groups, our backend enforces strict subqueries: even if an attacker guesses the private group ID, all discussions and member lists are blocked unless their user ID has an accepted membership record."*

---

#### Slide 15: Group Moderation & Join Request Workflow
* **Presenter:** Speaker 3
* **Visual Layout:** State Transition Diagram
* **Slide Bullet Points:**
  * **Join Request Lifecycle:**
    1. Visitor taps *Request to Join* $\rightarrow$ Inserts record into `group_join_requests` with status `pending`.
    2. Group owner opens *Join Requests* panel on mobile.
    3. Owner taps *Approve* or *Reject*.
    4. Upon approval: record transfers to `group_members (group_id, user_id, role='member')`.
  * **Owner Moderation Controls:**
    * Group owners have administrative rights to delete offending group posts or remove disruptive members.
    * Protected API endpoint: `PUT /api/groups/:id/requests/:userId` verifies `owner_id === req.user.id` before executing state changes.
* **Presenter Talking Points:**
  *"In Slide 15, we show group moderation. Owners maintain full authority over their private groups. When a farmer requests access, the owner reviews their profile and approves or rejects the request. All moderation endpoints verify owner identity on the server side, ensuring that ordinary members cannot execute administrative actions."*

---

### SECTION 4: Weather, News, Admin, Testing & Conclusion (Speaker 4)
**Speaker 4 Time Allocation:** ~4.5 to 5 Minutes (Slides 16 to 20)

---

#### Slide 16: Localized Weather Engine (All 64 Districts)
* **Presenter:** Speaker 4
* **Visual Asset:** **`11.png`** *(Weather Forecast Screen)*
* **Slide Bullet Points:**
  * **Complete National Coverage:** Geocoded coordinate catalogue for all 8 administrative divisions and 64 district headquarters in Bangladesh.
  * **Comprehensive Meteorological Metrics:**
    * Current temperature, day/night condition artwork, high/low limits.
    * Relative humidity, precipitation amount (mm), and wind speed (km/h).
    * Horizontal 7-day forecast strip + interactive hourly charts (168 forecast data points).
  * **In-Memory Caching Architecture:**
    * To eliminate redundant external API requests and save mobile data, forecasts are cached in Node.js server memory for 10 minutes:
    ```javascript
    const weatherCache = new Map();
    // Cache key based on 4-decimal geocoordinates; TTL = 10 minutes
    if (cached && (Date.now() - cached.timestamp < 10 * 60 * 1000)) {
      return cached.data;
    }
    ```
* **Presenter Talking Points:**
  *"Moving to the weather subsystem in Figure 11, we integrated Open-Meteo's meteorological models for all 64 districts in Bangladesh. Farmers can view exact rainfall predictions in millimeters and wind speeds across 168 hourly data points. To protect performance and prevent API rate-limiting, our Express server implements an in-memory 10-minute cache that serves repeated requests in under 10 milliseconds."*

---

#### Slide 17: Agricultural News & Extension Resources
* **Presenter:** Speaker 4
* **Visual Asset:** **`12.png`** *(Agricultural News & Resources)*
* **Slide Bullet Points:**
  * **Verified Knowledge Hub:** Curated government extension advisories, seasonal planting calendars, and pest warnings.
  * **Information Categorization:** Clear database separation between real-time agricultural news and evergreen farming resources (`news_items` vs. `resources`).
  * **Community Propagation:**
    * Includes a native "Share to Feed" action.
    * Tapping share opens the community post composer with the verified advisory title, summary, and source URL pre-filled for rapid dissemination.
* **Presenter Talking Points:**
  *"Slide 17 demonstrates our News and Resources tab. Rather than relying on unverified rumors, this module delivers official pest alerts and seasonal cultivation guides. Farmers can tap 'Share to Feed' to instantly forward official warnings into the social feed for their fellow community members to see."*

---

#### Slide 18: Web Administration Portal
* **Presenter:** Speaker 4
* **Visual Asset:** **`16.png`** *(Web Administrator Dashboard)*
* **Slide Bullet Points:**
  * **Single-Page Browser Portal:** Served directly by Express from `backend/public/admin/` at `/admin/`.
  * **Core Administrative Capabilities:**
    * **User Management:** Live search, role inspection, and instant ban/unban toggling.
    * **Request Auditing:** Review pending Seller and Expert role applications with one-click *Approve* or *Reject*.
    * **Community Reports:** Triage user-submitted reports on inappropriate content or fraudulent profiles.
    * **News Publishing:** Post official agricultural advisories directly to the mobile app.
  * **Security:** Authenticates via `POST /api/auth/login`, enforces `user.role === 'admin'`, and handles automatic token refreshing.
* **Presenter Talking Points:**
  *"Figure 16 shows our web-based administrator dashboard. Hosted directly by our Express server, administrators can access this portal from any web browser. Admins review pending role applications, audit user reports, manage account suspensions, and publish official news items without needing direct database access."*

---

#### Slide 19: Testing Strategy, Bug Bash & Physical Demonstration
* **Presenter:** Speaker 4
* **Visual Asset:** **`17.png`** *(Physical Phone Multi-Device Demonstration)*
* **Slide Bullet Points:**
  * **Automated Backend Testing:** 32+ automated unit & integration tests using the native Node.js test runner (`node --test`), verifying auth, RBAC, marketplace CRUD, and migration integrity.
  * **Automated Mobile Testing:** 59+ Flutter tests (`flutter test`) verifying Riverpod state, session restoration, and form validations; zero static analysis warnings (`flutter analyze`).
  * **Physical Multi-Device Testing:** Tested across multiple physical Android smartphones connected over local Wi-Fi to the laptop server:
    * Account A created a post $\rightarrow$ Account B saw it after refresh and liked it $\rightarrow$ Account A received notification in under 5s.
    * Account B tapped "Message Seller" on Account A's crop $\rightarrow$ Dedicated thread opened seamlessly.
* **Release Metric:** Optimized release APK (`58 MB`), compiling cleanly for Android 7.0 (API 24) through Android 14.
* **Presenter Talking Points:**
  *"Figure 17 showcases our verification process. In addition to 32 automated backend tests and 59 Flutter unit tests, we conducted comprehensive physical phone testing across local Wi-Fi. We verified real-time interactions between multiple devices, confirming that like counts, messages, and role upgrades operate smoothly with 60 FPS performance on physical hardware."*

---

#### Slide 20: Conclusion, Project Impact & Future Roadmap
* **Presenter:** Speaker 4
* **Visual Layout:** Highlights Summary + Next Milestones
* **Slide Bullet Points:**
  * **Project Achievements:**
    * Successfully engineered an all-in-one digital agriculture platform tailored to smallholder farmers.
    * Eliminated intermediary commission fees through direct classifieds and phone connectivity.
    * Built an active expert advisory pipeline and delivered localized 64-district weather data.
  * **Future Roadmap Milestones:**
    * **FCM Push Notifications:** Background push delivery when the app is terminated.
    * **Mobile Financial Services (MFS):** Integration with bKash and Nagad for deposit protection on machinery rentals.
    * **On-Device AI Diagnosis:** TensorFlow Lite integration for instant leaf disease diagnosis using the smartphone camera.
    * **Bengali Voice Recognition:** Voice search for elderly or low-literacy farmers.
* **Presenter Talking Points:**
  *"In conclusion, Khet-Khamar demonstrates how everyday mobile technology can solve real economic and informational challenges for rural farmers. For our future roadmap, we plan to implement Firebase background push notifications, bKash escrow payments, and on-device AI leaf disease detection. Thank you, and we now welcome any questions from our respected instructor."*

---

## 3. Presenter Delivery Guidelines & Checklist

1. **Rehearsal Timing:** Aim for exactly **4 minutes per speaker**, leaving 3--4 minutes for the teacher's Q&A.
2. **Transition Cues:**
   * *Speaker 1 to Speaker 2:* *"Now, [Speaker 2 Name] will walk you through our Community Feed, Help Request alerts, and messaging pipeline."*
   * *Speaker 2 to Speaker 3:* *"Next, [Speaker 3 Name] will present our Agricultural Marketplace and Community Groups architecture."*
   * *Speaker 3 to Speaker 4:* *"Finally, [Speaker 4 Name] will cover our 64-district Weather engine, Admin portal, and test results."*
3. **Image Alignment:** Keep the assigned images in the same folder as your presentation. Each image number matches [`IMAGE_CATALOG.md`](IMAGE_CATALOG.md) perfectly.

