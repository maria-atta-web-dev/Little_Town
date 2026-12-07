# My Little Town: Pixel Days — Presentation Deck (`ppt.md`)

**A 2.5D Cozy Farming, Town Community & Daily Life-Simulation Mobile Game**  
Built with Flutter, Dart, Flame, Hive & AudioPlayers | **15 Slides**

---

## Slide 1 — Title Slide

### My Little Town: Pixel Days
**A Cross-Platform 2.5D Cozy Farming, Town Community, and Daily Life-Simulation Mobile Game**  
*Built with Flutter, Dart, Flame, and Hive*

- **Developed By:** Maria, Azka & Jumaira
- **Package ID:** `dev.mylittletown.my_little_town` (`v1.0.0+1`)
- **Supervised By:** `[Supervisor Name & Title]`
- **Submission Date:** `[Submission Date]`

> **Speaker Notes:** Welcome the committee and introduce *My Little Town: Pixel Days*, a 2.5D farming and daily life-simulation Android game engineered in Flutter, Dart, Flame, and Hive.

---

## Slide 2 — Project Introduction (`OVERVIEW`)

### What Is *My Little Town: Pixel Days*?
- A 2.5D cozy farming, orchard, livestock, town services, and daily-routine simulation built for Android.
- Engineered in **Flutter 3.47.9** + **Dart 3.13.7** powered by the **Flame 1.38.2** 2D game loop.
- Procedural 2.5D Canvas rendering with **0 external sprite dependencies** + **11 bundled synthesized WAV audio tracks**.
- Designed for offline-first mobile reliability on **4 GB RAM / `1080 × 2460` px** hardware (**Infinix Hot 11S `Infinix_X6812`** reference target).

### Core Player Experience
- **Personal Homestead:** Till plots, grow 5 seasonal crops, cultivate 5 fruit tree species, and use farmhouse stations.
- **Livestock & Pets:** Care for 10 animal species with feeding, walking, eating animations, and timed produce collection.
- **Town & Neighbours:** Enter 8 interactive building interiors and socialize with 11 villagers across timed daily schedules.
- **Daily Life Rhythm:** Manage Energy, Hunger, Hygiene, kitchen cooking, eating, park rest, and overnight sleep.

---

## Slide 3 — Problem Statement (`MOTIVATION`)

### 1. Unbounded Coupling & Clock Drift
- Mixing Flame simulation state inside Flutter widgets blocks unit testing and desynchronizes gameplay state.
- Competing module timers cause crops, animals, and NPCs to drift out of daily calendar sync.

### 2. Soft-Locks in Game Economy
- Selling starter crop seeds or essential tools leaves players unable to replant crops or continue progression.
- Missing bag-capacity checks cause crafted or cooked items to vanish when inventories are full.

### 3. Narrow Viewport & Touch Control Bugs
- Wide toolbars overflow `360 × 820` dp portrait phone screens.
- Unrepaired touch controls stick on canceled gestures, and neighbors behind the player hijack nearby crop interactions.

### 4. Unsafe Persistence & Cloud Dependency
- Restarting the app must never skip in-game days or lose progress.
- Unconfigured Firebase plugins must degrade safely offline instead of crashing at boot.

---

## Slide 4 — Project Objectives (`GOALS`)

1. Enforce a **5-layer clean architecture** separating Presentation UI, Flame Game Engine, Domain Features, Data Repositories, and Core Services.
2. Implement complete **farming, 7-stage orchard cultivation, 10-species livestock care, cooking, crafting, fishing, sequential quests, and town economy** loops.
3. Protect progression via centralized **`ItemSellingPolicy`** seed/tool locks, **`canFitAll`** bag capacity checks, **facing-aware target prioritization**, and **double-tap locks**.
4. Deliver responsive **`360 × 820` dp** mobile UI layouts, repaired **HUD Joystick Pad (`VirtualJoystick`)**, **11 WAV audio tracks**, Hive local persistence (`PlayerSave` v1), and offline-safe Firebase interfaces.
5. Achieve **`0` analyzer issues**, **245 passing automated tests**, and verified deployment of the **`56.6 MB` release APK** on **Infinix Hot 11S (`Infinix_X6812`)**.

---

## Slide 5 — Technologies Used (`TECH STACK`)

| Technology | Version | Purpose |
|---|---|---|
| **Flutter SDK & Material 3** | `3.47.9` (stable) | Declarative UI screens, HUD overlays, touch controls & responsive theming |
| **Dart Programming Language** | `3.13.7` (`^3.13.7`) | Null-safe domain rules, registries, models & async repository logic |
| **Flame Engine & vector_math** | `^1.38.2` / `^2.1.4` | `FlameGame` loop, camera tracking, AABB hitboxes & procedural 2.5D rendering |
| **Hive & hive_flutter** | `^2.2.3` / `^1.1.0` | Fast local NoSQL key-value storage for `PlayerSave`, settings & customization |
| **Firebase Core / Auth / Firestore** | `^5.2.0` / `^7.1.0` / `^7.2.0` | Prepared cloud persistence interfaces with offline `NoopSaveSynchronizer` fallback |
| **audioplayers** | `^6.8.1` | Plays separate Menu & Gameplay BGM loops plus UI & farm WAV sound effects |
| **flutter_lints & flutter_test** | `^6.0.0` / SDK | Static lint checking (`0` issues) and 30 automated test suites (**245 tests**) |

