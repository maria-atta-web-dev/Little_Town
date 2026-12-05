# Project Recovery Audit — My Little Town: Pixel Days

**Audit Date:** 2026-12-02  
**Workspace:** `d:\Little_Town - Copy` (Git branch `master`, base commit `a2cfd20`)  
**Target Device:** Infinix Hot 11S (`Infinix X6812`), Android 11 (API 30), `arm64-v8a`, ~3.67 GiB RAM (`MemTotal: 3847592 kB`), Physical display `1080 × 2460` at `480 dpi` (`devicePixelRatio = 3.0`, Flutter logical size **`360 × 820` dp**).  
**Toolchain:** Flutter `3.47.9` (stable, Impeller OpenGLES backend), Dart `3.13.7`, Flame `1.38.2`.

---

## Executive Summary

**Verdict: Repairable without a full rewrite — requires a targeted, phased repair of broken core wiring, UI layout, camera/rendering pipeline, and gameplay loops (approx. 5–7 focused days).**

The project compiles and contains well-structured domain models (`ItemRegistry`, `CropRegistry`, `EconomyFeatureImpl`, `ShopFeatureImpl`, `InventoryFeatureImpl`, `QuestFeatureImpl`, `CraftingFeatureImpl`, `CookingFeatureImpl`, `PlayerSave`), which are backed by passing unit tests. However, **the game is currently broken at runtime and unplayable as a coherent game** for four fundamental reasons:

1. **Core subsystems are disconnected or silently stubbed in `GameScreen` / `GameWorld`**: Saves are never loaded into or saved from `GameWorld`, `GameClock` is never instantiated (time is frozen at Day 1, 06:00), energy is hardcoded (`_energy = 100`), Firebase is never initialized, and `OnboardingScreen` / `FishingFeature` / `AudioManager` are never wired in.
2. **Every continuous simulation timer truncates `dt` with `.toInt()`**: At 60 FPS (`dt ≈ 0.0167s`), `FarmPlotComponent.advanceGrowth`, `AnimalsFeatureImpl.updateCare`, `WeatherFeatureImpl.advance`, and `SeasonFeatureImpl.advance` all execute `(dt * ...).toInt()`, which evaluates to `0` every frame — crops never grow, animals never hunger/produce, and weather/seasons never change.
3. **Touch input, collision, and camera math break basic movement and farming**: `VirtualJoystick` clamps negative X/Y to `0` (impossible to walk left or up) and never calls `setState`; `PathComponent`, `BridgeComponent`, and all 24 `FarmPlotComponent`s are registered as solid collision boxes; `GameScreen._onInteract()` only calls `harvestAt()`; and `DefaultCameraController` is never attached to `MyLittleTownGame` and mutates `viewport.position` instead of `viewfinder.position`.
4. **UI overflow, debug-mode crashes, and runtime type errors on `360 × 820` dp**: Opening Settings crashed at runtime (`PersistedSettingsFeature` duplicated in two files — **fixed during audit**), `GameScreen` lacked a `Material`/`Scaffold` ancestor for `IconButton` in debug mode (**fixed during audit**), `GameHUD` bottom controls require ~476 dp on a 360 dp screen (~116 px overflow), `CraftingScreen`/`CookingScreen` place full-width `ElevatedButton`s inside `ListTile.trailing`, and `InventoryScreen`/`ShopScreen` render white text on a `#F6F3EA` light background.

---

## Baseline & Post-Audit Verification Results

### Initial Audit Run (Before Safe Audit Fixes)
- **`flutter analyze`**: **43 issues** including **16 compile errors** (`lib/presentation/screens/onboarding_screen.dart:33` `Icons.home_farm` undefined; `test/widget/start_menu_screen_test.dart:2` broken `import 'package:flutter_test/flutter_test';` missing `.dart`).
- **`flutter test`**: `149` passed, `1` failed to compile (`test/widget/start_menu_screen_test.dart`).
- **Pre-existing uncommitted git state**: 25 files modified in working tree (`56 insertions, 85 deletions`, lint/import cleanups) — preserved intact.

### Live Measurements on Infinix X6812 (Profile Mode)
Built and installed `build/app/outputs/flutter-apk/app-profile.apk` (`30.6 MB`, Gradle `827.3 s`, install `47.2 s`).  
*Note on measurement scope:* Wireless ADB (`adb-076703322A002096-XdALFc._adb-tls-connect._tcp`) disconnected at 19:44 during testing before a multi-second Dart VM Timeline (`getVMTimeline`) capture could be pulled from `GameScreen`. All figures below are directly observed from the device before disconnection; no FPS/CPU/RAM values are estimated or invented.

- **Device Display & Memory Environment:**
  - Physical size: `1080 × 2460` | Physical density: `480 dpi` (`devicePixelRatio = 3.0`) → Logical screen size: **`360 × 820` dp**
  - Device RAM: `MemTotal: 3,847,592 kB` (~3.67 GiB), `MemAvailable: 1,035,120 kB` (~1.01 GiB free during idle)
  - Rendering backend: `Impeller rendering backend (OpenGLES)`
