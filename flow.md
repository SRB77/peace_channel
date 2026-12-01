# Peace Channel — Application Architecture, Navigation Flow & Firebase Mapping

> **Reference:** Designed in strict adherence to [rules.md](./rules.md) (Feature-First Architecture, Offline Resilience, and Section 5 Icon/Asset Policy).  
> **Legacy Baseline Inspected:** Production Expo/React Native APK `peace.channel.nagaland` (`v1.3.0`, `versionCode 4`, Expo SDK `52.0.0`, `minSdk 24`, `targetSdk 34`) + 13 reference UI screenshots in `realappUI/`.

---

## 1. Platform & Backend Baseline

| Layer | Specification |
| :--- | :--- |
| **Firebase Project** | `peace-channel` (`peace-channel-nagaland`) |
| **Android Package** | `org.peacechannel.peace_channel` (replaces legacy `peace.channel.nagaland`) |
| **iOS Bundle ID** | `org.peacechannel.peaceChannel` |
| **Deep Link Schemes** | `peace-channel://`, `org.peacechannel.peace_channel://` |
| **Authentication** | Firebase Auth — **Email / Password** only |
| **Cloud Firestore** | Region `asia-south1` — 8 collections: `events`, `helpdesk`, `internships`, `partners`, `peace_education`, `researches`, `users`, `version` |
| **Cloud Storage** | Buckets/Prefixes: `datasets/`, `events/` |
| **Target Flutter Structure** | `lib/core/`, `lib/shared/`, `lib/features/<feature>/{models,services,controllers,views}/` |

---

## 2. System Architecture Diagram

```mermaid
flowchart TB
    subgraph Client["Flutter App (org.peacechannel.peace_channel)"]
        direction TB
        UI["Presentation Layer<br/>features/*/views/ & shared/widgets/"]
        CTRL["State & Controllers<br/>features/*/controllers/<br/>(Loading / Success / Empty / Error)"]
        REPO["Repositories & Services<br/>features/*/services/ & core/services/"]
        CACHE["Local Persistence & Offline Queue<br/>Firestore Offline Cache + Draft Storage"]
    end

    subgraph Firebase["Firebase Backend (peace-channel / asia-south1)"]
        AUTH["Firebase Auth<br/>Email & Password"]
        FS["Cloud Firestore (asia-south1)<br/>events, helpdesk, internships, partners,<br/>peace_education, researches, users, version"]
        ST["Firebase Storage<br/>datasets/ , events/"]
    end

    subgraph External["External Intents"]
        WEB["Web / Donate / Website URL"]
        SHARE["Native OS Share Sheet"]
        STORE["Play Store / App Store Update"]
    end

    UI --> CTRL
    CTRL --> REPO
    REPO <--> CACHE
    REPO <--> AUTH
    REPO <--> FS
    REPO <--> ST
    UI --> WEB
    UI --> SHARE
    UI --> STORE
```

---

## 3. End-to-End Navigation & User Flow

The app launches with a **Version & Auth Gate**, then routes authenticated users into a role-aware bottom-navigation shell:
- **4-Tab Shell (Member / Volunteer):** `Home` · `UN SDG` · `Volunteer` · `Profile`
- **5-Tab Shell (Coordinator / Animator):** Inserts center `Create Event` tab at index 2.

```mermaid
flowchart TD
    START([App Launch / Splash]) --> VER{Check Firestore<br/>version/android_user}
    VER -->|Force Update Required| UPD[Update Prompt Dialog<br/>Open Validated Store URL]
    VER -->|OK or Offline| AUTH{Firebase Auth<br/>Current User?}

    AUTH -->|Unauthenticated| ONB[Onboarding / Login / Register<br/>Email + Password]
    ONB -->|Sign In Success| PROF_SYNC[Fetch users/uid Profile & Role]
    AUTH -->|Authenticated| PROF_SYNC

    PROF_SYNC --> SHELL{Role-Aware Bottom Nav Shell}

    %% Top AppBar Actions
    SHELL -->|AppBar Bell| NOTIF[Notifications / Updates View]
    SHELL -->|AppBar Donate| DONATE[External Donate URL]

    %% Tab 1: Home
    SHELL -->|Tab 0: Home| HOME[Home Feed<br/>Events, Peace Education, Research]
    HOME -->|Tap Event| EVT_DETAIL[Event Detail & Media]

    %% Tab 2: UN SDG
    SHELL -->|Tab 1: UN SDG| SDG[UN SDG & Peace Channel<br/>5 SDG Tiles: 3, 4, 10, 13, 16]

    %% Tab 3 (5-tab only): Create Event
    SHELL -->|Tab 2: Create Event<br/>Coordinator Only| CE_GRID[Choose Event Type<br/>Search + 11-Category Grid]
    CE_GRID -->|Select Category| CE_FORM[Event Creation Form<br/>Upload Media -> Storage events/<br/>Write -> Firestore events]

    %% Tab 3/4: Volunteer
    SHELL -->|Tab 2/3: Volunteer| VOL[Volunteer & Internships Form<br/>Write -> Firestore internships]

    %% Tab 4/5: Profile Hub
    SHELL -->|Tab 3/4: Profile| PROF[Profile Hub<br/>Avatar, Name, Email, Phone]
    PROF -->|Edit Profile| EDIT_P[Edit Profile<br/>Gender, Name, Phone, Avatar<br/>Update users/uid]
    PROF -->|Our Partners| PART[Our Partners<br/>Partner Schools + NGO Accordion<br/>Read partners & datasets/]
    PROF -->|About Peace Channel| ABOUT[About Peace Channel<br/>Open Website External Link]
    PROF -->|Helpdesk / Support| HELP[Helpdesk<br/>Feedback / Suggestion 48h SLA<br/>Write -> Firestore helpdesk]
    PROF -->|Share the app| SHARE_ACT[Native OS Share Sheet]
    PROF -->|Logout| LOGOUT[FirebaseAuth.signOut -> Login]
```

