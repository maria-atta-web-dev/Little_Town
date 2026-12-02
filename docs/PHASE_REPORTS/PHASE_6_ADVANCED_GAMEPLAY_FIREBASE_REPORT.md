# Phase 6 Advanced Gameplay Systems & Firebase Cloud Save Report — My Little Town: Pixel Days

> This report documents Phase 6: implementing quests, crafting, fishing,
> cooking, weather, seasons, PlayerSave schema v2, Firebase integration,
> and related UI screens.

## 1. Project directory

- Absolute project root: `D:\Little_Town`
- Project name: `my_little_town`
- Package name: `dev.mylittletown.my_little_town`

## 2. What was implemented

### Quest System

- **QuestFeature abstract contract** (quests_impl.dart): `registry`, `activeQuests`,
  `completedQuests`, `questState(questId)`, `acceptQuest(questId)`,
  `reportProgress(questId, objectiveType, [amount])`, `completeQuest(questId)`,
  `claimReward(questId)`, `questStatesToJson()`, `questStatesFromJson(json)`.
- **QuestFeatureImpl**: Concrete implementation tracking `Map<String, QuestState>`
  for active/completed quests; validates objectives, handles reward claiming.
- **Quest data models** (quest_data.dart):
  - `QuestType`: farming, crafting, fishing, villagerRequest, collection, custom
  - `QuestStatus`: available, active, completed, claimed, failed
  - `ObjectiveType`: harvestItem, waterCrops, giveGift, catchFish, craftItem,
    cookItem, talkToNPC, collectProduct
  - `QuestObjective`: `type`, `targetId`, `targetAmount`, `currentAmount`, `isComplete`
  - `QuestReward`: `coins`, `itemId`, `itemQuantity`, `friendshipNpcId`,
    `friendshipPoints`
  - `QuestData`: `id`, `title`, `description`, `type`, `objectives`,
    `reward`, `prerequisiteQuestId`, `unlockDay`
  - `QuestState`: `questId`, `status`, `objectiveStates`, `claimedAt`
  - `QuestRegistry`: `questById(id)`, `allQuests`, `createDefaultQuestRegistry()`
- **6 sample quests**:
  - First Harvest (farming, harvest 5 crops)
  - Watering Wisdom (farming, water 10 crops)
  - A Gift for Mara (villagerRequest, give gift to Mara)
  - Leo's Catch (fishing, catch 3 fish)
  - Fence for the Farm (crafting, craft Wooden Fence)
  - Friendly Villager (villagerRequest, talk to 3 NPCs)

### Crafting System

- **CraftingFeature abstract contract** (crafting_impl.dart): `registry`,
  `recipes`, `recipeState(recipeId)`, `canCraft(recipeId)`, `craft(recipeId)`,
  `recipeStatesToJson()`, `recipeStatesFromJson(json)`.
- **CraftingFeatureImpl**: Tracks `Map<String, RecipeState>`; validates
  ingredient availability before crafting; consumes ingredients, adds output.
- **Crafting data models** (crafting_data.dart):
  - `RecipeIngredient`: `itemId`, `quantity`
  - `RecipeData`: `id`, `name`, `description`, `ingredients`, `outputItemId`,
    `outputQuantity`, `craftTimeSeconds`, `unlockRequirement`
  - `RecipeState`: `recipeId`, `unlocked`, `timesCrafted`
  - `CraftingRegistry`: `recipeById(id)`, `allRecipes`, `createDefaultCraftingRegistry()`
- **5 crafting recipes**:
  - Wooden Fence (wood ×10)
  - Flower Pot (clay ×5)
  - Basic Scarecrow (wood ×15, wheat ×5)
  - Storage Box (wood ×20)
  - Wooden Sign (wood ×5)

### Fishing System

- **FishingFeature abstract contract** (fishing_impl.dart): `location(id)`,
  `locations`, `fishCaught(fishId)`, `cast(locationId)`,
  `update(dt)`, `attemptCatch()`, `addCatch(fishId)`, `fishingProgressToJson()`,
  `fishingProgressFromJson(json)`.
- **FishingFeatureImpl**: `FishingState` enum (idle, casting, waiting,
  biting, caught, none); cast timer, bite timer, catch attempt logic with
  difficulty-based success chance; tracks fish caught counts.
- **Fishing data models** (fishing_data.dart):
  - `FishingLocationType`: pond, river, lake, ocean
  - `FishingLocation`: `id`, `name`, `type`, `position`, `fishIds`,
    `unlockRequirement`
  - `FishData`: `id`, `name`, `rarity`, `sellValue`, `catchDifficulty`,
    `minSeason`, `maxSeason`, `weatherPreferences`, `timePreferences`
  - `FishCatchResult`: `success`, `fishData`, `message`
  - `FishingRegistry`: `locationById(id)`, `fishById(id)`, `allLocations`,
    `allFish`, `createDefaultFishingRegistry()`