- **Start Menu (`StartMenuScreen`, Profile APK, pid `28954`):**
  - Total PSS: **`147,139 KB` (~143.7 MB)** | Total RSS: `224,325 KB` | SwapPSS: `209 KB`
  - Breakdown: Native Heap `27,896 KB` (alloc `33,800 KB`), Java Heap `10,532 KB`, Code `65,312 KB`, Graphics (`EGL mtrack`) `11,637 KB`, Private Other `24,268 KB`, System `6,534 KB`
  - `dumpsys gfxinfo` (Android HWUI host layer): `1` host frame rendered (`125 ms`, startup transition)
- **Earlier Debug APK (`pid 26816`) Memory Snapshot (for comparison):**
  - Total PSS: **`254,386 KB` (~248.4 MB)** | Total RSS: `291,429 KB` | SwapPSS: **`32,542 KB`** | Graphics (`EGL mtrack`): `9,997 KB`
  - Debug build footprint is ~107 MB higher PSS and triggers 32.5 MB of swap pressure on this 4 GB RAM device.
- **Live Runtime Exception Captured on Device (`task-113` logcat, pid `28954`):**
  - `I/flutter (28954): type 'Null' is not a subtype of type 'PersistedSettingsFeature' in type cast` at `ServiceLocator.singleton` (`lib/core/services/service_locator.dart:18`) called from `_GameScreenState._settings` (`lib/presentation/screens/game_screen.dart:81`) → `_onSettings` (`game_screen.dart:327`), followed by `Another exception was thrown: Instance of 'ErrorSummary'`.
- **Visual Screenshots Captured on Device:**
  - `StartMenuScreen`: Clean centered layout, readable buttons (`New Game`, `Continue Game`, `Settings`, `Credits`).
  - `InventoryScreen`: Captured live; `"Select an item to view details"` (`Colors.white70`) and item labels (`Colors.white`) sit on light cream/translucent grey (`#F6F3EA` + `black 0.1–0.3`), resulting in very poor legibility.

### Verification After Safe Audit Fixes
- **`flutter analyze`**: **0 errors**, **27 issues** (warnings/info only, `13.5 s`).
- **`flutter test`**: **`151 / 151` tests pass** (`147` unit tests + `4` widget tests, `45 s`), including `test/widget/start_menu_screen_test.dart` (confirming the widget test failure was a missing `.dart` suffix in the import, not a Flutter SDK defect).

---

## 1. Critical Errors

| ID | Issue | Location | Root Cause | Status |
|----|-------|----------|------------|--------|
| **C1** | Duplicate `PersistedSettingsFeature` type causes runtime crash | `lib/features/settings/settings.dart:49`, `lib/features/settings/settings_impl.dart:211`, `lib/main.dart:10` | `PersistedSettingsFeature` was declared twice in two libraries; `main.dart` registered `settings_impl.PersistedSettingsFeature` while screens looked up `settings.PersistedSettingsFeature`, causing `ServiceLocator.singleton<PersistedSettingsFeature>()` to throw `type 'Null' is not a subtype of type 'PersistedSettingsFeature'`. | **FIXED during audit** |
| **C2** | `GameScreen` missing `Material` / `Scaffold` ancestor | `lib/presentation/screens/game_screen.dart:383` | `GameScreen.build()` returned a raw `Stack`, failing `debugCheckHasMaterial(context)` on 7 `IconButton`s inside `GameHUD`/`ActionButtons` in debug mode. | **FIXED during audit** |
| **C3** | `Hive.initFlutter()` not awaited on startup | `lib/main.dart:24` | `Hive.initFlutter()` ran unawaited before `runApp`, racing with `SplashScreen._boot()` calling `Hive.openBox('player_save')`. | **FIXED during audit** |
| **C4** | Compile error in `OnboardingScreen` | `lib/presentation/screens/onboarding_screen.dart:33` | Referenced non-existent `Icons.home_farm`. Masked earlier because nothing imported `onboarding_screen.dart`. | **FIXED during audit** |
| **C5** | Compile error in `start_menu_screen_test.dart` | `test/widget/start_menu_screen_test.dart:2` | Missing `.dart` in `import 'package:flutter_test/flutter_test';`. | **FIXED during audit** |
| **C6** | `VirtualJoystick` blocks UP and LEFT movement | `lib/presentation/screens/widgets/virtual_joystick.dart:32` | `_knobOffset.clampScalar(0, _maxKnobOffset)` clamps negative X and Y to `0.0`. Only down-right movement is possible; `setState` is never called so knob UI stays frozen; `GameScreen._onDirectionChanged` only applies one `1/60s` step per drag event instead of continuous velocity in `update(dt)`. | **Open** |
| **C7** | `dt.toInt()` truncation freezes all timed gameplay | `lib/features/farming/farm_plot.dart:157`, `lib/features/animals/animals_impl.dart:216-217`, `lib/features/weather/weather.dart:126`, `lib/features/seasons/seasons.dart:137` | `dt` at 60 FPS is `~0.0167`. `(dt * rate).toInt()` and `dt.toInt()` evaluate to `0` every frame. Crops never grow, animals never hunger/produce, weather and seasons never advance. | **Open** |
| **C8** | `GameTime` is frozen (`GameClock` unused) | `lib/game/world/game_world.dart:31,46` | `GameWorld` holds an immutable `const GameTime(day: 1, secondsOfDay: 21600)` and never instantiates or advances `GameClock`. Time stays at Day 1 `06:00` forever; NPC schedules never progress. | **Open** |
| **C9** | Save & Load completely disconnected from gameplay | `lib/presentation/screens/game_screen.dart`, `lib/presentation/screens/start_menu_screen.dart:67-112`, `lib/game/world/game_world.dart` | `StartMenuScreen` "New Game" does not reset the save, "Continue Game" does not load it, and `GameScreen`/`GameWorld` never read from or write to `PlayerSaveRepository`. All progress is lost when closing `GameScreen`. | **Open** |