---

## Slide 6 — System Architecture (`ARCHITECTURE`)

```text
[ Presentation Layer (lib/app, lib/presentation) ]
   ├── Splash / Start Menu / Settings / Character Customization / 8 Town Service Screens
   └── GameScreen + Responsive GameHUD + Circular VirtualJoystick HUD Pad
            │  (Depends strictly downward on Game & Data contracts)
            ▼
[ Game Engine Layer (lib/game) ]
   └── MyLittleTownGame -> GameWorld <-> GameTimeSystem / WorldRenderer / CameraController
            │
            ▼
[ Domain Feature Modules (lib/features) ]
   └── Farming, Orchard, Animals, NPCs, Quests, Economy, Selling Policy, Inventory, Cooking, Interiors
            │
            ▼
[ Data & Core Layers (lib/data, lib/core) ]
   ├── LocalPlayerSaveRepository (Hive v1)  |  Guarded FirebaseSaveSynchronizer -> NoopFallback
   └── ServiceLocator, AudioManager (audioplayers 6.8.1), FirebaseService, AppLogger
```

- **108 Dart source files** (`lib/`) + **30 automated test files** (`test/`).
- Presentation depends only on GameWorld/Domain contracts; Firebase is never imported directly inside gameplay modules.

---

## Slide 7 — Main Game Features (`IMPLEMENTED & VERIFIED VS PARTIAL`)

### Verified & Tested Systems
- **Farming & Orchard:** 5 crops + 5 fruit tree species (7 stages) with watering & seasonal modifiers.
- **Animals & Pets:** 10 species inside fenced enclosures with compatible feed placement, walking, eating animations & product collection.
- **8 Enterable Buildings:** Farmhouse, General Store, Supermarket, Restaurant, Hiring Office, Bank, Hospital & Police Station.
- **Living Neighbourhood:** 11 villagers, timed schedules, social chatting, friendship caps & 6 sequential daily story quests (`story_day_1`..`story_day_6`) + side quests.
- **Daily Life, Controls & Audio:** Hunger/Energy/Hygiene/Sleep, circular **HUD Joystick Pad**, facing target switcher, and **11 bundled WAV audio tracks** + Credits (`Maria, Azka, Jumaira`).

### Honest Status of Partial / Unwired Modules
- **Firebase Cloud Sync:** Dart repositories & `firestore.rules` exist, but `google-services.json` lacks a client for `dev.mylittletown.my_little_town`; game runs offline cleanly via Hive (`NoopSaveSynchronizer`).
- **Onboarding Screen:** 4-page widget route exists (`/onboarding`), while boot transitions straight to `StartMenuScreen`.
- **Achievements, Buildings & Exploration:** Interface stubs only (`achievements.dart`, `buildings.dart`, `exploration.dart`); no UI screens yet.

---

## Slide 8 — Gameplay and World Design (`WORLD & DAILY LOOP`)

- **Core Daily Loop:** Wake (`06:00`) -> Wash / Eat Breakfast -> Till, Water & Harvest Crops / Tend 7-Stage Orchard -> Feed Livestock -> Visit Town Square Shops & 11 Villagers -> Complete Active Daily Quest -> Cook & Sleep (`Day X Begins!`, `Energy 100%`).
- **World Districts:**
  - Homestead & Kitchen/Bath interior (`Omar's Farmhouse`)
  - Tillable crop plots & South Orchard zone
  - Fenced Livestock pastures
  - Wooden bridge pond & child-safe park playground
  - 8-building brick Town Square

---

## Slide 9 — Technical Implementation (`FLUTTER, DART & FLAME`)

### Flame World & Performance
- `GameWorld` drives all simulations from a single `GameTimeSystem` clock without competing timers.
- Terrain tiles & organic paths render via cached `ui.Picture` layers to minimize per-frame Canvas draw calls.
- Heavyweight NPC schedule/social checks throttle cleanly to once per whole in-game second for smooth performance on 4 GB RAM devices (`Infinix_X6812`).
- `BuildingInteriorRegistry` & `EnvironmentManager` isolate solid hitboxes, doorway sensors & enclosure boundaries.

### Controls, Targeting & Safety
- Repaired circular **HUD Joystick Pad (`VirtualJoystick`)** handles pointer down/move/up/cancel with normalized diagonals (`walkSpeed: 48.0`, `runSpeed: 74.0`) & `resetToken` cancellation.
- Facing-aware dot-product target scoring prioritizes crops/objects ahead over NPCs standing behind, backed by clickable multi-target HUD chips.
- Double-tap & audio epoch guards (`_cooking`, `_eating`, `_sleeping`, `_doorTransitioning`, `_musicRequestEpoch`) prevent duplicate deductions & overlapping music streams.
- Credits modal (`Maria, Azka, Jumaira`), Music/SFX Settings sliders, and offline Hive persistence complete.