- **6 fish types**: Minnow (common), Carp (common), Sunfish (uncommon),
  Trout (rare), Bass (rare), Catfish (legendary)
- **2 fishing locations**: Pond (Minnow/Carp/Sunfish), River (Trout/Bass/Catfish)

### Cooking System

- **CookingFeature abstract contract** (cooking_impl.dart): `registry`,
  `recipes`, `recipeState(recipeId)`, `canCook(recipeId)`, `cook(recipeId)`,
  `recipeStatesToJson()`, `recipeStatesFromJson(json)`.
- **CookingFeatureImpl**: Tracks `Map<String, CookingRecipeState>`; validates
  ingredients; consumes ingredients, adds output dish, restores player energy.
- **Cooking data models** (cooking_data.dart):
  - `CookingIngredient`: `itemId`, `quantity`
  - `CookingRecipeData`: `id`, `name`, `description`, `ingredients`,
    `outputItemId`, `outputQuantity`, `energyRestored`, `cookTimeSeconds`,
    `unlockRequirement`
  - `CookingRecipeState`: `recipeId`, `unlocked`, `timesCooked`
  - `CookingRecipeRegistry`: `recipeById(id)`, `allRecipes`,
    `createDefaultCookingRecipeRegistry()`
- **5 cooking recipes**: Vegetable Soup, Berry Pie, Tomato Salad,
  Roasted Vegetables, Fresh Fish Meal (each restores energy)

### Weather System

- **WeatherFeature abstract contract** (weather.dart): `currentWeather`,
  `weatherData`, `advance(secondsOfDay)`, `setWeather(type)`,
  `nextWeather(secondsOfDay)`, `weatherToJson()`, `weatherFromJson(json)`,
  `shouldWaterCrops()`.
- **WeatherFeatureImpl**: Cycles through weather types based on time of day
  and season; Rainy/Stormy auto-water crops; `shouldWaterCrops()` for farming
  integration.
- **Weather types**: Sunny, Cloudy, Rainy, Stormy with seasonal modifiers.

### Season System

- **SeasonFeature abstract contract** (seasons.dart): `currentSeason`,
  `seasonData`, `advance(day)`, `setSeason(type)`,
  `nextSeason(day)`, `seasonToJson()`, `seasonFromJson(json)`,
  `cropGrowthMultiplier()`, `waterBonus()`.
- **SeasonFeatureImpl**: Advances season per day; provides growth multipliers
  and watering bonuses per season.
- **Season types**: Spring, Summer, Autumn, Winter.

### PlayerSave schema v2 (player_save.dart)

- Added fields: `energy`, `questStates`, `recipeStates`,
  `cookingRecipeStates`, `fishingProgress`, `weatherState`, `seasonState`,
  `playerPosition`
- All fields with JSON serialization (`toJson`/`fromJson`), `copyWith`, `==`,
  `hashCode`
- Schema version bumped from v1 to v2
- App constant `kPlayerSaveSchemaVersion = 2`

### Firebase integration

- **FirebaseService** (core/services/firebase_service.dart): `initialize()`,
  `isInitialized`, `signInAnonymously()`, `currentUid`, `isAuthenticated`,
  `signOut()`, offline-safe guards.
- **FirebaseCloudPlayerSaveRepository** (data/repositories/): Full PlayerSave
  upload/download under `users/{uid}/gameSaves/main` in Firestore.
- **FirebaseSaveSynchronizer** (data/synchronization/save_synchronizer.dart):
  `SaveSynchronizer` interface + `FirebaseSaveSynchronizer` impl with
  conflict resolution via `lastSavedAt` timestamps + `NoopSaveSynchronizer`
  fallback when Firebase unavailable.
- **Firestore security rules** (firebase/firestore.rules): `users/{uid}/gameSaves/main`
  — user-scoped read/write only, no public access.
- **FIREBASE_SETUP_GUIDE.md**: Step-by-step setup instructions.

### UI screens

- **QuestScreen** (presentation/screens/quest_screen.dart): Quest journal
  with status grouping (available/active/completed/claimed), progress bars,
  claim reward buttons.
- **CraftingScreen** (presentation/screens/crafting_screen.dart): Recipe list
  with ingredient requirements, craft buttons, insufficient ingredient feedback.
- **CookingScreen** (presentation/screens/cooking_screen.dart): Recipe list
  with energy restoration values, cook buttons.
- **GameHUD** (presentation/screens/widgets/game_hud.dart): Extended with
  Quests/Craft/Cook icon buttons.

### Game integration

- **GameWorld** (game/world/game_world.dart): All new feature getters
  (`questFeature`, `craftingFeature`, `fishingFeature`, `cookingFeature`,
  `weatherFeature`, `seasonFeature`); weather/season advancement in `update()`.