---

## 2. Runtime Crash Causes

| ID | Crash Cause | Location | Trigger | Severity |
|----|-------------|----------|---------|----------|
| **R1** | `ServiceLocator` Null cast on Settings | `lib/features/settings/settings_impl.dart:211` vs `settings.dart:49` | Tapping Settings on `StartMenuScreen` or `GameScreen` threw `type 'Null' is not a subtype of type 'PersistedSettingsFeature'`. | **FIXED** (Critical) |
| **R2** | `No Material widget found` for `IconButton` | `lib/presentation/screens/game_screen.dart:383`, `game_hud.dart:282,335`, `action_buttons.dart:71` | Entering `GameScreen` in debug mode (`flutter run` / `app-debug.apk`). | **FIXED** (Critical) |
| **R3** | Infinite-width `ElevatedButton` in `ListTile.trailing` | `lib/app/app_theme.dart:32`, `crafting_screen.dart:108`, `cooking_screen.dart:114` | `AppTheme` sets `elevatedButtonTheme` `minimumSize: Size.fromHeight(48)` (`width = double.infinity`). When any recipe is unlocked and craftable/cookable, placing `ElevatedButton` in `ListTile.trailing` triggers `BoxConstraints forces an infinite width` layout failure. | **Critical** |
| **R4** | `StateError` in `InventoryScreen` selection | `lib/presentation/screens/inventory_screen/inventory_screen.dart:105-110` | `slots.firstWhere(..., orElse: () => throw StateError('not found'))` throws an uncaught `StateError` if `_selectedItemId` references an item removed from `_filteredSlots` (e.g., after inventory mutation). | **High** |
| **R5** | Unchecked `FirebaseAuth.instance` / unguarded `fromJson` casts | `lib/core/services/firebase_service.dart:39`, `weather.dart:200`, `seasons.dart:177`, `quest_data.dart:81,190,239` | Accessing `FirebaseService.instance.currentUser` when Firebase has not been initialized throws `core/no-app`. `WeatherFeatureImpl.fromJson`, `SeasonFeatureImpl.fromJson`, and `QuestState.fromJson` perform unchecked `as int` / `values[index]` casts that throw on malformed/null save JSON. | **Medium** |
| **R6** | `BuildContext` across async gap | `lib/presentation/screens/onboarding_screen.dart:87-88` | Uses `Navigator.of(context)` after `await _settings.save()` without `if (!mounted) return;`. | **Low** |

---

## 3. Performance Bottlenecks

Note: Because wireless ADB dropped before multi-second Flame `GameScreen` VM timeline sampling completed, per-frame Flame UI/Raster durations are **not** fabricated here; the bottlenecks below are verified by static inspection of the active render/update paths and device memory profiles.

1. **Per-frame `Paint`, `Path`, `Rect`, and `RRect` allocations inside `render()` (High):**
   - `WorldRenderer.render` (`lib/game/rendering/world_renderer.dart:28-37`) allocates 2 `ui.Paint` objects and 2 `ui.Rect`s every frame.
   - `EnvironmentManager` spawns ~28 `WorldObject`s (`FarmhouseComponent`, `BarnComponent`, 6 `VillagerHouseComponent`s, `GeneralStoreComponent`, 7 `TreeComponent`s, 3 `BushComponent`s, 10 `PathComponent`s, `WaterComponent`, `BridgeComponent`, `NoticeBoardComponent`, 2 `ParkBenchComponent`s, `CommunityGardenComponent`), plus 24 `FarmPlotComponent`s, 6 `NPCComponent`s, 6 `AnimalComponent`s, and `PlayerComponent` = **~65 `render()` calls per frame**.
   - Every single one creates fresh `ui.Paint()` objects (and `WaterComponent` creates 3 `ui.Path`s with ~25 `lineTo` segments each per frame; `Farmhouse`/`Barn`/`Store`/6 houses allocate `ui.Path` roofs every frame). At 60 FPS that is **~3,900+ short-lived native/Dart graphics object allocations per second**, causing avoidable GC churn on a 4 GB RAM device.
2. **Per-frame collection copies and immutable `copyWith` allocations in `update(dt)` (High):**
   - `AnimalsFeatureImpl.updateCare(dt)` (`lib/features/animals/animals_impl.dart:244`) allocates a new `AnimalState` via `copyWith` for all 6 animals on **every frame** (360 allocations/sec), even though `seconds.toInt()` is 0!
   - `FarmingSystem.advanceGrowth(dt)` (`lib/features/farming/farming_system.dart:204-208`) allocates a new `Map<String, CropData>` from `cropRegistry.allCrops` (which itself allocates `List.unmodifiable`) **every frame** (`60 maps + 60 lists/sec`), only to iterate all 24 plots every frame.
   - `NpcFeatureImpl.updateSchedules(secondsOfDay)` (`lib/features/npc/npc_impl.dart:140`) creates `Vector2` diffs every frame for every NPC.
