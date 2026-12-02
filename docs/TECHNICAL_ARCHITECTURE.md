# Technical Architecture — My Little Town: Pixel Days

## 1. Overview

The project follows a layered architecture:

```
UI (presentation) -> Game (Flame) -> Systems/World
                -> Data (models, repositories, sync) -> Storage (Hive / Firebase)
                Core (constants, errors, logging, result, service locator)
```

## 2. Layer responsibilities

- **app**: MaterialApp composition, theme, routes, app config.
- **core**: cross-cutting primitives (constants, exceptions, logger, result,
  service locator).
- **game**: Flame game instance, world, renderer, camera, time system.
- **features**: feature module boundaries with contracts and implementations.
- **data**: save model, local/cloud repositories, synchronization.
- **presentation**: screens and widgets hosting the game/UI.

## 3. Dependency direction

Screens and gameplay may depend on core + data interfaces. Game code depends on
Flame. Data depends on Hive/Firebase interfaces only. Firebase is never
referenced directly from gameplay.

## 4. Phase 1 implementation notes

- Local persistence uses Hive with a JSON string box value.
- Save model carries schemaVersion, timestamps and playerId.
- Cloud repository prepared behind `CloudPlayerSaveRepository`.
- No real Firebase project is connected yet.

## 5. Phase 2 implementation notes

- **Player**: `PlayerComponent` (procedural pixel art, idle/walk animation,
  4 directions) + `PlayerMovementController` (touch joystick, diagonal
  normalization, AABB collision, world bounds, interaction range).
- **Environment**: `EnvironmentManager` with `WorldObject` subclasses
  (Farmhouse, Barn, Tree, Bush, Flower, GrassPatch, Water, Path, Bridge).
- **Farming**: `FarmPlotComponent` (till/plant/grow/harvest states, crop
  growth stages) + `FarmPlotGrid` (6x4 plot grid).
- **Camera**: `DefaultCameraController` (smooth lerp follow, bounds clamping).
- **Rendering**: `WorldRenderer` (day/night sky color transitions, ground).
- **HUD**: Flutter widgets overlaid on `GameWidget` via `Stack`.

## 6. Phase 3 implementation notes

- **Inventory**: `Item` model (id, name, category, stackLimit, iconColor),
  `InventoryFeatureImpl` (add/remove/has/quantityOf/clear/setQuantity),
  `SeedRegistry`, `HarvestRegistry`, `ToolRegistry`.
- **Crops**: `CropData` (id, name, seedItemId, harvestItemId, growthStages,
  stageColors, growTimeSeconds, sellPrice, description), `CropRegistry`,
  `createDefaultCropRegistry()` with 5 crops.
- **Farm plots**: Extended `FarmPlotComponent` with watering state
  (`plantedWatered`), unique `plotId`, JSON serialization/deserialization,
  growth rate modified by watering (1.5x when watered).
- **Farming tools**: `ToolType` enum (none, hoe, wateringCan, seeds, harvest),
  `SelectedTool`, `FarmingSystem` connecting plots/tools/inventory/crop registry.
- **Player**: Added `toolUse` animation state with tool swing in 4 directions.
- **HUD**: Tool selector buttons, seed quantity display, feedback message bar.
- **Persistence**: `PlayerSave` extended with `farmPlots` field
  (`List<Map<String, dynamic>>`), schema versioning maintained.

## 7. Phase 4 implementation notes

- **Item model extended**: `buyValue`, `sellValue`, `isSellable`,
  `isBuyable`, `ItemCategory` enum (seed, crop, tool, material, food,
  crafting, special), `isTradable` getter.
- **InventoryFeature contract expanded**: slot-based storage,
  split/merge stacks, move items, `registerItem`, `allItems`.
- **InventoryFeatureImpl**: `List<InventorySlot>` internal storage with
  stack-limit enforcement, `add`/`remove`/`has`/`quantityOf`/`split`/`move`/
  `mergeStacks`/`setQuantity`, JSON `toJson`/`fromJson`.
