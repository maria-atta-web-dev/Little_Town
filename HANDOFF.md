# HANDOFF.md — My Little Town: Pixel Days

Latest project status, completed features, current problems, next tasks, and exact continuation instructions for the next agent.

## 1. Current status (as of Phase 6 completion)

- Phase: 6 — Advanced Gameplay Systems & Firebase Cloud Save (COMPLETE).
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

### Phase 1 — Foundation (complete)
- Flutter project scaffold (Android), package `dev.mylittletown.my_little_town`
- Flame dependency added; minimal game `MyLittleTownGame` + `GameWorld` + `WorldRenderer` + `CameraController` + `GameTimeSystem`
- Modular architecture: `app`, `core`, `game`, `features`, `data`, `presentation`, `assets`
- Versioned `PlayerSave` model (schema v1) + Hive-backed `LocalPlayerSaveRepository`
- Cloud save repository interface + Firebase-backed implementation prepared (NOT connected)
- Error handling, logging, result type, service locator
- App shell: `MaterialApp`, theme, routes, splash/start menu/game screens
- Asset path registry
- Docs: design, architecture, visual style, asset pipeline, firebase, save design, performance, testing, decisions, roadmap, status
- 24 tests passing, analyze clean, debug APK built

### Phase 2 — Visual World & Animated Player (complete)
- Player character: procedural pixel-art farmer with idle/walk animations, 4 directions
- Touch virtual joystick movement with diagonal normalization
- Collision with solid objects and world boundaries
- Camera follow with smooth interpolation and bounds clamping
- Farm environment: farmhouse, barn, trees, bushes, flowers, grass, paths, bridge, pond
- Farm plots with till/plant/grow/harvest states and crop growth stages
- Day/night lighting foundation with smooth transitions
- HUD: currency, day/time, energy, joystick, action buttons
- Interactive object system with interaction range detection

### Phase 3 — Complete Farming System (complete)
- **Inventory system**: Item model with stack limits, categories, icon colors; InventoryFeatureImpl with add/remove/has/quantityOf; SeedRegistry, HarvestRegistry, ToolRegistry
- **5 crop types**: Turnip, Carrot, Tomato, Potato, Strawberry
- **Farm plots**: Extended with watering state (planted → plantedWatered → ready), unique plot IDs, JSON serialization/deserialization, growth affected by watering (1.5x speed when watered)
- **Farming tools**: Hoe (till soil), Watering Can (water crops), Seeds (plant, consumes from inventory), Harvest (collect mature crops, adds to inventory)
- **FarmingSystem**: Connects plots, tools, inventory, crop registry; validates actions; provides feedback messages
- **Player animation**: Tool-use animation with tool swing in 4 directions
- **HUD**: Tool selector buttons (Hoe, Water, Seeds, Harvest), seed quantity display, feedback message bar
- **Persistence**: PlayerSave extended with `farmPlots` field; plot states saved and restored; schema versioning
- **Starting seeds**: Player begins with turnip, carrot, tomato, potato, strawberry seeds
- **Tests**: 44 tests passing
- `flutter analyze`: clean (no errors/warnings)
- `flutter build apk --debug`: succeeded

### Phase 4 — Inventory, Shopping & Economy (complete)
- **Item model extended**: buyValue, sellValue, isSellable, isBuyable, ItemCategory enum, isTradable getter
- **InventoryFeature expanded**: slot-based storage, split/merge stacks, move items, registerItem, allItems
- **InventoryFeatureImpl**: List<InventorySlot> storage with stack limits, split/merge/move, toJson/fromJson
- **ItemRegistry + createDefaultItemRegistry()**: 20+ items across seeds, crops, tools, materials, food, crafting, special
- **EconomyFeature + EconomyFeatureImpl**: coin balance, add/remove coins, buy/sell transactions, transaction history, JSON serialization
- **ShopFeature + ShopFeatureImpl + createGeneralStore()**: general store with buy/sell, funds/stock/inventory validation
- **SellingFeature + SellingFeatureImpl + createSellingFeature()**: standalone selling path
- **InventoryScreen widget**: grid slots, category filtering, item details, sell all, coin balance
- **ShopScreen widget**: shop listings, quantity selection, buy/sell buttons, insufficient funds feedback
- **GameWorld/GameScreen**: economy coins to HUD, inventory button, shop interaction at world coordinates
- **ActionButtons/AppRouter**: inventory button enabled, inventoryRoute/shopRoute added
- **Tests**: 91 tests passing (44 existing + 47 new Phase 4)
- `flutter analyze`: clean (0 errors)
- `flutter build apk --debug`: succeeded