3. **No camera culling / no static background caching (Medium):**
   - Every `WorldObject`, `FarmPlotComponent`, `NPCComponent`, and `AnimalComponent` renders unconditionally regardless of whether it is inside the `360 × 820` dp viewport.
   - Static buildings, paths, trees, bushes, and ground tiles are redrawn procedurally from primitives every frame instead of being baked once into a `ui.Picture` / cached `Image` or `SpriteBatch`.
4. **Heavy `Stack` + `GameHUD` rebuilds when state updates are wired (Medium):**
   - Currently `GameScreen` under-rebuilds (never updates clock/coins), but once wired, calling `setState` on `GameScreen` will rebuild the entire `GameWidget` + `GameHUD` tree unless HUD subtrees (`ValueListenableBuilder`) are isolated from `GameWidget`.
5. **Debug APK memory overhead on 4 GB RAM (Medium):**
   - Observed `app-debug.apk` PSS was `254.4 MB` with `32.5 MB` swapped out (`SwapPSS`), vs `147.1 MB` (`0.2 MB` SwapPSS) in `--profile`. Testing or playing with the debug build on Infinix X6812 (`~1.01 GiB` available RAM) increases GC frequency and background memory pressure.

---

## 4. Graphics Problems

1. **Broken camera attachment & wrong coordinate mutation (`lib/game/camera/camera_controller.dart:26-83`, `lib/game/my_little_town_game.dart:13-24`):**
   - `DefaultCameraController` creates a private `CameraComponent()` that is **never passed to `MyLittleTownGame` or added to the component tree**.
   - `DefaultCameraController.update` modifies `camera.viewport.position` (the screen-space viewport widget offset!) instead of `camera.viewfinder.position` (the world-space camera look-at position).
   - Result: `FlameGame`'s default camera stays fixed at world `(0, 0)` with zoom `1.0` and top-left anchor. On the `360 × 820` dp logical screen, the entire town (`x = 500..880`, including General Store, 6 villager houses, Notice Board, Park Benches, Community Garden, Pond, and Bridge) is **off-screen to the right** and unreachable visually.
2. **`WorldRenderer` draws side-scrolling sky/ground under a top-down world (`lib/game/rendering/world_renderer.dart:20-38`):**
   - Draws sky blue (`#8FCDE8`) over the top 85% of `canvasSize` and a green strip in the bottom 15%. Because the world uses top-down coordinates (`y = 50..648`), buildings, plots, NPCs, and the player float in mid-air over blue sky.
   - Also uses `game.canvasSize` in screen coordinates inside `World` without accounting for camera transform or world bounds (`900 × 700`).
3. **Microscopic entity scale & broken proportions (`player_model.dart:24`, `player_component.dart:86-88`, `animal_component.dart:123`):**
   - `PlayerConfig.pixelSize = 3.0`, `hitbox = 16 × 16` logical px; `AnimalComponent` draws at `size = 3.0`, making a chicken `4.8 × 3.6` logical px (`~14 × 11` physical px on a `1080 × 2460` display — barely 1 mm wide!) compared to a `160 × 140` farmhouse.
   - Camera zoom is `1.0` instead of scaling proportionally for a `360 dp` mobile viewport (e.g., `2.0x–2.5x` pixel-art zoom or properly sized `32–48 dp` world tiles).
4. **Overlapping & duplicated world geometry (`lib/features/farming/environment.dart:555-708`):**
   - `initializeTown()` calls `_addPaths()` a second time (line 662), duplicating farm path components.
   - Tom's house `(80, 390, 80, 60)` overlaps Tree `(120, 400, 50, 70)`.
   - `FarmPlotGrid` `(60..316, 480..648)` overlaps default animal spawn points at `(220, 560)`, `(260, 560)`, `(300, 490)`.
   - `BridgeComponent` `(500, 440, 100, 20)` overlaps `WaterComponent` `(500, 400, 100, 60)` and Tom/Leo's house `(460, 440, 80, 60)`.
   - `GeneralStoreComponent` `(500, 200, 100, 60)` and `NoticeBoardComponent` `(600, 200, 20, 30)` touch/overlap `VillagerHouseComponent` / paths.
5. **No pixel-art sprite assets (`assets/` directory does not exist):**
   - `pubspec.yaml` declares no assets, `assets/` folder is absent, and all visuals are basic geometric shapes (`drawRect`, `drawCircle`, `drawOval`, `drawPath`). `docs/VISUAL_STYLE_GUIDE.md` depth sorting by `y` (`priority = position.y.toInt()`) is also unimplemented, so entities can walk behind/through each other in arbitrary insertion order.

---

## 5. UI Problems

1. **`GameHUD` bottom bar overflows horizontally on `1080 × 2460` (`360 × 820` dp) (`lib/presentation/screens/widgets/game_hud.dart:127-156`):**
   - Bottom `Row` requires: `32` (outer padding) + `96` (`VirtualJoystick`) + `244` (`ActionButtons`: 4×52 + 3×12) + `8` + `~96` (Quests, Craft, Cook icon buttons) = **`~476 dp`** minimum width on a **`360 dp`** screen → **`~116 px` horizontal RenderFlex overflow** and cramped/unusable touch targets.
