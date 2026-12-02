# Project Status — My Little Town: Pixel Days

## Current version

- Phase: 6 — Advanced Gameplay Systems & Firebase Cloud Save (COMPLETE).
- Project version: `1.0.0+1`.

## Completed

### Phase 1 — Foundation
- Flutter project scaffold (Android).
- Flame dependency added with minimal game.
- Modular architecture folders in place.
- Versioned player save model + Hive repository.
- Firebase integration points prepared.
- Error handling, logging, theme, navigation.
- App shell: MaterialApp, theme, routes, splash/start menu/game screens.
- Asset path registry.
- Docs: design, architecture, visual style, asset pipeline, firebase,
  save design, performance, testing, decisions, roadmap, status.

### Phase 2 — Visual World & Animated Player
- Player character: procedural pixel-art farmer, idle/walk animation,
  4 cardinal directions, tool-holding pose.
- Player movement: touch virtual joystick, diagonal normalization,
  AABB collision with solids, world boundary clamping, interaction range.
- Camera: smooth follow with interpolation, world bounds clamping.
- Farm environment: farmhouse, barn, trees, bushes, flowers, grass,
  dirt paths, wooden bridge, animated pond.
- Farm plots with till/plant/grow/harvest states and crop growth stages.
- Day/night lighting foundation with smooth transitions.
- HUD: currency, day/time, energy, joystick, action buttons.
- Interactive object system with interaction range detection.

### Phase 3 — Complete Farming System
- Inventory system: Item model, InventoryFeatureImpl, SeedRegistry,
  HarvestRegistry, ToolRegistry.
- 5 crop types: Turnip, Carrot, Tomato, Potato, Strawberry.
- Farm plots: watering state, unique IDs, JSON serialization,
  growth affected by watering (1.5x speed).
- Farming tools: Hoe, Watering Can, Seeds, Harvest.
- FarmingSystem: action validation, feedback messages.
- Player tool-use animation with tool swing in 4 directions.
- HUD: tool selector buttons, seed quantity display, feedback bar.
- Persistence: farm plot states saved/restored via PlayerSave.
- Starting seeds provided to player.

### Phase 4 — Inventory, Shopping & Economy (COMPLETE)
- **Item model extended**: buyValue, sellValue, isSellable, isBuyable,
  ItemCategory enum, isTradable getter.
- **InventoryFeature expanded**: slot-based storage, split/merge stacks,
  move items, registerItem, allItems, JSON serialization.
- **InventoryFeatureImpl**: List<InventorySlot> storage with stack limits,
  split/merge/move operations, toJson/fromJson.
- **ItemRegistry + createDefaultItemRegistry()**: 20+ items across seeds,
  crops, tools, materials, food, crafting, special categories.
- **EconomyFeature + EconomyFeatureImpl**: coin balance, add/remove coins,
  buy/sell transactions, transaction history, JSON serialization.
- **Transaction + TransactionType**: transaction recording with timestamp.
- **ShopFeature + ShopFeatureImpl + createGeneralStore()**: general store
  with seed packets, tools, materials, food, crafting items; buy/sell with
  funds/stock/inventory validation.
- **SellingFeature + SellingFeatureImpl + createSellingFeature()**:
  standalone selling path independent of shop UI.
- **InventoryScreen widget**: grid slots, category filtering, item details,
  sell all button, coin balance in app bar.
- **ShopScreen widget**: shop listings, quantity selection, buy/sell
  buttons, insufficient funds feedback.
- **GameWorld**: integrated EconomyFeatureImpl, ItemRegistry,
  SellingFeatureImpl, ShopFeatureImpl (lazy-initialized), starting seeds.
- **GameScreen**: wired economy coins to HUD, inventory button opens
  InventoryScreen, shop interaction near coordinates (550, 230).
- **ActionButtons**: inventory button enabled (no longer placeholder).
- **AppRouter**: added inventoryRoute and shopRoute constants.
- Tests: 91 passing (44 existing + 47 Phase 4).
- `flutter analyze`: clean (0 errors).
- `flutter build apk --debug`: succeeded.

### Phase 5 — NPCs, Dialogue, Animals & Town Environment (COMPLETE)
- **NPC feature**: NPCFeature abstract contract + NpcFeatureImpl
  (spawn/despawn/update schedules/nearest/dialogue/gift/friendship JSON).
- **NPC data models**: NPCRole, NPCPersonality, ScheduleEntry, NPCData,
  NPCFriendship, DialogueLine/Node/Choice, NPCRegistry.
- **6 default villagers**: Mara (mayor), Tom (farmer), Elsa (gardener),
  Leo (fisher), Sam (carpenter), Luna (resident) — each with home location,
  schedule, dialogue lines, gift preferences.
- **DialogueSystem**: active conversation tracking, current line, advance,
  start/end, dialogue lines by context, gift preferences lookup.
- **NPCComponent**: Flame component with idle/walk/talk animation states,
  schedule-based target movement, procedural pixel-art rendering.
- **Animals feature**: AnimalsFeature abstract contract +
  AnimalsFeatureImpl (spawn/default animals, care updates, wandering,
  feed/collect product/pet follow, JSON serialization).