- **GameScreen** (presentation/screens/game_screen.dart): Quests/Craft/Cook
  buttons wired to HUD callbacks; screens opened via `Navigator.push`.

## 3. What works

- Game launches from splash → start menu → game screen.
- Player walks, farms, harvests crops into inventory.
- NPCs spawn at home locations, follow daily schedules; dialogue and gifting work.
- Animals spawn at farm locations, wander, care/production cycles work; pets follow player.
- Town buildings rendered (general store, villager houses, notice board, bench, garden).
- Quests: accept, report progress, complete, claim rewards; 6 sample quests.
- Crafting: check ingredients, craft items, consume from inventory, add output.
- Fishing: cast at pond/river, wait for bite, attempt catch, add fish to inventory.
- Cooking: check ingredients, cook dishes, restore player energy.
- Weather: cycle through Sunny/Cloudy/Rainy/Stormy; Rainy/Stormy auto-water crops.
- Seasons: advance per day; crop growth multipliers and water bonuses.
- PlayerSave schema v2 with all new fields persisted and restored.
- Firebase init/auth/cloud save prepared (offline-first; Noop fallback when unavailable).
- Firestore security rules user-scoped.
- UI screens: Quest/Craft/Cook journals with HUD buttons.
- 151 unit tests all pass.
- `flutter analyze`: clean (0 errors).
- `dart format .`: applied (22 files formatted).
- `flutter build apk --debug`: succeeded.

## 4. Test breakdown

| Test category | Count |
|---------------|-------|
| Existing tests (Phase 1-5) | 91 |
| Phase 6-specific tests | 60 |
| **Total** | **151** |

## 5. What remains incomplete

- Storage system (chests, refrigerators) — Phase 7
- Festivals — Phase 7
- Achievements — Phase 7
- Real device testing on Infinix X6812
- Firebase cloud save connection (requires user setup per FIREBASE_SETUP_GUIDE.md)
- Audio system
- External pixel art assets (procedural placeholders used)
- Phase 6 unit tests added (quest_test, crafting_test, fishing_test,
  cooking_test, player_save_test, weather_test, season_test)

## 6. Controls and how to test

1. Launch the game: `D:\flutter\bin/flutter.bat run`.
2. Start game from the start menu.
3. Walk around farm, till soil, plant crops, water, harvest.
4. Walk to town, talk to NPCs, give gifts, build friendship.
5. Care for animals (feed, collect products, toggle pet follow).
6. Open Quests from HUD, accept quests, report progress, claim rewards.
7. Open Crafting from HUD, check ingredients, craft items.
8. Walk to pond/river, fish, catch fish, add to inventory.
9. Open Cooking from HUD, cook dishes, restore energy.
10. Observe weather changes and season progression affecting crops.

## 7. Performance observations

- All new systems use lightweight Maps/Lists; no heavy allocations per frame.
- Weather/season advancement O(1) per day tick.
- Quest/crafting/cooking validation O(ingredients) per action.
- Fishing cast/update/attemptCatch O(1) per frame.
- Designed for 4 GB RAM Android device; no measurable frame drops expected.

## 8. Tests and build results

- Tests: 151 total, all passing.
- `flutter analyze`: clean (0 errors).
- `dart format .`: applied (22 files formatted).
- `flutter build apk --debug`: succeeded.

## 9. Known bugs

- None known at this time.

## 10. Recommended next steps

- Implement storage system (Phase 7).
- Implement festivals and achievements (Phase 7).
- Real device testing on Infinix X6812.
- Configure Firebase project per FIREBASE_SETUP_GUIDE.md for cloud save testing.

## 11. Environment details

- OS: Windows 11
- Flutter: 3.47.9 (stable), Dart 3.13.7 at `D:\flutter`
- Java: OpenJDK 17.0.20 (Temurin)
- Android SDK: `D:\Android\Sdk`
- Git: 2.56.0.windows.4
- RAM: 4 GB (constrained)

## 12. Git state

- Git initialized at `D:\Little_Town`, branch `master`.
- Phase 6 changes pending commit.

## 13. Instructions for another AI agent

1. Open `D:\Little_Town`. Confirm git on `master`, working tree clean
   (`git status`).
2. Read `AGENTS.md`, `HANDOFF.md`, `docs/PROJECT_STATUS.md`,
   `docs/MASTER_ROADMAP.md`, `docs/TECHNICAL_ARCHITECTURE.md`.
3. Use full path `D:\flutter\bin/flutter.bat` for all Flutter/Dart commands.
4. Continue with Phase 7 (Storage, Festivals, Achievements).
5. Run `dart format .`, `flutter analyze` (clean), `flutter test` (all pass).
6. Update `docs/PROJECT_STATUS.md`, `docs/MASTER_ROADMAP.md`, create
   `docs/PHASE_REPORTS/PHASE_7_...`.
7. Commit with a descriptive message; never commit secrets.