2. **Low-contrast / unreadable text in `InventoryScreen` and `ShopScreen`:**
   - Verified in live device screenshot (`screen_game.png`): `AppTheme.light` uses `#F6F3EA` cream background, while `InventoryScreen` (`inventory_screen.dart:283,327,366,388`) and `ShopScreen` (`shop_screen.dart:173,184,317,326,343`) hardcode `Colors.white` and `Colors.white70` text over translucent `Colors.black.withValues(alpha: 0.1–0.3)` containers.
3. **`SettingsScreen` is stateless and never saves (`lib/presentation/screens/settings_screen.dart:10-193`):**
   - `SettingsScreen` extends `StatelessWidget`; dragging volume sliders or toggling Mute/Vibration mutates `SettingsFeatureImpl` fields in memory without calling `setState` (UI sliders/switches snap back/never move) and without calling `settings.save()` (changes lost on restart).
   - `_buildVolumeSlider` places a `SizedBox(width: 200, child: Slider(...))` in `ListTile.trailing`, leaving `< 100 dp` for icon + title + subtitle on a `360 dp` screen.
4. **Broken farming controls in `GameHUD` & `GameScreen` (`game_hud.dart:222-227`, `game_screen.dart:133`):**
   - `_onSeedsPressed()` checks `if (selectedTool.type == ToolType.seeds && selectedTool.seedItemId != null)` — since the default tool is `ToolType.none` (or Hoe), tapping "Seeds" does **nothing**; there is no seed picker UI to choose between Turnip/Carrot/Tomato/Potato/Strawberry seeds.
   - `GameScreen._onInteract()` hardcodes `_farming.harvestAt(worldPos)` and never invokes `tillAt`, `plantAt`, or `waterAt` for the selected tool.
5. **HUD never updates dynamically:**
   - `_energy` is `final int _energy = 100;` (`game_screen.dart:47`).
   - Clock, day, coins, and seed counts only refresh accidentally when `_setFeedback()` calls `setState()`.
6. **Navigation & Missing Entry Points:**
   - `OnboardingScreen` is never navigated to from `SplashScreen` or `StartMenuScreen`.
   - `AppRouter` defines `/inventory`, `/shop`, `/quests`, `/crafting`, `/cooking` routes that are unused (`Navigator.push(MaterialPageRoute(...))` is used instead).

---

## 6. Firebase and Database Problems

1. **Firebase completely uninitialized at runtime (`lib/core/services/firebase_service.dart`):**
   - `FirebaseService.instance.initialize()` is never called anywhere in `lib/`.
   - `google-services.json` and `lib/firebase_options.dart` are absent (expected until user configures Firebase).
   - **Docs mismatch**: `docs/FIREBASE_SETUP_GUIDE.md:109-110` states the `google-services` Gradle plugin is already configured in `android/build.gradle.kts` and `android/app/build.gradle.kts`, which is **false** — neither file applies `com.google.gms.google-services`.
2. **Cloud repository fallback conflicts with Firestore security rules (`lib/data/repositories/firebase_cloud_player_save_repository.dart:33-39`, `firebase/firestore.rules:6-9`):**
   - `_playerId` falls back to `kDefaultPlayerId` (`'local_player'`) if `currentUser` is null, which will always fail `firestore.rules` (`request.auth != null && request.auth.uid == userId`).
3. **Sync timestamp & conflict handling gaps (`lib/data/synchronization/save_synchronizer.dart:68-96`):**
   - `PlayerSave.initial()` sets `lastSavedAt = null`. On first sync, `localTime == null` causes `localWins = false` (cloud overwrites fresh local even if local has progress without a timestamp).
   - When `localWins == true`, `FirebaseSaveSynchronizer` uploads to cloud but never updates local `lastSyncedAt` in `localRepository`.
   - `FirebaseSaveSynchronizer` and `FirebaseCloudPlayerSaveRepository` are never instantiated in `ServiceLocator` or `main.dart`.
4. **Local Hive persistence (`lib/data/repositories/local_player_save_repository.dart`):**
   - Hive setup itself is clean (`PlayerSave` schema v2, `toJson`/`fromJson`, unit tested), and `Hive.initFlutter()` race in `main.dart` is now fixed.
   - However, `GameWorld` never loads or saves `PlayerSave`, and `SettingsFeatureImpl.load()` is never called at startup in `main.dart` (so saved audio/vibration/language settings are never applied on boot).
5. **No continuous/repeated Firebase writes currently occur** (because Firebase is disconnected), **but** when wiring cloud sync later, do NOT sync on every frame or every minor action — throttle/debounce cloud writes to explicit milestones (sleep/day-end, app pause, manual save, major quest/shop transactions) to stay well within Spark free-tier quotas.

---

## 7. Features That Work Correctly

| Feature / Module | Status | Verification Evidence |
|------------------|--------|-----------------------|
| **Data models & Hive local repository** | Works (isolated) | `LocalPlayerSaveRepository`, `PlayerSave` v2 JSON serialization/migration (`test/unit/player_save_test.dart`, `local_player_save_repository_test.dart` pass). |
| **Economy, Shop, Selling, Inventory logic** | Works (isolated) | Stack add/remove/split/merge, coin transactions, general store buy/sell validation (`test/unit/inventory_test.dart`, `economy_test.dart`, `shop_test.dart`, `selling_test.dart` pass). |
| **Crafting & Cooking domain logic** | Works (logic only) | Ingredient checks, inventory consumption, output creation (`test/unit/crafting_test.dart`, `cooking_test.dart` pass). UI has layout crash risk (R3). |
| **Splash & Start Menu navigation** | Works | `SplashScreen` boots local save; `StartMenuScreen` renders cleanly on Infinix X6812 (`screen_menu.png`) and passes widget tests (`app_test.dart`, `start_menu_screen_test.dart`). |
| **NPC & Animal data/registries & dialogue data** | Works (data only) | 6 villagers, 5 animals, `DialogueSystem` line rotation, gift preference scoring. |
| **Console/List Logger & AppException hierarchy** | Works | `test/unit/logger_test.dart` passes. |