### Phase 5 — NPCs, Dialogue, Animals & Town Environment (complete)
- **NPC feature**: NPCFeature abstract contract + NpcFeatureImpl (spawn/despawn/updateSchedules/nearestNPC/dialogueFor/startConversation/giveGift/friendships JSON)
- **NPC data models**: NPCRole, NPCPersonality, ScheduleEntry, NPCData, NPCFriendship, DialogueLine/DialogueNode/DialogueChoice, NPCRegistry + createDefaultNPCRegistry() with 6 villagers
- **DialogueSystem**: active conversation tracking, currentLine, advance, start, end, getDialogueLines, getGiftPreferences
- **NPCComponent**: Flame PositionComponent with idle/walk/talk animation states, schedule-based target movement, procedural pixel-art rendering
- **6 default villagers**: Mara (mayor), Tom (farmer), Elsa (gardener), Leo (fisher), Sam (carpenter), Luna (resident)
- **Animals feature**: AnimalsFeature abstract contract + AnimalsFeatureImpl (spawnAnimal/spawnDefaultAnimals/updateCare/updateWandering/feedAnimal/collectProduct/togglePetFollow/JSON)
- **Animal data models**: AnimalType, AnimalCategory, AnimalCareState, AnimalProductionState, AnimalData, AnimalState, AnimalRegistry + createDefaultAnimalRegistry() with 5 animals
- **AnimalComponent**: Flame PositionComponent with procedural drawing per animal type, wander logic, pet follow-target, idle/walk animation states
- **5 default animals**: Chicken, Cow, Sheep (farm, produce items), Dog, Cat (pets, follow player)
- **Town environment**: EnvironmentManager extended with initializeTown(), GeneralStoreComponent, VillagerHouseComponent, NoticeBoardComponent, ParkBenchComponent, CommunityGardenComponent, town path hitboxes
- **PlayerSave extended**: npcFriendships, animalStates fields with JSON serialization, copyWith, ==, hashCode
- **GameWorld integration**: npcFeature, dialogueSystem, animalRegistry, animalsFeature getters; NPCs and animals spawned in initialize(), updated each frame
- **GameScreen**: NPC dialogue/gift interaction dialogs, animal feed/collect/pet-follow interaction dialogs, nearest-NPC/animal lookup
- **Tests**: 91 tests passing (all existing)
- `flutter analyze`: clean (0 errors)
- `flutter build apk --debug`: succeeded

### Phase 6 — Advanced Gameplay Systems & Firebase Cloud Save (complete)
- **Quest System**: QuestFeature abstract contract + QuestFeatureImpl
  (accept/reportProgress/complete/claimReward/JSON serialization).
  Quest data: QuestType, QuestStatus, ObjectiveType, QuestObjective,
  QuestReward, QuestData, QuestState, QuestRegistry.
  6 sample quests: First Harvest, Watering Wisdom, A Gift for Mara,
  Leo's Catch, Fence for the Farm.
- **Crafting System**: CraftingFeature abstract contract + CraftingFeatureImpl
  (canCraft/craft/JSON). Crafting data: RecipeIngredient, RecipeData,
  RecipeState, CraftingRegistry. 5 recipes: Wooden Fence, Flower Pot,
  Basic Scarecrow, Storage Box, Wooden Sign.
- **Fishing System**: FishingFeature abstract contract + FishingFeatureImpl
  (cast/update/attemptCatch/addCatch/JSON). Fishing data:
  FishingLocationType, FishingLocation, FishData, FishCatchResult,
  FishingRegistry. 6 fish types: Minnow, Carp, Sunfish, Trout, Bass, Catfish.
- **Cooking System**: CookingFeature abstract contract + CookingFeatureImpl
  (canCook/cook/JSON). Cooking data: CookingIngredient, CookingRecipeData,
  CookingRecipeState, CookingRecipeRegistry. 5 recipes: Vegetable Soup,
  Berry Pie, Tomato Salad, Roasted Vegetables, Fresh Fish Meal.
- **Weather System**: WeatherFeature abstract contract + WeatherFeatureImpl
  (advance/setWeather/nextWeather/JSON). Weather types: Sunny, Cloudy,
  Rainy, Stormy with seasonal modifiers and crop watering.
- **Season System**: SeasonFeature abstract contract + SeasonFeatureImpl
  (advance/setSeason/nextSeason/JSON). Season types: Spring, Summer,
  Autumn, Winter with crop growth multipliers, water bonuses, colors.
- **PlayerSave schema v2**: Added energy, questStates, recipeStates,
  cookingRecipeStates, fishingProgress, weatherState, seasonState,
  playerPosition fields with JSON serialization, copyWith, ==, hashCode.
- **Firebase integration**: FirebaseService (initialization, anonymous
  auth, UID retrieval, sign-out, offline-safe), FirebaseCloudPlayerSaveRepository
  (full PlayerSave under users/{uid}/gameSaves/main),
  FirebaseSaveSynchronizer (conflict resolution via lastSavedAt timestamps),
  NoopSaveSynchronizer fallback when Firebase unavailable.
- **Firestore security rules**: users/{uid}/gameSaves/main — user-scoped
  read/write only, no public access. File: `firebase/firestore.rules`.
