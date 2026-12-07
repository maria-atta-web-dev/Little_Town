# Project Report — My Little Town: Pixel Days

**A 2.5D Cozy Farming, Town Community, and Daily Life-Simulation Game for Android Using Flutter, Dart, Flame, and Offline-First Hive Persistence**

- **Developers:** Maria, Azka, Jumaira
- **Application Package:** `dev.mylittletown.my_little_town` (`v1.0.0+1`)
- **Workspace:** `D:\Little_Town`
- **Target Device Profile:** Infinix Hot 11S (`Infinix_X6812`), Android 11 (API 30+), 4 GB RAM, `1080 × 2460` px (`360 × 820` logical dp @ `3.0x`)

---

## 1. Abstract

*My Little Town: Pixel Days* is an Android 2.5D cozy life-simulation mobile game engineered in **Dart 3.13.7** and **Flutter 3.47.9** with the **Flame 1.38.2** game engine. Inspired by classic pastoral simulation games, the project demonstrates how a clean five-layer software architecture can unify real-time 2D world rendering, modular gameplay systems, touch-first mobile interaction, and deterministic on-device persistence on resource-constrained mobile hardware.

Rather than relying on external sprite sheets, the game uses deterministic procedural 2.5D Canvas rendering (`CustomPainter` and Flame `PositionComponent`) across characters, environments, buildings, fruit trees, animals, crops, and HUD controls, paired with **11 bundled synthesized WAV audio assets** played through `audioplayers 6.8.1`. The implemented codebase comprises **108 Dart files** under `lib/` and **30 automated test files** under `test/` totaling **245 passing tests**. Core gameplay covers soil tilling, 5 seasonal crops, a 7-stage orchard lifecycle across 5 fruit species, 10 farm and pet species inside fenced enclosures, `ItemSellingPolicy`-protected market selling, 8 enterable buildings with working town services, 11 scheduled neighborhood villagers, sequential daily story missions (`story_day_1` .. `story_day_6`), and a daily routine balancing energy, hunger, hygiene, cooking, eating, and bed-sleep day progression.

Local persistence is handled cleanly via **Hive 2.2.3** (`PlayerSave` schema v1), while Firebase Authentication and Cloud Firestore packages are integrated behind offline-safe fallback guards (`NoopSaveSynchronizer`). Final verification confirms zero formatting diffs (`138` files), `flutter analyze` returning `No issues found!`, `245 / 245` automated tests passing, a **`56.6 MB` (`59,320,529` bytes)** release APK build, and live hardware verification on an **Infinix Hot 11S (`Infinix_X6812`)**.

---

## 2. Introduction

Mobile life-simulation and farming games attract wide audiences because they combine open-ended goal setting, gentle resource management, virtual character customization, and community storytelling. However, building a rich simulation inside a mobile framework often creates tight coupling between rendering frames, UI dialogs, save serialization, and real-time timers—leading to frame drops, horizontal overflows on `360 × 820` dp portrait displays, and accidental state corruption.

*My Little Town: Pixel Days* addresses these engineering challenges by combining Flutter's declarative Material 3 widget layer with Flame's game-loop component tree inside a unidirectional five-layer architecture. Players step into a countryside valley containing Omar's Farmhouse, tillable crop plots, a south fruit orchard, fenced livestock pastures, a wooden bridge over a fishing pond, a child-safe park playground with Community Garden, and a town square staffed by shopkeepers and civic helpers. A unified `GameTimeSystem` clock synchronizes lighting, seasonal weather, crop watering growth, orchard stages, livestock timers, and villager daily routines.

---

## 3. Problem Statement

Five structural problems commonly weaken mobile life-simulation prototypes:

1. **Unbounded architectural coupling:** Embedding gameplay mutations inside UI widgets blocks unit testing and causes state drift between the world and HUD overlays.
2. **Exploitable or soft-lockable economies:** Allowing starter tools or essential seeds to be sold leaves players permanently unable to replant crops; unguarded cooking/crafting drops items when the bag is full.
3. **Unsafe persistence and clock drift:** Competing timers desynchronize crops, animals, and NPC schedules, while closing or reopening the app can corrupt progress or skip days unintentionally.
4. **Touch-control sticking and accidental targeting:** Naive directional widgets remain stuck when gestures cancel, and close proximity to neighbors behind the player hijacks crop/chest interactions.
5. **Fragile cloud dependencies and narrow-screen overflows:** Unconfigured Firebase clients crash offline startup, and wide toolbars overflow `360 dp` portrait viewports.

---

## 4. Project Objectives

- **Modular Clean Architecture:** Enforce strict unidirectional separation across Presentation, Game Engine, Domain Features, Data Repositories, and Core Services.
- **Complete Farming, Orchard & Livestock Loop:** Deliver soil tilling/planting/watering/harvesting, 5 fruit tree species (7 growth stages), and 10 animal species with walkable feeding, eating animations, and timed produce collection.
- **Responsive Mobile Controls & Accurate Interactions:** Repair the circular **HUD Joystick Pad** (`VirtualJoystick`) with calm movement (`walkSpeed: 48.0`, `runSpeed: 74.0`), normalized diagonals, pressed feedback, instant stop on release/cancel, facing dot-product interaction prioritization, and multi-target HUD selector chips.
- **Safe Economy, Services & Audio:** Protect seeds/tools via `ItemSellingPolicy`, operate 8 enterable building interiors with working UIs, guide new players with sequential daily missions (`story_day_1` .. `story_day_6`), and deliver distinct Menu and Gameplay music tracks + SFX with Settings volume controls and Credits.
- **Offline-First Reliability:** Persist world state locally via Hive v1, guard optional Firebase hooks against offline failure, reach `0` analyzer issues and full automated test pass rates, and verify the release APK on real Android hardware.

---

## 5. Project Scope

The delivered scope includes Android offline-first gameplay built in Flutter/Flame with Hive local persistence, responsive portrait (`360 × 820` dp) UI and Flame HUD overlays, procedural 2.5D rendering, 11 bundled WAV audio tracks played via `audioplayers`, guarded offline Firebase interfaces, 30 automated unit and widget test files, and release APK verification on `Infinix_X6812`. Documented out-of-scope / future items include registering `dev.mylittletown.my_little_town` in `google-services.json` for live cloud sync, studio-mastered music stems, multiplayer networking, and implementing full gameplay UI screens for interface-stub modules (`achievements.dart`, `buildings.dart`, `exploration.dart`).

---

## 6. Existing vs. Proposed System

| Aspect | Typical / Earlier Prototype Limitations | Implemented *My Little Town: Pixel Days* System |
|---|---|---|
| **Rendering Pipeline** | Heavy external sprite atlases causing APK bloat | Procedural 2.5D Canvas rendering + cached terrain `ui.Picture` layers |
| **Movement & Targeting** | Fast/sticky movement and accidental rear-NPC interactions | Circular `VirtualJoystick` HUD Pad (`48.0`/`74.0` speeds) + facing-weighted scoring + multi-target chips |
| **Simulation Clock** | Disjoint timers causing schedule and day drift | Single `GameTimeSystem` clock driving lighting, crops, orchards, animals & NPCs |
| **Economy Safety** | Seeds and starter tools sellable at market stalls | Central `ItemSellingPolicy` locks + bag `canFitAll` checks + Police Lost & Found / Supermarket relief |
| **Audio & Credits** | Silent placeholder or overlapping music streams | `audioplayers 6.8.1` + 11 WAV files + monotonic `_musicRequestEpoch` overlap lock + Maria/Azka/Jumaira Credits |
| **Persistence & Cloud** | Startup crashes without `google-services.json` match | Active Hive `PlayerSave` v1 + guarded `NoopSaveSynchronizer` offline fallback |

---

## 7. Tools and Technologies Used