- **ItemRegistry + createDefaultItemRegistry()**: 20+ items across seeds,
  crops, tools, materials, food, crafting, special categories with
  buy/sell values.
- **EconomyFeature + EconomyFeatureImpl**: coin balance, add/remove coins,
  buy/sell transactions, `Transaction` + `TransactionType` history,
  JSON serialization.
- **ShopFeature + ShopFeatureImpl + createGeneralStore()**: general store
  listings with buy/sell prices, stock validation, funds checking,
  inventory capacity checks, sell using listing price or registry sellValue.
- **SellingFeature + SellingFeatureImpl + createSellingFeature()**: standalone
  selling path independent of shop UI.
- **Presentation**: `InventoryScreen` (grid slots, category filter,
  item details, sell all, coin balance), `ShopScreen` (listings, quantity
  selection, buy/sell buttons, insufficient funds feedback).
- **Game integration**: `GameWorld` owns EconomyFeatureImpl, ItemRegistry,
  SellingFeatureImpl, ShopFeatureImpl (lazy-init). `GameScreen` wires
  economy coins to HUD, inventory button opens InventoryScreen.

## 8. Phase 5 implementation notes

- **NPC feature**: `NpcFeature` abstract contract + `NpcFeatureImpl`
  (spawn/despawn/updateSchedules/nearestNPC/dialogueFor/startConversation/
  giveGift/friendships JSON). Uses `NPCRegistry` for NPC data definitions.
- **NPC data models**: `NPCRole`, `NPCPersonality`, `ScheduleEntry`,
  `NPCData`, `NPCFriendship`, `DialogueLine`/`DialogueNode`/`DialogueChoice`,
  `NPCRegistry` + `createDefaultNPCRegistry()` with 6 villagers.
- **DialogueSystem**: Tracks active conversation (`_currentNpcId`,
  `_currentNodeId`, `_lineIndex`), provides `currentLine`, `advance()`,
  `start()`, `end()`, `getDialogueLines()`, `getGiftPreferences()`.
- **NPCComponent**: Flame `PositionComponent` subclass with idle/walk/talk
  animation states, schedule-based target movement via `setTarget()`,
  procedural pixel-art rendering per NPC type.
- **6 default villagers**: Mara (mayor), Tom (farmer), Elsa (gardener),
  Leo (fisher), Sam (carpenter), Luna (resident) — each with home
  location, `ScheduleEntry` list for daily routine, dialogue map,
  gift preferences map.
- **Animals feature**: `AnimalsFeature` abstract contract +
  `AnimalsFeatureImpl` (spawnAnimal/spawnDefaultAnimals/updateCare/
  updateWandering/feedAnimal/collectProduct/togglePetFollow/JSON).
- **Animal data models**: `AnimalType`, `AnimalCategory`,
  `AnimalCareState`, `AnimalProductionState`, `AnimalData`, `AnimalState`,
  `AnimalRegistry` + `createDefaultAnimalRegistry()` with 5 animals.
- **AnimalComponent**: Flame `PositionComponent` subclass with procedural
  drawing per animal type (chicken, cow, sheep, dog, cat), wander logic
  using `updateWander()`, pet follow-target via `setFollowTarget()`,
  idle/walk animation states.
- **5 default animals**: Chicken, Cow, Sheep (farm, produce items),
  Dog, Cat (pets, follow player).
- **Town environment**: `EnvironmentManager` extended with
  `initializeTown()`, `GeneralStoreComponent`, `VillagerHouseComponent`,
  `NoticeBoardComponent`, `ParkBenchComponent`, `CommunityGardenComponent`,
  town path hitboxes.
- **PlayerSave extended**: `npcFriendships` (`List<NPCFriendship>`) and
  `animalStates` (`List<AnimalState>`) fields with JSON serialization,
  `copyWith`, `==`, `hashCode`.
- **GameWorld integration**: `npcFeature`, `dialogueSystem`,
  `animalRegistry`, `animalsFeature` getters; NPCs and animals spawned
  in `initialize()`, updated each frame in `update()`.
