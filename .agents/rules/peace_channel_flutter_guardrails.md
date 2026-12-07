---
description: Project-specific Flutter guardrails for Peace Channel (Android process retention, nested navigation, asset reuse, and image caching).
---

# Peace Channel Flutter Guardrails

1. **Keep Camera & Web Links Inside the App Process on Android:**
   - Aggressive OEMs (e.g., Transsion XOS) kill backgrounded activities within ~1.5s when external apps take foreground.
   - Use `InAppCameraPage` (`package:camera`, `ResolutionPreset.medium`) for camera capture instead of `ImageSource.camera`, and `await EventDraftService.saveDraft(...)` before `ImageSource.gallery` picks.
   - Open `http`/`https` links via `ExternalLinkService` using `LaunchMode.inAppWebView` (with `LaunchMode.externalApplication` fallback) so returning via Back never restarts the app.

2. **Nested Navigator Back Handling, `Material` Ancestors & Root Modals:**
   - Every tab in `AppShell` that pushes sub-pages uses a dedicated nested `Navigator` coordinated by `PopScope(canPop: false)` (pop active nested stack -> switch to Tab 0 `Home` -> 2-second double-back exit).
   - Pushed sub-pages inside nested `Navigator`s must have a `Material` ancestor (not just `ColoredBox`) so `InkWell` and `TextFormField` never throw `No Material widget found`.
   - Call `showModalBottomSheet(..., useRootNavigator: true)` from nested tab pages so sheets cover `PeaceAppBar` and `PeaceBottomNav` and dismiss on scrim tap.

3. **Reuse Exact Bundled Assets (`AppAssets`):**
   - Never substitute generic Material icons where a Peace Channel asset exists in `AppAssets` (e.g., `AppAssets.categoryImg` for image-picker placeholders, `AppAssets.youtube` for YouTube buttons, `AppAssets.emptyState` for empty Circulars).

4. **Network Image Caching & Feed Batching:**
   - Use `CachedNetworkImage` with `AppImageCache.instance` (`maxWidthDiskCache: 800`, `memCacheWidth: 800` or `size * 3` for avatars) and `RepaintBoundary` around feed cards; paginate Firestore queries (`limit(10)` + `startAfterDocument`) and batch initial rendering (`5` cards + `AppImageCache.precacheUrls`).

5. **Verification:**
   - Run `flutter analyze` and `flutter test` after changes; for lazy `SliverGrid` / `CustomScrollView` tiles in widget tests, call `tester.scrollUntilVisible(...)` before tapping.