| Technology / Package | Version | Role in System |
|---|---|---|
| **Flutter SDK & Material 3** | `3.47.9` (stable) | UI screens, translucent HUD overlays, sliders, responsive `Wrap`/grid layouts & APK builds |
| **Dart Language** | `3.13.7` (`^3.13.7`) | Null-safe domain logic, feature registries, save serialization |
| **Flame Engine & vector_math** | `^1.38.2` / `^2.1.4` | `FlameGame`, `GameWorld`, `PositionComponent`, camera follow, 2D vectors & normalized movement |
| **Hive & hive_flutter** | `^2.2.3` / `^1.1.0` | On-device persistence (`player_save`, `game_settings`, `character_appearance`) |
| **audioplayers** | `^6.8.1` | Menu BGM (`bgm_menu.wav`), Gameplay BGM (`bgm_gameplay.wav`), and 9 WAV SFX assets |
| **Firebase Core / Auth / Firestore** | `^5.2.0` / `^7.1.0` / `^7.2.0` | Prepared cloud sync repositories behind offline-safe fallback guards |
| **flutter_lints & flutter_test** | `^6.0.0` / SDK | Zero-warning static analysis and automated unit + widget tests |
| **Android Toolchain / Java** | OpenJDK 17, Android SDK 34–36 | Gradle release APK packaging (`R8`) & ADB deployment |

---

## 8. Hardware and Software Requirements

### 8.1 Target Execution Environment (Mobile)
- **Reference Device:** Infinix Hot 11S (`Infinix_X6812`), Android 11 (API 30+)
- **Memory & Storage:** 4 GB RAM, `56.6 MB` release APK footprint + local Hive box storage
- **Display Profile:** `1080 × 2460` px portrait (`360 × 820` logical dp @ `3.0x`)

### 8.2 Development Environment
- **OS:** Windows 10/11 (64-bit) with PowerShell and Git
- **Toolchain:** Flutter `3.47.9` (`D:\flutter`), Dart `3.13.7`, OpenJDK 17, Android SDK Build-Tools `36.0.0`, ADB platform-tools

---

## 9. System Architecture & Module Responsibilities

The project follows a unidirectional five-layer clean architecture across **108 Dart files** (`lib/`):

1. **Presentation Layer (`lib/app/`, `lib/presentation/screens/`)** — Material 3 routes (`SplashScreen`, `StartMenuScreen`, `CharacterCustomizationScreen`, `GameScreen`, `SettingsScreen`, `OnboardingScreen`), building service screens (`Shop`, `Supermarket`, `Market`, `Restaurant`, `Hiring`, `Bank`, `Hospital`, `PoliceStation`), and HUD overlays (`GameHUD`, `VirtualJoystick`).
2. **Game Engine Layer (`lib/game/`)** — `MyLittleTownGame` (`FlameGame`), `GameWorld` (central simulation coordinator, facing target scorer, sequential story quest driver, pre/post-sleep orchestration), `DefaultCameraController`, `WorldRenderer`, and `GameTimeSystem`.
3. **Domain Features (`lib/features/`)** — Independent systems for `farming` (crops, soil plots, `orchard`, `environment`, `building_interior`), `animals` (10 species, fenced `enclosure`s), `npc` (11 scheduled villagers & `dialogue`), `quests`, `inventory` & `selling` (`ItemSellingPolicy`), `cooking`, `crafting`, `shop`, `economy`, `workers`, `fishing`, `seasons`, `weather`, `player` (`StylizedCharacterRenderer`), `character_customization`, and `settings`. Interface-only future stubs (`achievements.dart`, `buildings.dart`, `exploration.dart`) are preserved cleanly.
4. **Data Layer (`lib/data/`)** — `PlayerSave` (`schemaVersion = 1`), `LocalPlayerSaveRepository` (Hive), `FirebaseCloudPlayerSaveRepository`, and `SaveSynchronizer` (`FirebaseSaveSynchronizer` / `NoopSaveSynchronizer`).
5. **Core Layer (`lib/core/`)** — `ServiceLocator`, constants, structured logging, `AudioManager` (`menuMusicTrack`, `gameplayMusicTrack`, `playClick`, `_musicRequestEpoch` guard, test-safe `FLUTTER_TEST` handling), and `FirebaseService`.