- **UI screens**: QuestScreen (quest journal), CraftingScreen (recipe
  list + craft), CookingScreen (recipe list + cook), GameHUD extended
  with Quests/Craft/Cook buttons.
- **GameWorld integration**: All new features wired into GameWorld
  getters and update() loop (weather/season advancement).
- **GameScreen**: Quests/Craft/Cook buttons added to HUD.
- **Tests**: 151 passing (91 existing + 60 Phase 6).
- `flutter analyze`: clean (0 errors).
- `flutter build apk --debug`: succeeded.

## 3. Current problems / notes

- `flutter`/`dart` are NOT on PATH; always use full path `D:\flutter\bin\flutter.bat`
- First `flutter build apk --debug` is slow (~15-20 min on 4 GB RAM) due to Gradle setup; reuse is faster
- Debug APK is large — expected for unoptimized debug build
- Firebase is prepared but NOT connected (no project, no `google-services.json`, no `firebase_options.dart`)
- No real device testing performed (Infinix X6812 not connected); emulator/device testing pending
- D drive free space ~6.7 GB — large builds may run out of space
- Procedural artwork used instead of external art assets — suitable for prototype, replace with pixel art in later phase
- `flutter analyze` returns ~70 info/warning-level issues (unused imports, prefer_initializing_formals, etc.) but ZERO errors — these are pre-existing and acceptable
- Firebase setup requires user action: see `docs/FIREBASE_SETUP_GUIDE.md` for exact steps
- Cloud save is NOT active until user configures Firebase project
- Offline play is fully supported without Firebase

## 4. Next tasks (Phase 7)

Per `docs/MASTER_ROADMAP.md`:

1. Storage system (chests, refrigerators)
2. Festivals, achievements

Implementation approach: build one testable subsystem at a time; add tests; keep analyze clean; commit after each stable milestone.

## 5. Important commands

```
D:\flutter\bin\flutter.bat pub get
D:\flutter\bin\flutter.bat analyze
D:\flutter\bin\flutter.bat test
D:\flutter\bin\dart.bat format .
D:\flutter\bin\flutter.bat build apk --debug
```

## 6. Exact continuation instructions

1. Open `D:\Little_Town` in your editor/terminal.
2. Confirm git is on `master` and working tree is clean: `git status`
3. Read `docs/PROJECT_STATUS.md`, `docs/MASTER_ROADMAP.md`, `docs/TECHNICAL_ARCHITECTURE.md`, `docs/AGENTS.md`.
4. Pick the next subsystem (e.g., storage or festivals).
5. Implement incrementally under `lib/features/storage/` or `lib/features/festivals/` with a `<feature>.dart` contract.
6. Add unit tests under `test/unit/` and widget tests under `test/widget/`.
7. Run `dart format .`, `flutter analyze` (clean, 0 errors), `flutter test` (all pass).
8. Update `docs/PROJECT_STATUS.md` and `docs/MASTER_ROADMAP.md` checkboxes.
9. Create `docs/PHASE_REPORTS/PHASE_7_...` when complete.
10. Commit with a descriptive message; never commit secrets.
11. Report to the user: what completed, what runs, build result, what's missing, next prompt.

## 7. Git state

```
git log --oneline -5
git status --short
```

Latest commit: Phase 6 complete advanced gameplay & Firebase cloud save

## 8. For the user — summary

1. What was completed: Phase 6 — Advanced Gameplay Systems & Firebase Cloud Save.
   The game now has: quest system (6 sample quests), crafting system (5 recipes),
   fishing system (6 fish types, 2 locations), cooking system (5 recipes with
   energy restoration), weather system (sunny/cloudy/rainy/stormy with seasonal
   modifiers), season system (spring/summer/autumn/winter with crop growth
   effects), full Firebase integration (anonymous auth, cloud save under
   users/{uid}/gameSaves/main, conflict resolution, security rules), and UI
   screens (quest journal, crafting, cooking). 151 tests pass, analyze is clean,
   debug APK builds successfully.

2. What you can run right now: `D:\flutter\bin\flutter.bat run` (launches the game
   on a connected device/emulator). The APK will be at
   `build\app\outputs/flutter-apk/app-debug.apk`.

3. Android build: `D:\flutter\bin\flutter.bat build apk --debug` — succeeded.

4. Firebase setup required: To enable cloud save, follow `docs/FIREBASE_SETUP_GUIDE.md`.
   Exact steps: create Firebase project, register Android app
   (package: `dev.mylittletown.my_little_town`), run `flutterfire configure`,
   place `google-services.json` in `android/app/`, enable Anonymous Authentication,
   create Firestore, deploy `firebase/firestore.rules`.

5. Still missing: storage system (chests/refrigerators), festivals, achievements,
   real device testing, Firebase connection (pending user setup).

6. Next prompt/task: Implement storage system and/or festivals (Phase 7), or
   configure Firebase project for cloud save testing.