- **GameScreen**: NPC dialogue/gift interaction `AlertDialog`s, animal
  feed/collect/pet-follow interaction `AlertDialog`s, nearest-NPC and
  nearest-animal lookup by position.

## 9. Phase 6 implementation notes

- **Quest System**: `QuestFeature` abstract contract + `QuestFeatureImpl`
  (accept/reportProgress/complete/claimReward/JSON serialization).
  Models: `QuestType`, `QuestStatus`, `ObjectiveType`, `QuestObjective`,
  `QuestReward`, `QuestData`, `QuestState`. `QuestRegistry` with 6 sample
  quests covering farming, villager request, fishing, and crafting
  categories.
- **Crafting System**: `CraftingFeature` abstract contract +
  `CraftingFeatureImpl` (canCraft/craft/JSON). Models: `RecipeIngredient`,
  `RecipeData`, `RecipeState`. `CraftingRegistry` with 5 recipes consuming
  inventory ingredients to produce output items.
- **Fishing System**: `FishingFeature` abstract contract +
  `FishingFeatureImpl` (cast/update/attemptCatch/addCatch/JSON).
  Models: `FishingLocationType`, `FishingLocation`, `FishData`,
  `FishCatchResult`. `FishingRegistry` with 6 fish types across 2
  locations (pond: Minnow/Carp/Sunfish; river: Trout/Bass/Catfish).
- **Cooking System**: `CookingFeature` abstract contract +
  `CookingFeatureImpl` (canCook/cook/JSON). Models: `CookingIngredient`,
  `CookingRecipeData`, `CookingRecipeState`. `CookingRecipeRegistry`
  with 5 recipes restoring player energy (Vegetable Soup, Berry Pie,
  Tomato Salad, Roasted Vegetables, Fresh Fish Meal).
- **Weather System**: `WeatherFeature` abstract contract +
  `WeatherFeatureImpl` (advance/setWeather/nextWeather/JSON).
  Types: `Sunny`, `Cloudy`, `Rainy`, `Stormy` with seasonal modifiers.
  Rainy/Stormy auto-water crops.
- **Season System**: `SeasonFeature` abstract contract +
  `SeasonFeatureImpl` (advance/setSeason/nextSeason/JSON).
  Types: `Spring`, `Summer`, `Autumn`, `Winter` with crop growth
  multipliers, watering bonuses, environment colors.
- **PlayerSave schema v2**: Added `energy`, `questStates`, `recipeStates`,
  `cookingRecipeStates`, `fishingProgress`, `weatherState`, `seasonState`,
  `playerPosition` fields with JSON serialization, `copyWith`, `==`,
  `hashCode`.
- **Firebase integration**: `FirebaseService` (initialization, anonymous
  auth, UID retrieval, sign-out, offline-safe), `FirebaseCloudPlayerSaveRepository`
  (full `PlayerSave` under `users/{uid}/gameSaves/main`),
  `FirebaseSaveSynchronizer` (conflict resolution via `lastSavedAt`
  timestamps), `NoopSaveSynchronizer` fallback when Firebase unavailable.
- **Firestore security rules**: `users/{uid}/gameSaves/main` — user-scoped
  read/write only, no public access. File: `firebase/firestore.rules`.
- **Presentation**: `QuestScreen` (quest journal grouped by status),
  `CraftingScreen` (recipe list with craft actions), `CookingScreen`
  (recipe list with cook actions), `GameHUD` extended with Quests/Craft/
  Cook buttons.
- **GameWorld integration**: All new feature getters wired into
  `GameWorld`; weather/season advancement in `update()`.
- **GameScreen**: Quests/Craft/Cook buttons added to HUD; screens opened
  via `Navigator.push`.

## 10. Future decisions

- Introduce Riverpod or equivalent for state management.
- Add Forge2D once gameplay physics are required.
- Replace procedural artwork with pixel art assets.
- Storage system (chests, refrigerators).
- Festivals and achievements.