---

## 10. Database & Persistence Design

### 10.1 Hive Local Persistence (Active)
All player state is serialized into `PlayerSave` (`schemaVersion = 1`) and persisted in Hive boxes (`player_save`, `game_settings`, `character_appearance`). Persisted fields cover `coins`, `bankBalance`, `experience`, `energy`, `hunger`, `hygiene`, `gameTimeDay`, `gameTimeSeconds`, `inventory`, `farmPlots`, `orchardTrees`, `npcFriendships` (with `lastTalkedDay` and `lastActivity`), `animalStates` & `feedingStationCharges`, `questStates`, `recipeStates`, `cookingRecipeStates`, `fishingProgress`, `weatherState`, `seasonState`, `playerPosition`, `interiorState`, `seedRecoveryClaimed`, and `characterAppearance`. Deserialization supplies safe defaults for legacy saves (`hunger`/`hygiene` default to `100` clamped within `0..100`). App lifecycle pause and pre/post-sleep saves persist state deterministically without advancing days on app restart.

### 10.2 Firebase Integration (Honest Configuration Status)
- **Declared & Implemented:** `firebase_core`, `firebase_auth`, and `cloud_firestore` are wired into `FirebaseService`, `FirebaseCloudPlayerSaveRepository` (uploading full `save.toJson()` to `users/{uid}/gameSaves/main`), `FirebaseSaveSynchronizer`, and `firebase/firestore.rules` (`request.auth.uid == userId`).
- **Build & Runtime Behavior:** Applying `com.google.gms.google-services` in `android/app/build.gradle.kts` failed Gradle task `:app:processReleaseGoogleServices` because the preserved `android/app/google-services.json` contains no OAuth/Android client entry matching `dev.mylittletown.my_little_town`. Therefore, the Google Services plugin remains disabled in `build.gradle.kts`, `FirebaseService.initialize()` catches unconfigured startup cleanly, and `NoopSaveSynchronizer` guarantees crash-free offline Hive gameplay.

---

## 11. Honest Implementation Matrix

| Feature Area | Status | Verified Capabilities & Notes |
|---|---|---|
| **Farming & 5 Crops** | Implemented & Tested | Turnip, Carrot, Tomato, Potato, Strawberry; till, plant, water (`1.5x` growth), harvest & Hive persistence |
| **7-Stage Fruit Orchard** | Implemented & Tested | Apple, Cherry, Orange, Peach, Mango; 7 growth stages, seasonal modifiers, sapling spacing validation |
| **Livestock, Pets & Enclosures** | Implemented & Tested | 10 species in fenced pens; compatible feed placement, walking, eating animations, timed produce |
| **Economy & Item Protection** | Implemented & Tested | `ItemSellingPolicy` locks starter seeds, saplings & tools from Market sale; bag capacity (`canFitAll`) checks |
| **8 Enterable Interiors & Services** | Implemented & Tested | Farmhouse, General Store, Supermarket, Restaurant, Hiring Office, Bank, Hospital, Police Station; position restore |
| **Living Neighbourhood & Quests** | Implemented & Tested | 11 villagers with schedules & daily friendship caps + sequential story missions (`story_day_1`..`story_day_6`) |
| **HUD Joystick Pad & Facing Targeting** | Implemented & Tested | Repaired circular `VirtualJoystick`, calm speed (`48.0`/`74.0`), dot-product priority & multi-target chips |
| **Daily Routine & Sleep** | Implemented & Tested | Energy, Hunger, Hygiene, Sleep; Farmhouse kitchen/bath routines, capacity-safe cooking & `"Day X Begins!"` notice |
| **Audio, Settings & Credits** | Implemented & Tested | 11 WAV tracks (`bgm_menu.wav`, `bgm_gameplay.wav`, 9 SFX), epoch lock, sliders, Credits (`Maria, Azka, Jumaira`) |
| **Character Customization & Local Save** | Implemented & Tested | Live `StylizedCharacterRenderer` preview, Hive persistence across restarts |
| **Onboarding Screen** | Widget Ready (Unwired Boot) | 4-page `/onboarding` route exists; splash routes directly to `StartMenuScreen` |
| **Firebase Cloud Sync** | Prepared / Offline Fallback | Repositories & rules ready; `google-services.json` lacks `dev.mylittletown.my_little_town` client |
| **Achievements & Exploration** | Interface Stubs Only | Contract interfaces in `achievements.dart`, `buildings.dart`, `exploration.dart`; no UI screens |

