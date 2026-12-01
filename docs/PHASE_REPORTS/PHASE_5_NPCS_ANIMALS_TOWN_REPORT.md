# Phase 5 NPCs, Dialogue, Animals & Town Environment Report — My Little Town: Pixel Days

> This report documents Phase 5: implementing NPCs with daily routines and
> dialogue, animals with care and product systems, and the town environment.

## 1. Project directory

- Absolute project root: `D:\Little_Town`
- Project name: `my_little_town`
- Package name: `dev.mylittletown.my_little_town`

## 2. What was implemented

### NPC feature

- **NpcFeature abstract contract** (npc_impl.dart): `registry`, `components`,
  `componentFor(npcId)`, `npcData(npcId)`, `friendshipFor(npcId)`,
  `nearestNPC(position, range)`, `updateSchedules(secondsOfDay)`,
  `dialogueFor(npcId, context)`, `startConversation(npcId)`,
  `giveGift(npcId, itemId)`, `friendshipsToJson()`, `friendshipsFromJson(json)`
- **NpcFeatureImpl**: Concrete implementation with
  `Map<String, NPCComponent> _components` for active NPCs,
  `Map<String, NPCFriendship> _friendships` for friendship state,
  `NPCRegistry _registry` for NPC data, `GameTimeProvider` for time.
- **GiftResult**: Result of gift-giving with `success`, `friendshipChange`,
  `message` fields.

### NPC data models (npc_data.dart)

- **NPCRole**: mayor, farmer, gardener, fisher, carpenter, resident
- **NPCPersonality**: friendly, grumpy, shy, energetic, calm, curious
- **ScheduleEntry**: `secondsOfDay`, `location`, `activity` — configurable
  daily routine entries (not hardcoded)
- **NPCData**: `id`, `name`, `role`, `personality`, `homeLocation`,
  `schedule`, `dialogue` (Map<String, List<String>>),
  `giftPreferences` (Map<String, int>), `spriteColor`
- **NPCFriendship**: `npcId`, `friendshipPoints`, `level` (0-5 derived),
  `timesTalked`, `timesGifted`, `lastGiftedAt`, JSON serialization
- **DialogueLine**: `text`, `context`, `friendshipMin`
- **DialogueNode**: `id`, `lines`, `choices`, `isEnd`
- **DialogueChoice**: `id`, `text`, `nextNodeId`
- **NPCRegistry**: `npcById(id)`, `allNPCs`, registry storage
- **createDefaultNPCRegistry()**: 6 villagers:
  - Mara (mayor, friendly) — home (725, 185)
  - Tom (farmer, friendly) — home (120, 420)
  - Elsa (gardener, calm) — home (700, 420)
  - Leo (fisher, curious) — home (500, 470)
  - Sam (carpenter, energetic) — home (760, 370)
  - Luna (resident, shy) — home (620, 320)

### Dialogue system (dialogue.dart)

- **DialogueSystem**: `npcFeature` dependency, `_currentNpcId`,
  `_currentNodeId`, `_lineIndex`, `isActive`, `currentNpcId`, `currentLine`,
  `npcName`, `hasMoreLines`, `start(npcId)`, `advance()`, `selectChoice()`,
  `end()`, `getDialogueLines(npcId, context)`, `getGiftPreferences(npcId)`
- **createDialogueNodes(npc, friendshipLevel)**: Helper to convert flat
  dialogue map into DialogueNode structures

### NPC component (npc_component.dart)

- **NPCComponent**: Flame `PositionComponent` with idle/walk/talk animation
  states, `scheduleIndex`, `scheduleTimer`, `isTalking`, `talkTimer`
- Procedural pixel-art rendering per NPC role with distinct colors
- Schedule-based target movement via `setTarget()` from schedule entries
- `updateSchedules(dt)` advances schedule timer and retargets

### Animals feature (animals_impl.dart)

- **AnimalsFeature abstract contract**: `registry`, `components`,
  `componentFor(animalId)`, `dataFor(type)`, `stateFor(animalId)`,
  `spawnAnimal(animalData, position)`, `spawnDefaultAnimals()`,
  `updateCare(dt)`, `updateWandering(dt)`, `feedAnimal(animalId)`,
  `collectProduct(animalId)`, `togglePetFollow(animalId)`,
  `animalStatesToJson()`, `animalStatesFromJson(json)`
