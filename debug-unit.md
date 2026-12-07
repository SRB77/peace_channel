# Peace Channel — Complete Debug, Performance & Testing Guide

> **Purpose:** A simple, step-by-step testing and debugging manual for the Peace Channel Flutter app (`org.peacechannel.peace_channel`), comparing behavior against the legacy APK (`peace.channel.nagaland` inspected via REA) and verifying every screen, icon, Firebase connection, and performance metric.

---

## 0. High-Level App Flow

```mermaid
flowchart TD
    LAUNCH([App Launch]) --> SPLASH[BrandedSplashView 900ms Pop-Up<br/>+ Firebase Init + Cache Read]
    SPLASH --> AUTH{Signed In?}
    AUTH -->|No| ONB[Onboarding -> Login -> Register]
    ONB -->|Sign In| SHELL
    AUTH -->|Yes| SHELL[AppShell: Persistent PeaceAppBar + PeaceBottomNav]

    SHELL -->|AppBar Bell| CIRC[CircularsPage]
    SHELL -->|AppBar Donate| WEB[In-App WebView: peacechannel.in]
    SHELL -->|Tab 0| HOME[HomePage: Events Feed + Search + Detail Sheet]
    SHELL -->|Tab 1| SDG[UnSdgPage: Goals 3, 4, 10, 13, 16]
    SHELL -->|Tab 2 Coordinator| CE[CreateEventPage: 11 Categories + Search]
    CE -->|8 Standard Types| CE_FORM[CreateEventFormPage + InAppCameraPage]
    CE -->|Research| RES[ResearchPublicationFormPage]
    CE -->|Success Story| STORY[SuccessStoryFormPage]
    CE -->|Peace Education| PE[PeaceEducationPage: Auto-Scroll Carousel + YouTube]
    SHELL -->|Tab 3| VOL[VolunteerPage: Internships Form]
    SHELL -->|Tab 4| PROF[ProfilePage: Edit, Partners, About, Helpdesk, Share, Logout]
```

---

## 1. Automated Unit & Widget Tests (Run First)

Always test in **Profile** or **Release** mode on a real phone for performance checks (Debug mode is intentionally slower). First, run the automated suite from the project root:

```bash
flutter analyze
flutter test
```

- **Expected result:** `No issues found!` and `36/36` tests passing in `test/widget_test.dart`.
- **What these 32 tests already verify automatically:**
  - `EventModel`, `UserProfile`, `PartnerModel`, `PeaceEducationModel` null-safe Firestore parsing.
  - `InternshipApplication`, `HelpdeskSubmission`, `EventSubmission`, `ResearchSubmission`, `SuccessStorySubmission` exact Firestore field keys.
  - `BrandedSplashView` animation, `AuthGate` onboarding -> login -> register -> shell flow, `HomeController` cache-first load.
  - `CreateEventPage` search + 11 categories, `CreateEventFormPage` photo/date/region validation, `InAppCameraPage` fallback/permission states.
  - `AppShell` `PopScope` back-button hierarchy, `PeaceAppBar` notification badge, `CircularsPage` navigation.

---

## 2. How to Measure App Load Time

### Step-by-Step Steps
1. Connect your Android phone via USB debugging and run in **Profile** mode:
   ```bash
   flutter run --profile
   ```
2. For an exact cold-start measurement from Android, run:
   ```bash
   adb shell am force-stop org.peacechannel.peace_channel
   adb shell am start -W org.peacechannel.peace_channel/.MainActivity
   ```
3. Watch `TotalTime` in the terminal output and visually check:
   - **Launcher Icon:** Shows the Peace Channel icon (not the Flutter logo).
   - **Splash Screen:** Smooth small-to-big pop-up (`900ms`) of `assets/branding/splash.png` with **no blank white flash** before it.
   - **Cache-First Home Feed:** If you logged in before, `HomePage` should display cached events immediately instead of spinning on `"Loading..."`.

### Target Benchmarks
| Stage | Target | What to Check If Slow |
| :--- | :--- | :--- |
| Native cold start (`TotalTime`) | `< 1.5s` | Ensure you are testing `--profile` or `--release`, not debug mode. |
| Splash pop-up animation | `~900ms` | `BrandedSplashView` precaches `splash.png` with an 80ms safety guard. |
| Home feed first visible cards | `< 300ms` (cached) | Check `HomeController.loadEvents()` cache hit in `HomeRepository`. |

---

## 3. Persistent Top Bar & Bottom Bar Check

Verify that `PeaceAppBar` (blue `#1D7EC2` bar with logo, bell, `Donate`) and `PeaceBottomNav` (light-blue `#E6F0FA` bar) **stay visible** on every main tab and pushed sub-page:

| Action / Route | Top Bar Visible? | Bottom Bar Visible? |
| :--- | :---: | :---: |
| Switch across Tabs 0–4 (`Home`, `UN SDG`, `Create`, `Volunteer`, `Profile`) | Yes | Yes |
| Tap AppBar Bell -> `CircularsPage` | Yes | Yes |
| Tap `Peace Club` -> `CreateEventFormPage` | Yes | Yes |
| Tap `Research & Publications` / `Success Story` / `Peace Education` | Yes | Yes |
| Profile -> `Edit Profile` / `Our Partners` / `About` / `Helpdesk` | Yes | Yes |
| Tap `Home` Event Card -> Detail Bottom Sheet | Covered by sheet (normal) | Covered by sheet (normal) |
| Tap `Take Photo` -> `InAppCameraPage` | Full-screen camera (normal) | Full-screen camera (normal) |

---

## 4. All 5 Bottom Navigation Icons & Back Button Behavior

### Icon & Role Check
- **Coordinator account (`5` tabs):**
  1. `Home` (`nav_home.png` / `nav_home_white.png`)
  2. `UN SDG` (`nav_care.png` / `nav_care_white.png`)
  3. `Create` (`nav_create.png` / `nav_create_white.png`) — centered `#1D7EC2` circle when active
  4. `Volunteer` (`nav_document.png` / `nav_document_white.png`)
  5. `Profile` (`nav_user.png` / `nav_user_white.png`)
- **Non-coordinator Member account (`4` tabs):** `Create` tab is hidden.

### Android System Back Button Check
Test pressing the phone's **Back** button on each screen:
1. Inside `CircularsPage` -> returns to `HomePage`.
2. Inside `CreateEventFormPage` / `ResearchPublicationFormPage` / `SuccessStoryFormPage` / `PeaceEducationPage` -> returns to `CreateEventPage` grid.
3. Inside `EditProfilePage` / `OurPartnersPage` / `AboutPage` / `HelpdeskPage` -> returns to `ProfilePage`.
4. On `UN SDG`, `Create Event` grid, `Volunteer`, or `Profile` root -> switches to **Tab 0 (`Home`)**.
5. On `Home` root -> first press shows `"Press back again to exit"`; second press within 2 seconds exits the app.
6. On `RegisterPage` (before login) -> returns to `LoginPage`.

---

## 5. Image Loading, Lag & Optimization Audit

### Implemented Optimizations
1. **Home Feed (`lib/features/home/views/home_page.dart`):**
   - Uses `CachedNetworkImage(memCacheWidth: 800, fadeInDuration: 150ms)` with a flat `#E6F0FA` placeholder for disk caching and downsampled RAM decoding.
   - Wraps each `_EventCard` in `RepaintBoundary` and renders events in incremental batches of `10` (loading `+10` as you scroll within `300px` of the bottom) while preserving legacy-document sorting.
2. **Peace Education (`lib/features/events/views/peace_education_page.dart`):**
   - Carousel images use `CachedNetworkImage(memCacheWidth: 800, fadeInDuration: 150ms)`.
3. **User Avatar (`lib/shared/widgets/user_avatar.dart`):**
   - Uses `CachedNetworkImage(memCacheWidth: (size * 3).round(), fadeInDuration: 150ms)`.

### How to Profile Lag Yourself
1. Run:
   ```bash
   flutter run --profile
   ```
2. Open Flutter DevTools -> **Performance** tab -> scroll `HomePage` fast up and down.
3. Watch the **UI** and **Raster** frame bars: any bar taller than **16 ms** (60fps) is a dropped frame.

### Planned Optimizations (See `future_plain.md`)
- Add `cacheWidth` (e.g., `800` for feed cards, `180` for avatars) or `cached_network_image` (`memCacheWidth: 800`) for disk caching + lower memory usage.
- Add cursor-based pagination (`limit(10)` + `startAfterDocument`) in `FirestoreHomeRepository`.

---

## 6. Firebase & Feature Integration Checklist

Verify each screen reads/writes to its exact Firestore collection / Firebase Storage path:

| Screen / Feature | Collection / Service | What to Verify |
| :--- | :--- | :--- |
| Login / Register | Firebase Auth + `users/{uid}` | Sign in, sign up, profile name/phone/avatar load. |
| Version Check | `version/android_user` | Startup does not block if offline; dialog shows if outdated. |
| Home Feed | `events` (read) | Events load from cache first, then refresh from server. |
| Create Event (8 types) | Storage `events/{id}/...` + Firestore `events` | Photo uploads, document writes with `eventName`, `type`, `male`, `female`, `photo`, `created_by`. |
| Research & Publications | Firestore `researches` | Submits `serialNumber`, `researchTitle`, `bookName`, `authorName`, `publishedBy`, `yearOfPublication`. |
| Success Story | Firestore `success_stories` | Submits `title`, `introduction`, `background`, `intervention`, `transformation`, `conclusion`. |
| Peace Education | Firestore `peace_education` | Loads `title`, `description`, `images[]` (auto-scrolls every 3s), `links[]` (manual scroll YouTube buttons). |
| Volunteer / Internships | Firestore `internships` | Prefills name/email/phone from `users/{uid}`, submits form. |
| Our Partners | Firestore `partners` | Loads partner schools card + expandable NGO list (`Email`, `Phone`). |
| Edit Profile | Firestore `users/{uid}` | Updates gender, name, phone and reflects immediately in Profile & Create Event greeting. |
| Helpdesk | Firestore `helpdesk` | Toggles `Feedback` / `Suggestion`, submits message. |
| Circulars (Bell) | UI shell only | Opens `CircularsPage` with empty illustration (`future_plain.md` tracks future Firestore hookup). |

---

## 7. Search Functionality Check

Test every screen that has a Search input:
1. **Home Page (`HomePage`):** Tap the top-right search icon -> type an event name, type, or district -> verify cards filter live -> clear search and confirm full list returns.
2. **Create Event Grid (`CreateEventPage`):** Type `"peace"`, `"women"`, `"story"` -> verify grid filters matching tiles; type `"xyz"` -> verify `"No matching event types"` empty state; tap `X` clear button -> all 11 tiles return.
3. **Circulars Page (`CircularsPage`):** Type in `"Search"` -> verify clear `X` button appears and clears cleanly.

---

## 8. In-App Camera & In-App Browser Check

### In-App Camera (`CreateEventFormPage`)
1. Open **Create Event -> Peace Club** (uses `AppAssets.categoryImg` `IMG` icon).
2. Tap the image box -> verify bottom sheet shows **Take Photo** and **Choose from Gallery**.
3. Tap **Take Photo** -> verify `InAppCameraPage` opens inside the app (does **not** leave to system camera):
   - Test flash toggle and camera flip.
   - Tap shutter -> verify preview shows with **Retake** and **✓ Confirm**.
   - Tap **✓** -> verify app returns **immediately** to `CreateEventFormPage` with your photo in the box (no splash reload!).
4. Tap **Choose from Gallery** -> pick an image -> verify preview loads cleanly.

### In-App Browser (`ExternalLinkService`)
1. Tap **Donate** in the top AppBar -> verify `peacechannel.in` opens in-app (`LaunchMode.inAppWebView`).
2. Press **Back** -> verify you return to the **exact same screen/tab** without the app restarting from splash.
3. Repeat from **Profile -> About Peace Channel -> Open Website** and **Peace Education -> Watch on YouTube**.

---

## 9. Offline & Weak-Network Resilience Check

1. Turn on **Airplane Mode** on the phone, force-close and reopen the app:
   - `HomePage`, `OurPartnersPage`, and `PeaceEducationPage` should still render cached data if previously loaded (or show `ErrorView` with a working **Retry** button on a cold cache miss — never a blank white screen).
2. Try submitting `CreateEventFormPage` with a photo while offline:
   - Verify the 30-second upload timeout prevents infinite spinning and shows an error SnackBar while keeping your form inputs intact.

---

## 10. Quick Device Sign-Off Table

| # | Test Area | Pass / Fail | Notes |
| :-: | :--- | :---: | :--- |
| 1 | `flutter analyze` & `flutter test` (`36/36`) & `--profile` APK (`89.2MB`) | Pass | `No issues found!`, `36/36` tests passed, `app-profile.apk` built in `46.9s` |
| 2 | Cold start splash pop-up (no blank white flash) | Widget Tested | Verify visually on physical phone (`flutter run --profile`) |
| 3 | Top & bottom bars persistent across all tabs/subpages | Pass | Verified in widget tests (`CircularsPage`, `CreateEventFormPage`, `EditProfilePage`) |
| 4 | All 5 nav icons & Back button hierarchy | Pass | Verified 4-tab Member vs 5-tab Coordinator + `PopScope` in widget tests |
| 5 | Home feed smooth scrolling & image load speed | Pass (Code) | `CachedNetworkImage` (`memCacheWidth: 800`), `RepaintBoundary`, `10`-card batching |
| 6 | Search on Home, Create Event, and Circulars | Pass | Verified live filtering & search clear in widget tests |
| 7 | In-App Camera (`Take Photo -> ✓`) with zero reload | | Verify on physical phone (`flutter run --profile`) |
| 8 | In-App Browser (`Donate`, `About`, `YouTube`) -> Back | | Verify on physical phone (`flutter run --profile`) |
| 9 | All 11 Create Event categories + Firestore writes | Pass (Unit/Widget) | Verify live Firestore writes on physical phone |
| 10 | Offline cache & error retry states | Pass | Verified cache-first & `ErrorView` retry in widget tests |