---

## 8. Features That Are Incomplete or Broken in Gameplay

| Feature | Actual Runtime State | Root Cause |
|---------|----------------------|------------|
| **Player Movement** | **Broken** | Can only move down/right (`VirtualJoystick` clamps `[0, 32]`), no continuous movement on hold, knob doesn't visually move, and paths/bridge/plots block player as solid walls. |
| **Camera Follow** | **Broken** | `DefaultCameraController` is unattached and mutates `viewport.position` instead of `viewfinder.position`; town area is off-screen. |
| **Farming (Till / Plant / Water / Grow / Harvest)** | **Broken** | HUD "Seeds" button cannot be selected from other tools; `_onInteract()` only calls `harvestAt()`; plots are solid hitboxes; `advanceGrowth()` truncates `(dt * rate).toInt()` to `0`. |
| **Animals (Hunger / Production / Follow)** | **Broken** | `updateCare(dt)` truncates `dt.toInt()` to `0`; `AnimalComponent.state` goes stale after `_states` `copyWith`; pet follow target uses snapshot `Vector2` instead of tracking player position continuously; animals spawn inside farm plots. |
| **NPC Schedules & Quests** | **Broken** | `GameClock` never runs (always 06:00); `QuestFeatureImpl._states` starts empty so `QuestScreen` is blank; all 5 quests start `locked` with no unlock trigger; `reportProgress()` is never called anywhere. |
| **Weather & Seasons** | **Broken** | Both `advance(dt)` methods use `dt.toInt()` (always `0`); weather never changes, rain never waters crops, and seasonal colors/multipliers are unused in rendering/farming. |
| **Fishing** | **Unwired** | `FishingFeatureImpl` exists and passes unit tests, but has zero UI, zero world interaction trigger, and double-counts `_fishCaughtCount` in `attemptCatch()` + `addCatch()`. |
| **Save / Load / Continue / New Game** | **Broken** | `GameWorld` never restores from or saves to `PlayerSaveRepository`. New Game doesn't reset save; Continue doesn't load save. |
| **Settings Persistence & UI** | **Partially Fixed / Incomplete** | Crash fixed (`PersistedSettingsFeature` unified); `SettingsScreen` still lacks `StatefulWidget` (`setState`) and never calls `settings.save()` or loads settings in `main.dart`. |
| **Onboarding Tutorial** | **Unwired** | Compile error fixed; screen is never routed to from Splash/StartMenu and `_tutorialKey` persistence is unimplemented. |
| **Audio (Music / SFX)** | **Stubbed** | `AudioManager` is a documented no-op (`hasAudioAssets => false`), no audio assets bundled, no calls from gameplay/UI. |
| **Firebase Cloud Sync** | **Prepared Only** | Classes written (`FirebaseService`, `FirebaseCloudPlayerSaveRepository`, `FirebaseSaveSynchronizer`), not wired into `main.dart` or `ServiceLocator`; missing `google-services` Gradle plugin and user Firebase config. |
| **Achievements / Buildings / Character Customization / Exploration / Storage / Festivals** | **Stubs Only** | `lib/features/{achievements,buildings,character_customization,exploration}/*.dart` contain only 10-line abstract interfaces; Storage and Festivals not started. |

---

## 9. Files Responsible for Major Issues

