# HANDOFF.md — My Little Town: Pixel Days

Latest project status, completed features, current problems, next tasks, and exact continuation instructions for the next agent.

## 1. Current status (as of Phase 7 completion)

- Phase: 7 — Final Game Polish, Firebase Verification, Optimization,
  Testing & Android APK Delivery (COMPLETE).
- Project version: `1.0.0+1`
- Root: `D:\Little_Town`
- Git: initialized, branch `master`, latest commit pending
- Flutter: 3.47.9 (stable), Dart 3.13.7 at `D:\flutter`
- Java: OpenJDK 17.0.20 (Temurin)
- Android SDK: `D:\Android\Sdk` (platforms 34/35/36, build-tools 36.0.0)
- Git: 2.56.0.windows.4
- D drive free space: ~6.7 GB (tight — monitor before large builds)
- RAM: 4 GB (constrained — avoid parallel heavy processes)

## 2. Completed features

### Phase 1-6
All previous phases complete as documented in HANDOFF.md Phase 6 summary.
See `docs/PROJECT_STATUS.md` for full feature list.

### Phase 7 — Final Game Polish & Android APK Delivery (complete)
- **Settings feature** (`lib/features/settings/`): SettingsFeatureImpl with
  music volume, SFX volume, mute, vibration, language selection; persisted
  via Hive; SettingsScreen widget; wired into GameScreen _onSettings.
- **Main menu** (`lib/presentation/screens/start_menu_screen.dart`):
  New Game (confirmation when existing save exists), Continue Game
  (disabled when no save), Settings, Credits, version display,
  save status indicator.
- **Onboarding** (`lib/presentation/screens/onboarding_screen.dart`):
  4 tutorial pages (welcome, movement, farming basics, inventory &
  villagers); skippable; shown on first launch.
- **Audio Manager** (`lib/core/audio/audio_manager.dart`): Music/SFX
  volume, mute, play/stop music, play SFX; no audio assets bundled
  (documented as missing).
- **Firebase**: Prepared but NOT connected — requires user setup per
  `docs/FIREBASE_SETUP_GUIDE.md`.
- **Tests**: 147 unit tests all pass.
- **Analyze**: clean (0 errors).
- **Debug APK**: built successfully at
  `build/app/outputs/flutter-apk/app-debug.apk`.

### Task 01 — Animal Feeding, Eating & Product Production (complete)
- Species-specific food compatibility, real food selection/placement, walkable food spots, following-pet feeding priority, and visible eating animations/food consumption for all 10 species.
- Timed non-instant production (`egg`, `duck_egg`, `milk`, `goat_milk`, `raw_wool`, `angora_wool`), duplicate collection prevention, wool packaging, and full-bag capacity checks (`canFitAll`, `collectAnimalProduct`, `packWool`).
- Contextual mobile HUD quick-actions (feed chips, Place Food, Pet, Collect, Follow/Stay) and Hive persistence for animal states, timers, and trough `feedingStationCharges`.
- Tests: 194 unit tests + 9 widget tests pass; `flutter analyze` has 0 errors (3 pre-existing warning/info issues in `cooking_impl.dart` and `selling.dart`); debug APK rebuilt and installed in-place on Infinix X6812 without deleting save data.

### Task 02 — Character Beautification & Market Selling Bug Fix (complete)
- Fixed market selling bug across `Item`, `ItemRegistry`, `SellingFeatureImpl`, `ShopFeatureImpl`, `MarketScreen`, `InventoryScreen`, and `ShopScreen`: crop seeds, saplings, tools, equipment, seed bags, and special progression items are strictly protected from selling, while harvested crops, fruits, eggs, milk, wool, fish, and crafted goods sell cleanly.
- Added one-time Supermarket Farm Relief starter seeds (`seedRecoveryClaimed` in `PlayerSave`, `GameWorld.claimEmergencySeedRelief`) for saves that previously lost all seeds and coins.
- Unified and beautified the live gameplay character and customization preview via `StylizedCharacterRenderer`, adding `FaceShape` / `EyeStyle` / `EyebrowStyle` UI controls and contextual action animations (`idle`, `walking`, `running`, `hoe`, `plant`, `water`, `harvest`, `feed`, `collect`, `fish`, `interact`).
- Tests: 211 tests pass (`test/unit/` + `test/widget/`); `flutter analyze` has 0 errors (1 pre-existing unused-field warning in `cooking_impl.dart`).