- **AnimalsFeatureImpl**: Concrete implementation with
  `Map<String, AnimalComponent> _components`, `AnimalRegistry _registry`,
  spawns default animals at farm locations, handles care decay and product
  production timers
- **FeedResult**: `success`, `message`, `producedItemId`
- **CollectResult**: `success`, `itemId`, `quantity`, `message`

### Animal data models (animal_data.dart)

- **AnimalType**: chicken, cow, sheep, dog, cat
- **AnimalCategory**: farm, pet
- **AnimalCareState**: hungry, fed
- **AnimalProductionState**: none, productReady
- **AnimalData**: `id`, `name`, `type`, `category`, `isPet`, `produces`,
  `productItemId`, `productIntervalSeconds`, `careDecaySeconds`,
  `walkSpeed`, `wanderRange`, `homePosition`, `spriteColor`
- **AnimalState**: `id`, `type`, `careState`, `careTimer`,
  `productionState`, `productionTimer`, `isFollowingPlayer`,
  `homePosition`, `lastFedAt`, JSON serialization
- **AnimalRegistry**: `animalById(id)`, `allAnimals`
- **createDefaultAnimalRegistry()**: 5 animals:
  - Chicken (farm, produces egg_white every 300s)
  - Cow (farm, produces milk_bucket every 600s)
  - Sheep (farm, produces wool every 900s)
  - Dog (pet, no production)
  - Cat (pet, no production)

### Animal component (animal_component.dart)

- **AnimalComponent**: Flame `PositionComponent` with
  `AnimalAnimationState` (idle, walking), `_wanderTarget`, `_velocity`,
  `_followTarget`, `wanderTimer`, `wanderInterval`
- Procedural per-type rendering: chicken (white body, red comb),
  cow (white with spots), sheep (woolly circles), dog (brown, floppy ears),
  cat (dark gray, pointed ears)
- `updateWander(dt, homePosition)`: picks random points near home using
  sin/cos for pseudo-random distribution
- `update(dt)`: movement toward follow/wander target with animation state

### Town environment (environment.dart)

- **EnvironmentManager**: Extended with `initializeTown()` method
- **GeneralStoreComponent**: Procedural storefront at (500, 200)
- **VillagerHouseComponent**: Per-NPC house with `npcId`, 6 houses placed
  around town
- **NoticeBoardComponent**: Town notice board at (600, 200)
- **ParkBenchComponent**: Two benches at (640, 280) and (740, 200)
- **CommunityGardenComponent**: Garden plot at (640, 340)
- **_addTownPaths()**: Path hitboxes connecting farm to town buildings

### Game integration (game_world.dart)

- **GameWorld**: `npcFeature`, `dialogueSystem`, `animalRegistry`,
  `animalsFeature` getters
- `initialize()`: spawns all NPCs and animals, adds their components to
  the world, calls `initializeTown()`
- `update(dt)`: calls `updateSchedules()`, `updateCare()`, `updateWandering()`

### GameScreen integration (game_screen.dart)

- NPC interaction: opens dialogue dialog with current line, advance
  button, gift selection from inventory
- Animal interaction: opens care dialog with feed/collect/toggle-follow
  buttons, shows care/production state
- Nearest-NPC and nearest-animal lookup by world position
- Gift dialog shows available inventory items with friendship change preview

### PlayerSave extensions (player_save.dart)

- `npcFriendships` field: `List<NPCFriendship>` with JSON keys
- `animalStates` field: `List<AnimalState>` with JSON keys
- Updated `copyWith`, `==`, `hashCode`, `toJson`, `fromJson`
- Schema version maintained (v2)

## 3. What works

- Game launches from splash → start menu → game screen.
- Player walks, farms, harvests crops into inventory.
- NPCs spawn at home locations, follow daily schedules via updateSchedules.
- Player can talk to NPCs within interaction range, see dialogue lines.
- Player can give gifts to NPCs from inventory, friendship points change
  based on gift preferences.
