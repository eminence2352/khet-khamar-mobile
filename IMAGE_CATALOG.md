# Khet-Khamar: Report Image and Diagram Catalog

**Course:** CSE 4104 -- Software Development Project -- II  
**Project:** Khet-Khamar Mobile Application & Web Admin  
**Associated LaTeX Report:** [`report.tex`](report.tex)  
**Last Updated:** 2026-11-07  

---

## 1. Quick Summary Table

All images must be saved in the same directory as `report.tex` with the exact filenames listed below.

| File Name | Type | Report Section | Figure Reference | Caption / Description | Status |
|---|---|---|---|---|:---:|
| **`1.png`** | AI Diagram | Section 4.1 | Figure 4.1 | System Architecture Diagram | `[ ]` |
| **`2.png`** | AI Diagram | Section 4.2 | Figure 4.2 | System Use Case Diagram | `[ ]` |
| **`3.png`** | AI Diagram | Section 4.3 | Figure 4.3 | Core Activity Flowchart | `[ ]` |
| **`4.png`** | AI Diagram | Section 4.4 | Figure 4.4 | Entity-Relationship (ER) Diagram | `[ ]` |
| **`5.png`** | AI Diagram | Section 4.5 | Figure 4.5 | UI Design Wireframes & Screen Layouts | `[ ]` |
| **`6.png`** | Screenshot | Section 5.4 | Figure 5.1(a) | Login and Server Setup Screen | `[ ]` |
| **`7.png`** | Screenshot | Section 5.4 | Figure 5.1(b) | Community Feed Screen | `[ ]` |
| **`8.png`** | Screenshot | Section 5.4 | Figure 5.2(a) | Post Composer (Help Request Toggle) | `[ ]` |
| **`9.png`** | Screenshot | Section 5.4 | Figure 5.2(b) | Marketplace Listings and Filters | `[ ]` |
| **`10.png`** | Screenshot | Section 5.4 | Figure 5.3(a) | Product Detail and Seller Rating | `[ ]` |
| **`11.png`** | Screenshot | Section 5.4 | Figure 5.3(b) | Weather Forecast and Hourly Metrics | `[ ]` |
| **`12.png`** | Screenshot | Section 5.4 | Figure 5.4(a) | Agricultural News and Resources | `[ ]` |
| **`13.png`** | Screenshot | Section 5.4 | Figure 5.4(b) | User Profile and Role Settings | `[ ]` |
| **`14.png`** | Screenshot | Section 5.4 | Figure 5.5(a) | Direct Messaging and Inbox | `[ ]` |
| **`15.png`** | Screenshot | Section 5.4 | Figure 5.5(b) | Farming Groups and Privacy | `[ ]` |
| **`16.png`** | Screenshot | Section 5.4 | Figure 5.6 | Web Administrator Dashboard | `[ ]` |
| **`17.png`** | Photo / Test | Section 7.1 | Figure 7.1 | Physical Phone Demonstration | `[ ]` |

---

## 2. Part 1: AI Diagrams (`1.png` -- `5.png`)

You can generate these diagrams using an AI image generator (like ChatGPT Plus / DALL-E, Midjourney, or Ideogram) using the provided prompts. 