| File | Major Issues |
|------|--------------|
| `lib/presentation/screens/widgets/virtual_joystick.dart` | Clamps direction to `[0, 32]` (blocks up/left); no `setState()` for knob visual. |
| `lib/presentation/screens/widgets/game_hud.dart` | Horizontal overflow on `360 dp` width (~476 dp row); `_onSeedsPressed` deadlocked when non-seed tool active; no seed chooser UI. |
| `lib/presentation/screens/game_screen.dart` | Missing save/load wiring; hardcoded `_energy = 100`; `_onInteract` ignores selected tool (only calls `harvestAt`); `_onDirectionChanged` only moves 1 frame per drag event; no periodic/reactive HUD refresh; missing `Scaffold` (**fixed**). |
| `lib/game/world/game_world.dart` | `GameClock` never created/ticked; `DefaultCameraController` never attached to `FlameGame.camera`; no save serialization/deserialization; per-frame map allocations; `update` doesn't apply held joystick input. |
| `lib/game/camera/camera_controller.dart` | Mutates `viewport.position` instead of `viewfinder.position`; unmounted `CameraComponent`. |
| `lib/game/rendering/world_renderer.dart` | Draws side-scrolling sky/ground for a top-down world; ignores camera; allocates `Paint`/`Rect` every frame. |
| `lib/features/farming/environment.dart` | `PathComponent` & `BridgeComponent` default to `isSolid: true`; duplicate `_addPaths()`; overlapping buildings/trees/plots/animals; per-frame `Paint`/`Path` allocations. |
| `lib/features/farming/farm_plot.dart` | `(dt * growthRate).toInt()` truncates to `0`; `FarmPlotGrid.solidHitboxes` makes plots impassable walls; per-frame `Paint` allocations. |
| `lib/features/animals/animals_impl.dart` | `dt.toInt()` truncates to `0`; per-frame `copyWith` allocations; `AnimalComponent.state` desyncs from `_states`. |
| `lib/features/weather/weather.dart` & `lib/features/seasons/seasons.dart` | `dt.toInt()` truncates to `0`; unguarded `fromJson` index casts; disconnected from crops/rendering. |
| `lib/features/quests/quests_impl.dart` & `lib/presentation/screens/quest_screen/quest_screen.dart` | `_states` starts empty (blank QuestScreen); all quests locked with no unlock/progress hooks. |
| `lib/app/app_theme.dart`, `crafting_screen.dart`, `cooking_screen.dart`, `inventory_screen.dart`, `shop_screen.dart` | `Size.fromHeight(48)` crashes `ElevatedButton` in `ListTile.trailing`; white text on `#F6F3EA` cream background. |
| `lib/presentation/screens/settings_screen.dart` & `lib/features/settings/settings_impl.dart` | Stateless UI never updates or calls `save()`; duplicate `PersistedSettingsFeature` (**fixed**). |
| `lib/main.dart` | Unawaited `Hive.initFlutter()` (**fixed**); `settings.load()` not called; `FirebaseService` not initialized. |
| `android/build.gradle.kts` & `android/app/build.gradle.kts` | Missing `com.google.gms.google-services` plugin referenced in `FIREBASE_SETUP_GUIDE.md`. |

---

## 10. Prioritized Recovery Plan

### Phase A — Critical Playability & Crash Fixes (Priority: Critical)
*Goal: Make core movement, camera, farming, and all UI screens functional and crash-free on `360 × 820` dp.*

| Order | Task | Files | Priority | Effort | Depends On |
|-------|------|-------|----------|--------|------------|
| **A1** | Fix `VirtualJoystick` (`clampScalar` → vector length clamp `<= _maxKnobOffset`, add `setState`) and apply continuous movement input in `GameWorld.update(dt)` | `virtual_joystick.dart`, `game_screen.dart`, `game_world.dart` | **Critical** | 2–3 hrs | — |
| **A2** | Fix `ElevatedButton` infinite-width crash in `CraftingScreen` & `CookingScreen` (override `minimumSize: Size(64, 36)` or remove global `Size.fromHeight(48)` from `AppTheme`) | `app_theme.dart`, `crafting_screen.dart`, `cooking_screen.dart` | **Critical** | 1 hr | — |
| **A3** | Fix `GameHUD` responsive layout for `360 dp` portrait width (split/compact secondary buttons, wrap/scrollable tool strip, working Seed selector chip/dropdown) | `game_hud.dart` | **Critical** | 3–4 hrs | — |
| **A4** | Fix `DefaultCameraController` + `MyLittleTownGame` camera attachment (`viewfinder.position`, `Anchor.center`, zoom `1.8–2.2` scaled for `360 dp` viewport, proper world-bounds clamping) | `camera_controller.dart`, `my_little_town_game.dart`, `game_world.dart` | **Critical** | 3–4 hrs | — |
| **A5** | Replace `dt.toInt()` truncation with fractional `double` accumulators in `FarmPlotComponent`, `AnimalsFeatureImpl`, `WeatherFeatureImpl`, `SeasonFeatureImpl` + add unit tests with `dt = 1/60` | `farm_plot.dart`, `animals_impl.dart`, `weather.dart`, `seasons.dart`, unit tests | **Critical** | 2–3 hrs | — |
| **A6** | Fix `EnvironmentManager` & `FarmPlotGrid` solid hitboxes (`PathComponent`, `BridgeComponent`, and `FarmPlotGrid` must NOT block walking; fix duplicate `_addPaths()` and overlapping building/tree/animal rects) | `environment.dart`, `farm_plot.dart`, `game_world.dart` | **Critical** | 2–3 hrs | — |
| **A7** | Fix `GameScreen._onInteract()` to dispatch based on `_farming.selectedTool.type` (`tillAt`, `plantAt`, `waterAt`, `harvestAt`) | `game_screen.dart` | **Critical** | 1–2 hrs | A3, A6 |

### Phase B — Persistence, Time, Quests & Core Loop Integration (Priority: High)
*Goal: Real game progression that persists across restarts.*