---

## 4. Screen-by-Screen Mapping to Firestore & Storage

### Shared App Shell (All Main Tabs)
- **Top AppBar (`#1D7EC2`):** Peace Channel seal + stacked `PEACE CHANNEL` title (left); Notification icon button (`Icons.notifications_outlined`); Outlined `Donate` pill button (right).
- **Bottom Navigation (`#E6F0FA`):** Active item in `#1D7EC2` circular badge with white icon; inactive items in `#1D7EC2` outline.

| # | Screen & Reference (`realappUI/`) | Feature Module (`lib/features/`) | Firestore Collections | Storage Paths | Key Actions & Fields |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | **Version Gate & Auth** *(pre-shell)* | `auth/` & `version/` | `version` (`android_user`), `users` | — | Email/Password sign-in, load `users/{uid}`, check min version |
| 2 | **Home Feed** *(Tab 0)* | `home/` / `events/` | `events`, `peace_education`, `researches` | `events/` (images), `datasets/` (docs) | Paginated/filtered feed of events, peace education items, and research publications |
| 3 | **UN SDG & Peace Channel** *(Tab 1 — `handHeart1.jpeg`, `handHeart2.jpeg`)* | `sdg/` | *(Static / optional config)* | — | Hero banner (UN + Peace Channel) + 2-column grid of 5 SDG cards: **3** Good Health (`#4C9F38`), **4** Quality Education (`#C5192D`), **10** Reduced Inequalities (`#DD1367`), **13** Climate Action (`#3F7E44`), **16** Peace, Justice & Strong Institutions (`#00689D`) |
| 4 | **Create Event** *(Tab 2, 5-tab Coordinator — `createEvent1.jpeg`, `createEvent2.jpeg`)* | `events/` | `events`, `peace_education`, `researches` | `events/{eventId}/...` | Greeting (`Hey <FirstName>`) + avatar, `Search` bar, 3-column `Choose Event Type` grid (11 types: `Peace Club`, `Inter Faith Meet`, `Peer Mediation`, `Peace Retreat`, `Peace Knit`, `Women Peace Builders`, `Teachers For Peace`, `Peace Education`, `Peace Villages`, `Research & Publications`, `Success Story`) -> leads to category-specific submission form |
| 5 | **Volunteer & Internships** *(Tab 2/3 — `Volunter1.jpeg`, `Volunter2.jpeg`)* | `internships/` | `internships`, `users` (prefill) | — | Dropdown `Area of Interest *`, prefilled `Full Name *`, `Email *`, `Phone Number *`, multiline `Address *`, `Area of Competency *`, `Highest Qualification *`, `Duration (in Days) *`, CTA `Apply Internship` |
| 6 | **Profile Hub** *(Tab 3/4 — `profilesection.jpeg`)* | `profile/` | `users` | — | User card (avatar, name, email, light-blue phone pill) + 6-row menu: `Edit Profile`, `Our Partners`, `About Peace Channel`, `Helpdesk / Support`, `Share the app`, `Logout` |
| 7 | **Edit Profile** *(from Profile — `editprofile.jpeg`)* | `profile/` | `users` (`users/{uid}`) | *(Optional avatar prefix)* | Circular avatar picker, 2-button gender toggle (`Male` / `Female`), underline inputs for Name & Phone (`+91 \| ...`), `Save` button |
| 8 | **Our Partners** *(from Profile — `ourpartner1.jpeg`, `ourpartner2.jpeg`)* | `partners/` | `partners` | `datasets/` *(if partner school list PDF/CSV hosted)* | `List of our partner schools` card (`View Details` link) + numbered (`1`–`4`+) expandable NGO accordion showing bio, `Email`, and `Phone` |
| 9 | **About Peace Channel** *(from Profile — `about.jpeg`)* | `about/` | — | — | Blue brand banner, `Peace Channel Movement` mission text, outlined `Open Website` button (`url_launcher`) |
| 10 | **Helpdesk / Support** *(from Profile — `helpdeskf.jpeg`, `helpdesks.jpeg`)* | `helpdesk/` | `helpdesk`, `users` (prefill) | — | 2-pill toggle (`Feedback` / `Suggestion`), 48-hour SLA note, prefilled `Full Name`, `Phone Number`, `Message` textarea, `Submit` button |