Alternatively, you can copy the **Mermaid code** provided for each diagram and paste it directly into [mermaid.live](https://mermaid.live) to download crisp, high-resolution PNGs instantly.

---

### `1.png` -- System Architecture Diagram
* **Report Section:** 4.1 Architecture Diagram
* **Recommended Aspect Ratio:** 16:9 Landscape (e.g. 1200 x 675 px)
* **AI Image Generator Prompt:**
  > *"A high-resolution software architecture diagram for a full-stack mobile platform named Khet-Khamar on a clean white background. Three primary tiers arranged horizontally with clear directional arrows: Left container labeled 'Client Tier (Flutter Mobile App)' with sub-modules 'Riverpod State Management', 'Secure Token Storage', 'HTTP Client Service'. Center container labeled 'Application Server (Node.js & Express 5)' with 'JWT Auth Middleware', 'Role Verification', 'Multer Upload Engine', 'Weather Cache'. Right container labeled 'Data Tier (MySQL Relational DB)' with tables 'Users', 'Posts', 'Marketplace', 'Messages'. An external cloud icon above connecting to the server labeled 'Open-Meteo Weather API'. Professional tech illustration, clean modern lines, soft blue and gray tones, crisp readable English labels, no clutter."*

* **Instant Mermaid Code (paste into [mermaid.live](https://mermaid.live)):**
```mermaid
flowchart LR
    subgraph Client["Flutter Mobile App"]
        direction TB
        UI["UI Screens & Widgets"]
        RP["Riverpod State Providers"]
        AC["ApiClient (Auto-refresh JWT)"]
        UI --> RP --> AC
    end

    subgraph Server["Express.js API (Port 5000)"]
        direction TB
        MW["Auth & Role Middleware"]
        RT["Modular Route Controllers"]
        WC["10-min Weather Cache"]
        UP["Image Upload Handler"]
        MW --> RT
    end

    subgraph Storage["Database & Cloud"]
        DB[("MySQL Database")]
        FS[("backend/uploads/")]
        OM["Open-Meteo External API"]
    end

    AC -- "HTTP / REST over Wi-Fi" --> MW
    RT --> DB
    RT --> FS
    WC -- "Live Forecast Query" --> OM
```

---

### `2.png` -- System Use Case Diagram
* **Report Section:** 4.2 Use Case Diagram
* **Recommended Aspect Ratio:** 16:9 Landscape (e.g. 1200 x 700 px)
* **AI Image Generator Prompt:**
  > *"A formal UML Use Case Diagram for an agricultural mobile application named Khet-Khamar. Draw a central rectangular boundary titled 'Khet-Khamar System'. Inside the boundary show rounded oval use cases: 'Register / Sign In', 'Browse Feed & Like/Comment', 'Publish Post with Photos', 'Flag Help Request', 'Browse Marketplace & Filter', 'Create Product Listing', 'Message Seller / Buyer', 'Check District Weather', 'Join Farming Group', 'Approve Role Requests', 'Moderate Content & Ban Users'. Show 4 stick-figure actors outside: 'General Farmer' on top left, 'Agricultural Seller' on middle left, 'Agricultural Expert' on bottom left, and 'System Administrator' on the right. Connect each actor to their respective use cases with clean association lines. Professional white background, high contrast, clean vector style."*

* **Instant Mermaid Code (paste into [mermaid.live](https://mermaid.live)):**
```mermaid
flowchart LR
    Farmer(("Farmer"))
    Seller(("Seller"))
    Expert(("Expert"))
    Admin(("Administrator"))

    subgraph System["Khet-Khamar System Boundary"]
        UC1(["Browse Feed, Like & Comment"])
        UC2(["Create Post & Photos"])
        UC3(["Flag Post as Help Request"])
        UC4(["Browse Marketplace & Filter"])
        UC5(["Create & Manage Listings"])
        UC6(["Direct Chat & Inquiries"])
        UC7(["View 64-District Weather"])
        UC8(["Respond to Help Alerts"])
        UC9(["Approve Roles & Review Reports"])
        UC10(["Publish Official News"])
    end

    Farmer --> UC1
    Farmer --> UC2
    Farmer --> UC3
    Farmer --> UC4
    Farmer --> UC6
    Farmer --> UC7

    Seller --> UC4
    Seller --> UC5
    Seller --> UC6

    Expert --> UC1
    Expert --> UC8

    Admin --> UC9
    Admin --> UC10
```

---

### `3.png` -- Core Activity Flowchart
* **Report Section:** 4.3 Activity Diagram / Flowchart
* **Recommended Aspect Ratio:** 16:9 Landscape or 4:3 (e.g. 1200 x 750 px)
* **AI Image Generator Prompt:**
  > *"A UML activity flowchart illustrating two core workflows in a mobile app: Workflow 1: 'Publishing a Farming Help Request' (Start -> Tap Composer -> Enter Text & Attach Crop Photo -> Toggle 'Help Request' Switch -> Submit -> Backend validates -> Save to Database -> Trigger In-App Notification to Verified Experts -> Display highlighted post in feed -> End). Workflow 2: 'Marketplace Listing Creation' (Start -> Tap Sell -> Check Seller Role -> Role active? -> If no: Show apply button; If yes: Fill title, price in BDT, district -> Upload Photo -> Save listing -> Publish to marketplace -> End). Clean flowchart symbols, rounded process boxes, diamond decisions, clear arrows, minimalist blue theme, white background."*

* **Instant Mermaid Code (paste into [mermaid.live](https://mermaid.live)):**
```mermaid
flowchart TD
    Start([User Opens App]) --> Decision{What action to take?}

    Decision -- "Create Post" --> Comp[Open Post Composer]
    Comp --> PostInput[Enter text & select crop photo]
    PostInput --> HelpCheck{Toggle 'Help Request'?}
    HelpCheck -- "Yes" --> MarkHelp[Set help_request flag = true]
    HelpCheck -- "No" --> GeneralPost[Normal community update]
    MarkHelp --> SendPost[Submit Post to API]
    GeneralPost --> SendPost
    SendPost --> NotifyExperts[Server notifies verified experts]
    NotifyExperts --> FeedDisplay([Post appears in Community Feed])

    Decision -- "Sell Crop / Equipment" --> CheckSeller{Is user approved seller?}
    CheckSeller -- "No" --> ApplyRole[Redirect to Settings to apply]
    CheckSeller -- "Yes" --> FillListing[Enter title, price BDT, unit & district]
    FillListing --> UploadProductPic[Attach product image]
    UploadProductPic --> SaveListing[Submit to /api/marketplace]
    SaveListing --> MarketDisplay([Listing appears on Marketplace])
```

---

### `4.png` -- Database Entity-Relationship (ER) Diagram
* **Report Section:** 4.4 Database Design
* **Recommended Aspect Ratio:** 16:9 Landscape (e.g. 1300 x 750 px)
* **AI Image Generator Prompt:**
  > *"A technical Entity-Relationship (ER) diagram for a MySQL relational database named Khet-Khamar. Show 8 rectangular entity tables with headers and attribute lists: 
  1) 'users' (id PK, name, email, phone, role, district, created_at)
  2) 'role_change_requests' (id PK, user_id FK, requested_role, status)
  3) 'posts' (id PK, user_id FK, content, is_help_request, created_at)
  4) 'post_images' (id PK, post_id FK, filename, display_order)
  5) 'comments' (id PK, post_id FK, user_id FK, parent_comment_id FK, content)
  6) 'marketplace_listings' (id PK, seller_id FK, title, category, price, district)
  7) 'messages' (id PK, sender_id FK, receiver_id FK, listing_id FK, content)
  8) 'notifications' (id PK, user_id FK, type, read_at).
  Show clear crow's foot one-to-many relationship lines connecting the primary keys to foreign keys. White background, blue headers, crisp fonts, engineering blueprint style."*