### Task 03 — Complete Fruit Tree & Orchard System (complete)
- Implemented 7-stage orchard lifecycle (`sapling`, `young`, `growing`, `mature`, `flowering`, `fruiting`, `ripe`) for all 5 fruit tree species (`apple`, `cherry`, `orange`, `peach`, `mango`) with genuine watering acceleration, `spring`/`summer`/`winter` seasonal modifiers, bounds/spacing/obstacle placement validation (`OrchardManager.isValidPlantingPosition`, `GameWorld.plantSaplingAt`), and upgraded 2.5D species-distinct visuals.
- Integrated harvested fruit with full-bag safety (`canFitAll`), market selling (while saplings remain strictly protected), new fruit dishes (`food_cherry_tart`, `food_peach_cobbler`, `food_mango_smoothie`, plus `fruit_salad`), eating, storage, quests, contextual mobile HUD orchard actions (`GameHUD`, `GameScreen`), and complete Hive persistence (`orchard_system_test.dart`).
- Tests: 219 tests pass (`test/unit/` + `test/widget/`); `flutter analyze` has 0 errors (1 pre-existing unused-field warning in `cooking_impl.dart`).

### Task 04 — Interactive Building Interiors & Town Services (complete)
- Enforced single-building entry guard (`enterBuilding`), doorway prompt priority, one-tap HUD `Exit` control inside buildings (`GameHUD`), exact `exteriorReturnPosition` exit behavior for all 8 buildings (`farmhouse`, `general_store`, `supermarket`, `restaurant`, `hiring_office`, `town_bank`, `town_hospital`, `police_station`), and non-enterable neighbor houses (`villager_house_1..6`).
- Upgraded distinct interior floor/wall styling, furniture props, staff attendants, and unobstructed station layouts across every building (`building_interior.dart`), plus upgraded service UIs: `BankScreen`, `HospitalScreen`, `PoliceStationScreen`, `SupermarketScreen` (aisle targeting + tools/supplies), `RestaurantScreen` (expanded dishes + energy guard), and `HiringScreen` (payroll banner + full zone support).
- Tests: 227 tests pass (`test/unit/` + `test/widget/`); `flutter analyze` has 0 errors (1 pre-existing unused-field warning in `cooking_impl.dart`).

### Task 05 — Living Neighbourhood & Intelligent Community NPCs (complete)
- Added 11th resident (`npc_resident_hassan`), expanded schedules and social bench/market/garden routines across all 11 NPCs, added `Town & Work` dialogue topic + daily friendship cap + cycled non-repetitive greetings, Community Garden watering/blooming, NPC-to-NPC social chats, and 4 cooperative community quests (`registerCommunityQuests`), plus Hive persistence.

### Task 06 — Complete Daily Life & Home Routine System (complete)
- Implemented `hunger` and `hygiene` player needs alongside `energy` and `sleep`, expanded Farmhouse kitchen & bathroom interior stations (`farmhouse_fridge`, `farmhouse_counter`, `farmhouse_stove`, `farmhouse_sink`, `farmhouse_shower`, `farmhouse_bed`, `farmhouse_wardrobe`, `farmhouse_storage`), added cooking bag-capacity & eating/washing animations, responsive HUD needs pills, double-tap guards, and Hive persistence (`PlayerSave`).