- **Animal data models**: AnimalType, AnimalCategory, AnimalCareState,
  AnimalProductionState, AnimalData, AnimalState, AnimalRegistry.
- **5 default animals**: chicken, cow, sheep (farm), dog, cat (pets).
- **AnimalComponent**: procedural drawing per animal type, wander logic,
  pet follow-target behavior, idle/walk animation states.
- **Town environment**: GeneralStoreComponent, VillagerHouseComponent,
  NoticeBoardComponent, ParkBenchComponent, CommunityGardenComponent,
  initializeTown() method.
- **PlayerSave extended**: npcFriendships, animalStates fields with JSON
  serialization, copyWith, equality, hashCode.
- **GameWorld integration**: npcFeature, dialogueSystem, animalRegistry,
  animalsFeature getters; NPCs and animals spawned in initialize(),
  updated each frame.
- **GameScreen**: NPC dialogue/gift interaction dialogs, animal
  feed/collect/pet-follow interaction dialogs, nearest-NPC/animal lookup.
- Tests: 91 passing (all existing).
- `flutter analyze`: clean (0 errors).
- `flutter build apk --debug`: succeeded.

### Phase 6 — Advanced Gameplay Systems & Firebase Cloud Save (COMPLETE)
- **Quest System**: QuestFeature abstract contract + QuestFeatureImpl
  (accept/report progress/complete/claim reward/JSON serialization).
- **Quest data models**: QuestType, QuestStatus, ObjectiveType,
  QuestObjective, QuestReward, QuestData, QuestState, QuestRegistry.
- **6 sample quests**: First Harvest, Watering Wisdom, A Gift for Mara,
  Leo's Catch, Fence for the Farm (farming, villager request, fishing,
  crafting categories).
- **Crafting System**: CraftingFeature abstract contract +
  CraftingFeatureImpl (canCraft/craft/consume ingredients/add output/JSON).
- **Crafting data models**: RecipeIngredient, RecipeData, RecipeState,
  CraftingRegistry.
- **5 crafting recipes**: Wooden Fence, Flower Pot, Basic Scarecrow,
  Storage Box, Wooden Sign.
- **Fishing System**: FishingFeature abstract contract +
  FishingFeatureImpl (cast/update/attemptCatch/addCatch/JSON serialization).
- **Fishing data models**: FishingLocationType, FishingLocation, FishData,
  FishCatchResult, FishingRegistry.
- **6 fish types**: Minnow, Carp, Sunfish (pond), Trout, Bass, Catfish
  (river) with rarity, sell value, catch difficulty, availability conditions.
- **Cooking System**: CookingFeature abstract contract +
  CookingFeatureImpl (canCook/cook/consume ingredients/add output/JSON).
- **Cooking data models**: CookingIngredient, CookingRecipeData,
  CookingRecipeState, CookingRecipeRegistry.
- **5 cooking recipes**: Vegetable Soup, Berry Pie, Tomato Salad,
  Roasted Vegetables, Fresh Fish Meal (with energy restoration).
- **Weather System**: WeatherFeature abstract contract + WeatherFeatureImpl
  (advance/setWeather/nextWeather/JSON serialization).
- **Weather types**: Sunny, Cloudy, Rainy, Stormy with seasonal modifiers
  and crop watering integration.
- **Season System**: SeasonFeature abstract contract + SeasonFeatureImpl
  (advance/setSeason/nextSeason/JSON serialization).
- **Season types**: Spring, Summer, Autumn, Winter with crop growth
  multipliers, water bonuses, environment colors.
- **PlayerSave schema v2**: Added energy, questStates, recipeStates,
  cookingRecipeStates, fishingProgress, weatherState, seasonState,
  playerPosition fields with JSON serialization, copyWith, equality,
  hashCode.
- **Firebase integration**: FirebaseService (initialization, anonymous
  auth, UID retrieval, sign-out), FirebaseCloudPlayerSaveRepository
  (full PlayerSave upload/download under users/{uid}/gameSaves/main),
  FirebaseSaveSynchronizer (conflict resolution via lastSavedAt timestamps),
  NoopSaveSynchronizer fallback when Firebase unavailable.
- **Firestore security rules**: users/{uid}/gameSaves/main — user-scoped
  read/write only, no public access.
- **UI screens**: QuestScreen (quest journal with status grouping),
  CraftingScreen (recipe list with craft actions), CookingScreen (recipe
  list with cook actions), GameHUD extended with Quests/Craft/Cook buttons.
- **GameWorld integration**: All new features wired into GameWorld
  getters and update() loop (weather/season advancement).
- **GameScreen**: Quests/Craft/Cook buttons added to HUD, screens opened
  via Navigator.push.
- Tests: 151 passing (91 existing + 60 Phase 6).
- `flutter analyze`: clean (0 errors).
- `flutter build apk --debug`: succeeded.

## In progress

- None.

## Pending

- Phase 7: Storage system (chests, refrigerators), festivals, achievements.
- Real device testing on Infinix X6812.
- Firebase project setup by user (see docs/FIREBASE_SETUP_GUIDE.md).

## Next milestone

- Phase 7: Storage & festival systems.