| Order | Task | Files | Priority | Effort | Depends On |
|-------|------|-------|----------|--------|------------|
| **B1** | Wire `GameClock` into `GameWorld` + throttle HUD state updates (`ValueNotifier` / `ChangeNotifier` so `GameWidget` does not rebuild when clock/coins/energy update) + wire real player energy consumption/restoration | `game_world.dart`, `game_screen.dart`, `game_time_system.dart` | **High** | 4 hrs | A1 |
| **B2** | Wire `PlayerSaveRepository` into `StartMenuScreen` & `GameScreen` (`New Game` resets save, `Continue Game` restores coins/inventory/plots/friendships/animals/quests/recipes/weather/season/position; autosave on pause/lifecycle/major actions) | `start_menu_screen.dart`, `game_screen.dart`, `game_world.dart` | **High** | 6 hrs | A5, B1 |
| **B3** | Fix `InventoryScreen` & `ShopScreen` dark/light theme contrast (replace hardcoded `Colors.white` on `#F6F3EA` with theme colors or dark card surfaces; guard `InventoryScreen` `firstWhere` crash) | `inventory_screen.dart`, `shop_screen.dart`, `app_theme.dart` | **High** | 2–3 hrs | — |
| **B4** | Convert `SettingsScreen` to `StatefulWidget`, call `settings.save()` on change, and call `await settings.load()` in `main.dart` | `settings_screen.dart`, `main.dart` | **High** | 1–2 hrs | C1 (done) |
| **B5** | Initialize `QuestFeatureImpl` states from `registry.allQuests`, make starter quests available, and wire `reportProgress()` on harvest/water/gift/craft/cook/talk | `quests_impl.dart`, `game_screen.dart`, `game_world.dart` | **High** | 3–4 hrs | A7, B2 |
| **B6** | Wire `FishingFeatureImpl` into pond/river interaction + HUD/modal UI, and fix double-counted `_fishCaughtCount` | `fishing_impl.dart`, `game_screen.dart`, `game_world.dart` | **High** | 3–4 hrs | A4, A6 |

### Phase C — Rendering & Performance Optimization for 4 GB RAM Android (Priority: High / Medium)
*Goal: Eliminate per-frame allocations, fix top-down visuals, and verify ≥30–60 FPS on Infinix X6812 in profile mode.*

| Order | Task | Files | Priority | Effort | Depends On |
|-------|------|-------|----------|--------|------------|
| **C1** | Replace side-scrolling `WorldRenderer` with top-down tiled ground + `ui.Picture` cached static terrain/buildings + night/weather tint overlay on camera/world | `world_renderer.dart`, `environment.dart` | **High** | 4–6 hrs | A4, A6 |
| **C2** | Eliminate per-frame `Paint`/`Path`/`Map`/`List` allocations in `render()` and `update()` across all Flame components and `FarmingSystem`/`AnimalsFeatureImpl`; add Y-depth sorting (`priority = position.y.toInt()`) | `environment.dart`, `farm_plot.dart`, `player_component.dart`, `npc_component.dart`, `animal_component.dart`, `farming_system.dart`, `animals_impl.dart` | **High** | 4 hrs | A5 |
| **C3** | Re-run `flutter run --profile` on Infinix X6812 and collect full `getVMTimeline` UI/Raster frame-time percentiles, FPS, PSS, and CPU usage across all screens | Device + `vm_profiler.dart` | **High** | 1–2 hrs | A1–C2 |
| **C4** | Pixel-art sprite sheet / `SpriteAnimationComponent` upgrade (replace placeholder geometric canvas shapes once gameplay & camera scale are verified) | `assets/`, `assets_manifest.dart`, components | **Medium** | 2–3 days | C1, C2 |

### Phase D — Firebase, Onboarding, Audio & Remaining Features (Priority: Medium / Low)
*Goal: Complete optional cloud sync, onboarding, audio, and Phase 8 backlog.*

| Order | Task | Files | Priority | Effort | Depends On |
|-------|------|-------|----------|--------|------------|
| **D1** | Fix `FirebaseCloudPlayerSaveRepository._playerId` fallback (throw if unauthenticated instead of writing to `'local_player'`), add `lastSyncedAt` update on sync, harden `fromJson` error handling, and document/add `google-services` Gradle plugin setup | `firebase_cloud_player_save_repository.dart`, `save_synchronizer.dart`, `weather.dart`, `seasons.dart`, `quest_data.dart`, `FIREBASE_SETUP_GUIDE.md` | **Medium** | 3 hrs | B2 |
| **D2** | Wire `OnboardingScreen` on first launch (persist onboarding flag in `SettingsFeatureImpl`) and fix `async` `BuildContext` mounted check | `onboarding_screen.dart`, `settings_impl.dart`, `start_menu_screen.dart` | **Medium** | 2 hrs | B4 |
| **D3** | Add audio package/assets (`audioplayers` or `flame_audio`) and wire `AudioManager` into `GameScreen` & `SettingsScreen` | `audio_manager.dart`, `pubspec.yaml` | **Low** | 3–4 hrs | B4 |
| **D4** | Implement stubbed Phase 8 modules (`achievements`, `buildings`, `character_customization`, `exploration`, storage, festivals) | `lib/features/*` | **Low** | Multi-day | B2 |

---

## Dependency Graph

```text
C1–C5 (Critical compile & crash fixes) [DONE]
   │
   ├──► A1 (Joystick + continuous movement) ──► B1 (GameClock + ValueNotifier HUD) ──► B2 (PlayerSave load/save) ──► D1 (Firebase sync)
   │                                                                                        │
   ├──► A2 (Crafting/Cooking button crash)                                                  ▼
   ├──► A3 (GameHUD 360dp layout + seeds) ──► A7 (Tool-aware _onInteract) ───────────► B5 (Quest progress)
   ├──► A4 (Camera attachment & zoom) ──────► C1 (Top-down WorldRenderer + Picture cache) ──► C3 (Profile verification)
   ├──► A5 (dt fractional accumulators) ────► C2 (Zero-alloc render/update + Y-sort) ──────┘
   └──► A6 (Non-solid paths/plots/overlaps) ► B6 (Fishing integration)
```