### Final Update & Submission Package (complete)
- Tuned walk/run speeds (`48.0` / `74.0`), fixed `VirtualJoystick` HUD Pad release/cancel/reset behavior, added facing-weighted interaction targeting + multi-target chips, sequential daily missions (`story_day_1`..`story_day_6`), pre/post-sleep saves, 11 bundled WAV audio assets (`bgm_menu.wav`, `bgm_gameplay.wav`, `sfx_*.wav`) via `audioplayers`, Settings audio sliders, and Credits (`Maria, Azka, Jumaira`).
- Verified: `dart format lib test` (`138` files, 0 changed), `flutter analyze` (`No issues found!`), `flutter test` (`245 / 245` passing), and `flutter build apk --release` (`59,320,529` bytes / `56.6 MB`).
- Deliverables updated: `documentation/My_Little_Town_Project_Report.docx`, `documentation/My_Little_Town_Project_Report.pdf`, `documentation/My_Little_Town_Project_Presentation.pptx`, `documentation/Final_Test_Report.md`, `viva.md`.

## 3. Current problems / notes

- `flutter`/`dart` are NOT on PATH; always use full path `D:\flutter\bin\flutter.bat`.
- All 30 test suites (26 unit + 4 widget = 245 tests) pass cleanly.
- Firebase stays offline-first via Hive (`android/app/google-services.json` has no matching Android client for `dev.mylittletown.my_little_town`, so `com.google.gms.google-services` Gradle plugin is kept disabled in `android/app/build.gradle.kts`).
- Physical device (`Infinix_X6812`) verified the final `56.6 MB` HUD-Joystick-Pad release APK via USB ADB (`adb -s 076703322A002096 install -r` preserving Hive saves, COLD launch `2246 ms`, PID `31249`, live Start Menu & GameWorld HUD Joystick Pad verified).
- Procedural artwork & synthesized WAV assets are used throughout.

## 4. Optional future backlog

1. Firebase cloud save connection (user project setup)
2. Storage chests expansion
3. Festivals, achievements

## 5. Important commands

```
D:\flutter\bin\flutter.bat pub get
D:\flutter\bin\flutter.bat analyze
D:\flutter\bin/flutter.bat test test/unit/
D:\flutter\bin\dart.bat format .
D:\flutter\bin/flutter.bat build apk --debug
```

## 6. Exact continuation instructions

1. Open `D:\Little_Town` in your editor/terminal.
2. Confirm git is on `master` and working tree is clean: `git status`
3. Read `docs/report.md`, `docs/ppt.md`, and `viva.md`.
4. Use full path `D:\flutter\bin/flutter.bat` for all Flutter/Dart commands.
5. Continue with next subsystem (e.g., storage, festivals, achievements).
6. Run `dart format .`, `flutter analyze` (clean, 0 errors),
   `flutter test` (all pass).
7. Update `docs/report.md`, `docs/ppt.md`, and `HANDOFF.md`.
8. Commit with a descriptive message; never commit secrets.
9. Report to the user: what completed, what runs, build result, what's
   missing, next prompt.

## 7. Git state

```
git log --oneline -5
git status --short
```

Latest commit: Phase 6 complete advanced gameplay & Firebase cloud save

## 8. For the user — summary

1. What was completed: Phase 7 — Final Game Polish & Android APK Delivery.
   The game now has: settings screen with persistence, main menu with New
   Game/Continue/Settings/Credits, onboarding tutorial, audio manager,
   Firebase integration prepared, debug APK built. 147 unit tests pass,
   analyze is clean, debug APK builds successfully.

2. What you can run right now: `D:\flutter\bin/flutter.bat run` (launches
   the game on a connected device/emulator). The APK will be at
   `build\app\outputs/flutter-apk/app-debug.apk`.

3. Android build: `D:\flutter\bin/flutter.bat build apk --debug` — succeeded.
   APK located at `build/app/outputs/flutter-apk/app-debug.apk`.

4. Firebase setup required: To enable cloud save, create a Firebase project, register Android app (package: `dev.mylittletown.my_little_town`), run `flutterfire configure`, place matching `google-services.json` in `android/app/`, enable Anonymous Authentication, create Firestore, and deploy `firebase/firestore.rules`.

5. Widget test compilation issue: The Flutter SDK environment has an issue
   resolving `flutter_test` package. Unit tests (147) all pass. Widget
   tests may need Flutter SDK repair or environment fix.

6. Still missing: real device testing, Firebase connection, audio assets,
   storage system, festivals, achievements.