---

## Slide 10 — Database and Save System (`HIVE & OFFLINE-FIRST DESIGN`)

- **Schema v1 (`PlayerSave`)** persisted inside Hive box `player_save` (`game_settings` & `character_appearance` stored separately).
- Saves coins, bank vault balance, bag items, farm plots, 7-stage orchard trees, animals, feeding troughs, NPC friendships & schedules, active quests, hunger, hygiene, energy, clock day/seconds & interior return position.
- App pause/close triggers local save without inadvertently skipping a day.
- Firebase sync degrades cleanly to `NoopSaveSynchronizer` when `FirebaseService.isConfigured` is false.

---

## Slide 11 — Screenshots of the Actual Application (Part 1: `MENU, HUD PAD & CREDITS`)

1. **Start Menu & Save Check:** Shows `New Game`, `Continue Game`, `Customize Character`, `Settings`, `Credits`, and `Existing save found` / `No saved game found` status badge.
2. **HUD Joystick Pad & Multi-Target World:** Live Flame world at `Omar's Farmhouse` showing top status bars (`D2 06:30`, `Coins`, `Energy`, `Hunger %`, `Hygiene %`), active quest card, circular bottom-left **HUD Joystick Pad**, `Till Soil` + `Talk to Mara` selector chips, `Interact` & `Bag` buttons.
3. **Live Credits (`Infinix_X6812`):** Genuine device capture showing the `Credits` dialog (`Developed by: Maria, Azka, Jumaira`).

---

## Slide 12 — Screenshots of the Actual Application (Part 2: `HOME ROUTINE & TOWN SERVICES`)

1. **Kitchen Cooking & Ingredients:** Ingredient sufficiency & inventory bag space verification.
2. **Town Bank & Ledger:** Separate Wallet vs. Vault balance, safe preset/custom deposit & withdrawal controls.
3. **Town Market Stall (Seeds Protected):** Confirms `ItemSellingPolicy` hides essential seeds, saplings, and tools from accidental sale.

---

## Slide 13 — Testing and Verification Results (`QUALITY ASSURANCE`)

### Code & Automated Test Suite
- `dart format --output=none --set-exit-if-changed lib test`: **138 files (`0` changed)**.
- `flutter analyze`: **`No issues found!`** (`0` errors, `0` warnings, `0` infos).
- `flutter test` (`26` unit + `4` widget test files): **245 / 245 tests passed** (`0` failed, `0` skipped).
- Dedicated tests verify HUD Joystick Pad press/release/cancel/`resetToken`, facing-aware targeting, sequential daily missions & sleep persistence, 11 WAV audio tracks & overlap lock, and Credits UI.

### Android Build & Physical Device Verification
- **Final Release APK:** `build/app/outputs/flutter-apk/app-release.apk` (**`59,320,529` bytes / `56.6 MB`**).
- **Infinix_X6812 (Android 11):** Installed in-place (`adb install -r` preserving Hive save), cold-launched cleanly in **`2246 ms`** (`PID 31249`, `0` crashes).
- Verified live Start Menu, circular **HUD Joystick Pad** gameplay (`Omar's Farmhouse`), active `USAGE_MEDIA` audio focus, and Credits modal (`Maria, Azka, Jumaira`).

---

## Slide 14 — Limitations and Future Improvements (`HONEST EVALUATION & ROADMAP`)

### Current Limitations & Challenges
- `android/app/google-services.json` lacks a matching OAuth client for `dev.mylittletown.my_little_town`; Google Services Gradle plugin stays disabled offline-first via Hive.
- Bundled WAV audio uses synthesized chiptune tracks; studio ambient recordings can replace them in `assets/audio/` anytime.
- Achievements, exploration tracking, and custom building construction remain interface stubs.
- Academic release APK uses Android debug signing config (`signingConfigs.getByName("debug")`).

### Planned Future Enhancements
- Register `dev.mylittletown.my_little_town` in Firebase Console via `flutterfire configure` for live cross-device cloud sync.
- Upgrade synthesized WAV assets to studio-mastered ambient nature & village audio stems.
- Implement Achievement unlock popups and seasonal festival events on `GameTimeSystem`.
- Add release upload keystore and Play Store Android App Bundle (`.aab`) packaging.

---

## Slide 15 — Conclusion & Discussion

### Key Project Takeaways
- *My Little Town: Pixel Days* delivers a complete offline-first 2.5D life-simulation mobile game using Flutter, Dart, Flame, Hive & `audioplayers`.
- Clean 5-layer architecture, repaired HUD Joystick Pad, facing-aware interaction priority, sequential missions, **0 analyzer issues**, and **245 passing automated tests** ensure high reliability.
- Verified live on **Infinix Hot 11S (`Infinix_X6812`)** alongside full Markdown documentation (`report.md`, `ppt.md`, `viva.md`) and `56.6 MB` release APK.

> **Thank You for Your Attention!**  
> *Maria, Azka & Jumaira • Supervised By: `[Supervisor Name]`*