### Color Palette Tokens (`core/theme/`)
- **Primary Blue:** `#1D7EC2`
- **Light Ice-Blue Tint:** `#E6F0FA`
- **Surface / Card:** `#FFFFFF`
- **Subtle Border:** `#E2E8F0`
- **Text Primary:** `#1A1A1A`
- **Text Muted:** `#4A5568`
- **Placeholder:** `#9CA3AF`

---

## 5. Known Breaking Points & Flutter Mitigations

### 5.1 Security & Backend Bugs (Critical)
1. **Plaintext `password` field in `users` collection:**
   - *Issue:* Legacy backend/app stored a plaintext `password` field inside Firestore `users` documents.
   - *Mitigation:* **NEVER** read, log, or write `password` to Firestore in Flutter. Use Firebase Auth (`EmailAuthProvider`) exclusively for credentials and store only safe profile fields (`uid`, `name`, `email`, `phone`, `gender`, `role`, `avatarUrl`, `updatedAt`) in `users/{uid}`.
2. **Wrong Play Store URL in `version/android_user`:**
   - *Issue:* The `version/android_user` Firestore document currently points to `nbse.nagaland.connect` instead of Peace Channel's package.
   - *Mitigation:* Fix the Firestore `version/android_user` URL to `org.peacechannel.peace_channel` (Play Store) and add a defensive package-ID check in Flutter's `VersionService` so mismatched store URLs are ignored or fallback safely.
3. **Open Firebase Storage Rules (`allow read, write: if true`):**
   - *Issue:* Both `datasets/` and `events/` currently allow unauthenticated public reads/writes.
   - *Mitigation (Backend Hardening Flag):* Restrict Storage rules to `request.auth != null` for writes, enforce file size/MIME limits (`image/*` for `events/`), and restrict `datasets/` writes to admin/backend only.

### 5.2 Offline Resilience (`rules.md` Section 4 — Nagaland & Northeast India)
- **Firestore Offline Persistence:** Enable `Settings(persistenceEnabled: true)` so previously fetched `events`, `partners`, `peace_education`, and `researches` remain readable offline.
- **Offline Form & Image Upload Guard:**
  - `internships`, `helpdesk`, and `edit_profile` text submissions can queue via Firestore's offline write cache, **but** `events` creation with image uploads (`Storage`) requires active connectivity for binary upload.
  - Detect connectivity before starting Storage uploads; if offline, preserve form inputs locally and show an actionable banner (`"No internet connection. Your draft is saved; retry when online."`) rather than hanging on a spinner.
- **Timeout & Retry:** Wrap Storage uploads and external URL launches with explicit timeouts and a retry CTA.

### 5.3 Mandatory UI States (`rules.md` Section 4)
Every screen and async controller must explicitly model **4 states**:
1. **Loading:** Skeletons or centered `CircularProgressIndicator` (disable duplicate submit taps during form submission).
2. **Success / Populated:** Cleanly rendered list/form/detail view.
3. **Empty:** Informative empty-state widget with icon + message (e.g., no events or no partners found) + refresh action.
4. **Error:** Actionable error message (network timeout, permission denied, validation failure) with a **Retry** button. Never leave a blank screen or frozen button.

### 5.4 Null-Safety & Data-Integrity Mitigations
- **Legacy Firestore Documents:** Existing documents created by the Expo app may have missing, `null`, or inconsistently typed fields (e.g., numeric vs. string phone numbers, missing `avatarUrl`, missing `role`). Every `fromFirestore` model factory must use null-safe defaults (`json['field'] as String? ?? ''`) and defensive type coercion.
- **UI Layout Fixes Observed in `realappUI/`:**
  - `createEvent2.jpeg`: `"Research & Publications"` wraps awkwardly in the 3-column grid — use `maxLines: 2`, `TextOverflow.ellipsis`, and balanced card padding.
  - Form Pre-fill: Prefill `Full Name`, `Email`, and `Phone Number` from `users/{uid}` in Volunteer & Helpdesk forms while still allowing user edits and running client-side validation (non-empty, valid email/10-digit phone, numeric duration > 0).