---

## 12. Verification, Testing & Physical Device Results

| Verification Check | Command / Action | Result |
|---|---|---|
| **Formatting** | `D:\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test` | **Passed** — `Formatted 138 files (0 changed)` |
| **Static Analysis** | `D:\flutter\bin\flutter.bat analyze` | **Passed** — `No issues found!` (`0` errors, `0` warnings, `0` infos) |
| **Automated Test Suite** | `D:\flutter\bin\flutter.bat test` (`26` unit + `4` widget files) | **Passed** — **245 / 245 tests passed** (`0` failed, `0` skipped) |
| **Release APK Build** | `D:\flutter\bin\flutter.bat build apk --release` | **Passed** — `build/app/outputs/flutter-apk/app-release.apk` (`59,320,529` bytes / `56.6 MB`) |
| **Physical Device (`Infinix_X6812`)** | `adb -s 076703322A002096 install -r` & `am start -W -S` | **Passed** — In-place update preserved Hive save; `COLD` launch `2246 ms` (`PID 31249`, `0` crashes); live Start Menu, circular HUD Joystick Pad (`Omar's Farmhouse`), sequential quest `Day 1: A New Beginning (0/1)`, `USAGE_MEDIA` audio focus, and `Maria, Azka, Jumaira` Credits verified |

---

## 13. Known Limitations & Future Work

1. **Firebase Client Registration:** Register `dev.mylittletown.my_little_town` via `flutterfire configure`, regenerate `google-services.json` / `firebase_options.dart`, and enable `com.google.gms.google-services` in `android/app/build.gradle.kts` for live multi-device cloud sync.
2. **Release Store Signing:** Academic builds currently use Android debug signing (`signingConfigs.getByName("debug")`); Play Store release requires a dedicated upload keystore and `.aab` bundle.
3. **Future Feature Modules:** Implement playable UI screens for `AchievementsFeature`, `BuildingsFeature`, and `ExplorationFeature`, and expand optional studio-recorded ambient stems in `assets/audio/`.
4. **Portrait Lock:** Orientation is intentionally locked to `DeviceOrientation.portraitUp` for ergonomic single-hand mobile thumb controls.

---

## 14. Conclusion

*My Little Town: Pixel Days* delivers a complete, offline-resilient, child-friendly 2.5D cozy farming and life-simulation game engineered in Flutter, Dart, Flame, Hive, and `audioplayers`. With disciplined five-layer separation, repaired HUD Joystick Pad controls, facing-aware interaction prioritization, sequential missions, 11 bundled WAV audio assets, `0` static analysis issues, **245 / 245 passing automated tests**, and verified live deployment on **Infinix Hot 11S (`Infinix_X6812`)**, the project is cleanly stabilized and ready for final university evaluation.

---

## 15. References

1. Google LLC. *Flutter Documentation — UI, Layout, Testing & Android Deployment* (`flutter.dev`, SDK `3.47.9`).
2. Google LLC. *Dart Language Tour & Sound Null Safety* (`dart.dev`, SDK `3.13.7`).
3. Blue Fire Team. *Flame Game Engine Documentation — Components, World, Camera & Game Loop* (`docs.flame-engine.org`, `v1.38.2`).
4. Hive Authors. *Hive NoSQL Local Storage Documentation* (`docs.hivedb.dev`, `v2.2.3`).
5. Blue Fire Team. *audioplayers Package Documentation* (`pub.dev/packages/audioplayers`, `^6.8.1`).
6. Google LLC. *Firebase for Flutter & Cloud Firestore Security Rules* (`firebase.google.com/docs/flutter`).