* **Instant Mermaid Code (paste into [mermaid.live](https://mermaid.live)):**
```mermaid
erDiagram
    users ||--o{ role_change_requests : submits
    users ||--o{ posts : creates
    users ||--o{ comments : writes
    users ||--o{ post_likes : likes
    users ||--o{ marketplace_listings : sells
    users ||--o{ marketplace_reviews : reviews
    users ||--o{ messages : sends
    users ||--o{ notifications : receives

    posts ||--o{ post_images : contains
    posts ||--o{ comments : receives
    posts ||--o{ post_likes : has

    comments ||--o{ comments : replies_to

    marketplace_listings ||--o{ messages : relates_to

    users {
        int id PK
        string name
        string email
        string phone
        string role
        string district
    }
    posts {
        int id PK
        int user_id FK
        text content
        boolean is_help_request
        datetime created_at
    }
    marketplace_listings {
        int id PK
        int seller_id FK
        string title
        decimal price
        string category
        string district
    }
    messages {
        int id PK
        int sender_id FK
        int receiver_id FK
        int listing_id FK
        text content
    }
```

---

### `5.png` -- UI Design Wireframes and Screen Layouts
* **Report Section:** 4.5 UI Design
* **Recommended Aspect Ratio:** 16:9 Landscape (e.g. 1200 x 600 px)
* **AI Image Generator Prompt:**
  > *"A clean set of mobile UI wireframe mockups displayed side-by-side on a light gray background. Three smartphone wireframes: 
  Left frame: 'Community Feed Screen' with top search bar, Discover icon, post cards with author avatar, text, photo, like/comment buttons, and floating 4-tab bottom navigation bar. 
  Center frame: 'Marketplace Screen' with category pill filters (Crops, Livestock, Equipment), search bar, and 2-column product card grid showing image placeholder, title, price in BDT, and district badge. 
  Right frame: 'Weather Screen' with division/district dropdown selector, big temperature display, condition icon, horizontal 7-day forecast cards, and hourly precipitation chart. 
  Clean line art, minimal gray wireframe aesthetic, neat annotations."*

---

## 3. Part 2: App Screenshots (`6.png` -- `16.png`)

Take these screenshots directly from your physical Android phone (or Android Studio emulator) running `artifacts/khet-khamar-1.2.2-lan-live.apk`.

### `6.png` -- Login and Server Setup
* **Screen / Location:** Auth / Login screen, or tap **Server connection** on login.
* **What to capture:**
  - The login fields (Email or Phone number, Password).
  - The "Server connection" configuration screen showing `http://192.168.0.128:5000/api` (or your active laptop IP).
  - The "Sign In" and "Create Account" buttons.

### `7.png` -- Community Feed
* **Screen / Location:** The main **Feed** tab.
* **What to capture:**
  - The top bar with **Discover** (person-plus), notification bell, and Messages icon.
  - The "Share with your community..." composer box.
  - Several posted updates in the feed with author names, district, crop photos, and like/comment buttons.

### `8.png` -- Post Composer (Help Request)
* **Screen / Location:** Tap "Share with your community..." to open the composer.
* **What to capture:**
  - Text input area with a sample farming question (e.g., *"Why are my tomato leaves turning yellow?"*).
  - The **Help Request** toggle turned ON.
  - Attached sample crop picture preview before posting.

### `9.png` -- Marketplace Listings and Filters
* **Screen / Location:** The **Market** tab.
* **What to capture:**
  - Search bar and the filter button.
  - Category tags (Crops, Livestock, Equipment, Supplies).
  - Product cards showing crop photos, title, price formatted in **BDT** (e.g. `৳ 1,200 / Mon`), and district badge.

### `10.png` -- Product Detail and Seller Rating
* **Screen / Location:** Tap any product card in the marketplace.
* **What to capture:**
  - Full product picture and title.
  - Seller information, district/thana, and description.
  - The visible seller contact phone number and the **Message seller** button.
  - The 1 to 5 star rating summary and review comments at the bottom.

### `11.png` -- Weather Forecast and Hourly Metrics
* **Screen / Location:** The **Weather** tab.
* **What to capture:**
  - The **Division** and **City / district** dropdown selectors (e.g. Dhaka -> Dhaka or Rajshahi -> Bogura).
  - Current temperature in °C and weather condition artwork.
  - High/low temperatures, humidity, and rainfall amount.
  - The 7-day forecast strip and the hourly temperature/precipitation chart.

### `12.png` -- Agricultural News and Resources
* **Screen / Location:** Weather tab -> switch to **News & resources** sub-tab.
* **What to capture:**
  - Official advisory cards (e.g., pest prevention tips, seasonal sowing guides).
  - Title, summary, source name, and the "Share to feed" button.

### `13.png` -- User Profile and Role Settings
* **Screen / Location:** The **Profile** tab and **Settings**.
* **What to capture:**
  - User name, district badge, circular profile avatar (or initials).
  - Menu links: Edit Profile, Saved Posts, Messages, Groups.
  - Settings screen showing current role (`basic`, `seller`, or `expert`) and the **Request seller/expert role** button with status.

### `14.png` -- Direct Messaging and Inbox
* **Screen / Location:** Tap Messages from the top bar or Profile.
* **What to capture:**
  - The conversations list showing active chats.
  - A chat conversation between two users with back-and-forth messages (or a marketplace listing inquiry thread).

### `15.png` -- Farming Groups and Privacy
* **Screen / Location:** Profile -> **Groups**.
* **What to capture:**
  - Group list showing public and private groups.
  - A group detail view with group title, description, member count, and "Request to join" or discussion posts.

### `16.png` -- Web Administrator Dashboard
* **Screen / Location:** Laptop web browser at `http://localhost:5000/admin/`.
* **What to capture:**
  - The clean web admin panel.
  - User management table with ban/unban buttons.
  - Pending role change requests (seller/expert approval buttons).
  - Content moderation / reports review panel.

---

## 4. Part 3: Live Output Demonstration (`17.png`)

### `17.png` -- Physical Phone Demonstration
* **Report Section:** 7.1 Final Working Output
* **How to capture:**
  - Take a photo with a separate phone or camera showing:
    1. Your physical Android phone running the Khet-Khamar app.
    2. The laptop in the background running the Express server terminal and XAMPP MySQL.
  - Alternatively, put two phone screenshots side-by-side showing:
    - Phone A sending a message or post.
    - Phone B instantly receiving the in-app notification badge.

---

## 5. Image Format & Upload Tips

1. **Format:** Use `.png` format. Keep the exact lowercase names: `1.png`, `2.png`, `3.png`, ... `17.png`.
2. **Resolution:**
   - **Diagrams (`1.png` -- `5.png`, `16.png`, `17.png`):** Minimum `1200 x 675` px (Landscape).
   - **Screenshots (`6.png` -- `15.png`):** Standard phone portrait resolution (e.g., `1080 x 2400` px or `720 x 1600` px).
3. **Location:** Place all 17 files in the root folder alongside `report.tex`.
4. **Instant Overleaf / LaTeX Compilation:** 
   Placeholder image files have already been generated in your workspace, so `report.tex` compiles immediately with zero missing-file errors! Simply replace each file as you finish creating or capturing the actual images.