---

## 6. Icon & Asset Mapping Table (`rules.md` Section 5 Compliant)

> **Policy Check:** Per [rules.md Section 5](./rules.md#L46-L49), **zero icons may be cropped or traced from screenshots**. Standard UI icons map to Material Icons (built-in) or `hugeicons` (if approved). Custom illustrations, UN SDG tiles, and brand seals **must** be confirmed with the user after a web search before adding any SVG/image asset.

### 6.1 Standard UI & Navigation Icons

| UI Context | Screen(s) | Material Icon (`Icons.*`) | `hugeicons` Equivalent |
| :--- | :--- | :--- | :--- |
| Notifications Bell | AppBar | `Icons.notifications_outlined` | `HugeIcons.strokeRoundedNotification01` |
| Home Tab | Bottom Nav | `Icons.home_outlined` | `HugeIcons.strokeRoundedHome01` |
| UN SDG Tab | Bottom Nav | `Icons.volunteer_activism_outlined` | `HugeIcons.strokeRoundedCharity` |
| Create Event Tab | Bottom Nav (5-tab) | `Icons.add_circle_outline` | `HugeIcons.strokeRoundedAddCircle` |
| Volunteer Tab | Bottom Nav | `Icons.edit_document` | `HugeIcons.strokeRoundedNoteEdit` |
| Profile Tab / Edit Profile Row | Bottom Nav / Profile | `Icons.person_outline` | `HugeIcons.strokeRoundedUser` |
| Greeting Wave | Create Event | `Icons.waving_hand_outlined` | `HugeIcons.strokeRoundedWavingHand02` |
| Search Input | Create Event | `Icons.search` | `HugeIcons.strokeRoundedSearch01` |
| Dropdown Arrow | Volunteer | `Icons.keyboard_arrow_down` | `HugeIcons.strokeRoundedArrowDown01` |
| Accordion Expand | Our Partners | `Icons.keyboard_double_arrow_down` | `HugeIcons.strokeRoundedArrowDoubleDown` |
| Row Chevron | Profile Hub | `Icons.chevron_right` | `HugeIcons.strokeRoundedArrowRight01` |
| Our Partners Row | Profile Hub | `Icons.handshake_outlined` | `HugeIcons.strokeRoundedAgreement02` |
| Partner Schools Card | Our Partners | `Icons.school_outlined` | `HugeIcons.strokeRoundedSchool` |
| About Row | Profile Hub | `Icons.info_outline` | `HugeIcons.strokeRoundedInformationCircle` |
| Helpdesk Row | Profile Hub | `Icons.chat_bubble_outline` | `HugeIcons.strokeRoundedMessage01` |
| Share App Row | Profile Hub | `Icons.share_outlined` | `HugeIcons.strokeRoundedShare08` |
| Logout Row | Profile Hub | `Icons.logout` | `HugeIcons.strokeRoundedLogout01` |
| Gender: Male / Female | Edit Profile | `Icons.male` / `Icons.female` | `strokeRoundedMaleSymbol` / `strokeRoundedFemaleSymbol` |
| Partner Contact: Email / Phone | Our Partners | `Icons.mail_outline` / `Icons.phone_outlined` | `strokeRoundedMail01` / `strokeRoundedCall` |
| External Link Arrow | About | `Icons.north_east` | `HugeIcons.strokeRoundedArrowUpRight01` |

### 6.2 Illustrations, Brand Seals & UN SDG Graphics (Requires User Confirmation + Web Search)

In the legacy APK (`res/drawable-mdpi-v4/assets_*`), custom raster assets were bundled for branding, UN SDG cards (`sdg_03.jpg`, `sdg_04.jpg`, `sdg_10.jpg`, `sdg_13.jpg`, `sdg_16.jpg`), and the 11 event categories (`bird.png`, `books.png`, `meditation.png`, `religion.png`, `research.png`, `teamwork.png`, `training.png`, `un.png`, `village.png`, `women.png`, etc.).

Before adding any custom SVG/PNG/image files to `assets/` in the Flutter project:
1. **Brand Assets** (Peace Channel seal, About banner, Splash): Request official high-res assets from the user or confirm via web search.
2. **UN SDG Tiles (Goals 3, 4, 10, 13, 16):** Perform a web search for official UN SDG graphic guidelines/assets and confirm with the user before bundling.
3. **11 Event Category Cards:** Either map to clean vector icons from the approved icon package (zero extra assets) or confirm sourced SVGs with the user first.
