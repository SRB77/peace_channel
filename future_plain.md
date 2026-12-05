# Peace Channel — Future Optimization & Backlog Plan

> **Status:** Planned for a future optimization milestone (not implemented yet).

---

## 1. Home Feed Image Loading & Cursor Pagination Optimization

### Problem Observed
- Event card images in `HomePage` currently load via Flutter's built-in `Image.network` and show noticeable buffering on initial load and when scrolling.
- `FirestoreHomeRepository.fetchEvents()` currently fetches the entire `events` collection in one `get()` call without a `limit()`.

### Root Causes
1. **RAM-Only Image Caching:** `Image.network` caches decoded bitmaps only in memory (`ImageCache`). Evicted images and app restarts re-download full-resolution photos from Firebase Storage (`events/`).
2. **Full-Resolution Decoding:** Phone-uploaded photos in Firebase Storage are often 2–5 MB (3000–4000 px wide), whereas event cards render at ~`380×198 dp`. Decoding full-resolution bitmaps increases memory pressure and frame drops.
3. **Unpaginated Firestore Reads:** Fetching all `events` documents at once will slow down startup as the collection grows.

### Planned Solution (When Scheduled)
1. **Disk Caching + Memory Downsampling (`cached_network_image`):**
   - Add `cached_network_image` (requires approval per `rules.md` Section 2).
   - Cache downloaded event photos on disk for instant repeat loads.
   - Set `memCacheWidth` (e.g., `800`) to decode at card resolution instead of multi-megapixel camera size.
   - Use a subtle `#E6F0FA` placeholder + short `fadeInDuration` instead of per-card buffering spinners.
2. **Cursor-Based Pagination (`limit(10)` + `startAfterDocument`):**
   - Load the first 10 events on startup and fetch subsequent pages via `startAfterDocument(lastDoc)` when scrolling near the bottom (`ScrollController`).
   - **Legacy Data Consideration:** Existing `events.created_at` values are display strings (e.g., `"18th July, 2025"`) and some legacy documents may lack `created_at`. New events created in Flutter should also store a normalized `createdAtTimestamp` (`Timestamp`) so Firestore `orderBy` + `startAfterDocument` works chronologically without dropping legacy docs.
3. **Proactive Pre-caching & Upload Compression:**
   - Pre-warm upcoming 2–3 event images after each page fetch (`precacheImage`).
   - Compress newly uploaded event photos client-side (~150–300 KB) in the future **Create Event** feature before uploading to Firebase Storage.

---

## 2. Notifications / Circulars Firestore Integration

### Current State
- `PeaceAppBar` includes `notificationCount` badge support (hidden when `0`, badge shown when `> 0`).
- Tapping the notification bell opens `CircularsPage` (`lib/features/notifications/views/circulars_page.dart`) inside the Home tab navigator, showing the `"Circulars"` header, `"Search"` bar, and `AppAssets.emptyState` (`empty.gif`) empty state.

### Planned Solution (When Scheduled)
1. **Firestore Collection & Model (`features/notifications/`):**
   - Connect `CircularsRepository` to the target Firestore collection (`circulars` / `notifications`) with offline cache fallback (`Source.serverAndCache` -> `Source.cache`).
   - Support fields such as `title`, `description`, `attachmentUrl` (PDF/image/link), `created_at`, and `isRead` / per-user last-seen timestamp.
2. **Unread Badge Count (`PeaceAppBar`):**
   - Compute unread count dynamically from the loaded circulars/notifications stream or user's `lastSeenCircularAt` timestamp and pass it into `AppShell` -> `PeaceAppBar(notificationCount: ...)`.
3. **Populated Circulars List (`CircularsPage`):**
   - Render searchable circular cards matching Peace Channel's `#FFFFFF` / `#E2E8F0` / `#1D7EC2` design tokens, with tap-to-view details or attachment preview.