- Friendship level (0-5) derived from friendship points.
- Animals spawn at farm locations, wander near home, decay care over time.
- Player can feed animals, collect products (eggs/milk/wool) when ready.
- Pets (dog, cat) can be toggled to follow the player.
- Town buildings (general store, villager houses, notice board, bench,
  garden) rendered in town area.
- NPC friendships and animal states persisted in PlayerSave JSON.
- 91 unit tests all pass (all existing, no Phase 5-specific tests added).
- `flutter analyze`: clean (0 errors, ~54 pre-existing info/warnings).
- `flutter build apk --debug`: succeeded.

## 4. Test breakdown

| Test category | Count |
|---------------|-------|
| Existing tests (Phase 1-4) | 91 |
| Phase 5-specific tests | 0 (not yet added) |
| **Total** | **91** |

## 5. What remains incomplete

- Phase 5 unit tests (npc_test, animal_test, dialogue_test)
- Storage system (chests, refrigerators) — Phase 6
- Weather, seasons, day/night expansion — Phase 6
- Festivals, achievements — Phase 6
- Real device testing on Infinix X6812
- Firebase cloud save connection
- Audio system
- External pixel art assets (procedural placeholders used)

## 6. Controls and how to test

1. Launch the game: `D:\flutter\bin/flutter.bat run`.
2. Start game from the start menu.
3. Walk to town area (right side of map) to see NPCs and town buildings.
4. Approach an NPC within interaction range and tap Interact.
5. Dialogue dialog opens with greeting line; tap Advance to see more lines.
6. Tap Gift button to select an item from inventory to give to the NPC.
7. Friendship points change based on the NPC's gift preferences.
8. Walk to farm animals (chicken, cow, sheep, dog, cat).
9. Approach an animal and tap Interact to open care dialog.
10. Tap Feed to reset animal hunger; tap Collect Product when ready.
11. For pets (dog/cat), tap Toggle Follow to make them follow the player.
12. Close and reopen the app — NPC friendships and animal states restored.

## 7. Performance observations

- NPC and animal components use procedural canvas drawing (no asset loading).
- Schedule updates are O(npcs) per frame; care/wandering updates are O(animals).
- All data structures are lightweight Maps and Lists.
- Designed for 4 GB RAM Android device; no measurable frame drops expected.

## 8. Tests and build results

- Tests: 91 total, all passing.
- `flutter analyze`: clean (0 errors).
- `flutter build apk --debug`: succeeded.

## 9. Known bugs

- None known at this time.

## 10. Recommended next steps

- Add Phase 5 unit tests (npc_test.dart, animal_test.dart, dialogue_test.dart).
- Implement storage system (Phase 6).
- Implement weather and seasons (Phase 6).
- Real device testing on Infinix X6812.

## 11. Environment details

- OS: Windows 11
- Flutter: 3.47.9 (stable), Dart 3.13.7 at `D:\flutter`
- Java: OpenJDK 17.0.20 (Temurin)
- Android SDK: `D:\Android\Sdk`
- Git: 2.56.0.windows.4
- RAM: 4 GB (constrained)

## 12. Git state

- Git initialized at `D:\Little_Town`, branch `master`.
- Phase 5 changes pending commit.

## 13. Instructions for another AI agent

1. Open `D:\Little_Town`. Confirm git on `master`, working tree clean
   (`git status`).
2. Read `AGENTS.md`, `HANDOFF.md`, `docs/PROJECT_STATUS.md`,
   `docs/MASTER_ROADMAP.md`, `docs/TECHNICAL_ARCHITECTURE.md`.
3. Use full path `D:\flutter\bin/flutter.bat` for all Flutter/Dart commands.
4. Continue with Phase 6 (Storage, Weather, Seasons).
5. Run `dart format .`, `flutter analyze` (clean), `flutter test` (all pass).
6. Update `docs/PROJECT_STATUS.md`, `docs/MASTER_ROADMAP.md`, create
   `docs/PHASE_REPORTS/PHASE_6_...`.
7. Commit with a descriptive message; never commit secrets.
