# Phase 3 Farming System Report — My Little Town: Pixel Days

> This report documents Phase 3: implementing the complete farming gameplay
> system.

## 1. Project directory

- Absolute project root: `D:\Little_Town`
- Project name: `my_little_town`
- Package name: `dev.mylittletown.my_little_town`

## 2. What was implemented

### Inventory system
- `Item` model: id, name, description, category, stackLimit, iconColor
- `SeedItem` and `HarvestItem` definitions
- `ToolType` enum: none, hoe, wateringCan, seeds, harvest
- `ToolConfig`: name, icon, description per tool type
- `InventoryFeatureImpl`: add/remove/has/quantityOf/clear/setQuantity with stack limits
- `SeedRegistry`: looks up seed by crop ID
- `HarvestRegistry`: looks up harvest by item ID
- `ToolRegistry`: looks up tool config by type

### Crop types (5 original crops)
1. **Turnip** — 60s growth, 15 coins sell price
2. **Carrot** — 90s growth, 20 coins sell price
3. **Tomato** — 120s growth, 25 coins sell price
4. **Potato** — 90s growth, 18 coins sell price
5. **Strawberry** — 150s growth, 35 coins sell price

Each crop has: unique ID, display name, seed item ID, harvest item ID,
growth stages (4), stage colors, grow time, sell price, description.

### Farm plot system
- `FarmPlotState` enum: empty, tilled, planted, plantedWatered, ready
- Each plot has unique `plotId` for save/load
- Plot states: untouched → tilled → planted → watered → ready
- `watering` affects growth: watered crops grow 1.5x faster
- Watering indicator overlay on rendered plots
- Ready indicator (green circle) on mature crops
- JSON serialization/deserialization for all plot state
- `FarmPlotGrid`: plotAt, plotById, readyPlots, toJson, fromJson, advanceAllGrowth

### Farming tools
- **Hoe**: Tills empty/ready soil → prepared soil
- **Watering Can**: Waters planted crops → watered soil (faster growth)
- **Seeds**: Plants seeds in tilled soil, consumes 1 seed from inventory
- **Harvest**: Collects mature crops → adds to inventory

### FarmingSystem
- Connects plots, tools, inventory, crop registry
- Action validation: not in range, not tilled, no seeds, wrong tool,
  not ready, already watered, invalid state
- Feedback messages for each result
- `advanceGrowth(dt)` updates all plots each frame

### Player animation
- Added `toolUse` animation state with tool swing in 4 cardinal directions
- `useTool()` method triggers the animation

### HUD
- Tool selector buttons: Hoe, Water, Seeds, Harvest (visual selection state)
- Seed quantity display when Seeds tool is active
- Feedback message bar for action results
- Existing currency, day/time, energy, joystick, action buttons preserved

### Persistence
- `PlayerSave` extended with `farmPlots` field (`List<Map<String, dynamic>>`)
- Farm plot states (soil state, crop ID, growth stage, watering, timestamps)
- Saved and restored via existing Hive local repository
- Schema versioning maintained (v1)

### Starting state
- Player begins with 5 turnip seeds, 5 carrot seeds, 3 tomato seeds,
  3 potato seeds, 2 strawberry seeds

## 3. What works

- Game launches from splash → start menu → game screen.
- Starting farm renders with all environment objects and 6x4 farm plots.
- Player walks with the virtual joystick.
- Camera follows player smoothly.
- Collisions with farmhouse, barn, trees, bushes work.
- Player animates while idle, walking, and using tools.
- Day/night sky color transitions work.
- HUD shows currency, day, time, energy, selected tool, seed quantities,
  feedback messages.
- Farm plots can be tilled, planted, watered, grown, harvested.
- Harvested crops are added to inventory.
- Inventory quantities are tracked and displayed.
- Invalid actions are prevented with clear feedback messages.
- Farm data is saved and restored across sessions.
- 44 unit tests all pass.
- `flutter analyze` clean (no errors/warnings).
- `flutter build apk --debug` succeeds.

## 4. What remains incomplete

- Selling system: harvested crops cannot yet be sold for coins
- Currency display exists but is not connected to gameplay economy
- Inventory screen (button is placeholder on HUD)
- NPCs and dialogue
- Shops (seed shop, general store)
- Weather, seasons, festivals
- External pixel art assets (procedural placeholders used)
- Running animation (walk speed only)
- Real device testing (Infinix X6812 not connected)
- Audio system

## 5. Controls and how to test

1. Launch the game: `D:\flutter\bin/flutter.bat run` (on connected device/emulator).
2. Start game from the start menu.
3. Drag the virtual joystick (bottom-left) to move the farmer.
4. Tap **Hoe** button, then approach a farm plot and tap **Interact** to till soil.
5. Tap **Seeds** button, select a seed type, approach a tilled plot, tap **Interact** to plant.
6. Tap **Water** button, approach a planted plot, tap **Interact** to water.
7. Watch crops grow through stages (sprout → young → developing → mature).
8. Tap **Harvest** button, approach a mature plot, tap **Interact** to harvest.
9. Harvested items appear in inventory (seed quantity decreases when planting).
10. Close and reopen the app — farm progress is restored.

## 6. Performance observations

- All rendering uses procedural canvas drawing (no image decoding).
- Animations are lightweight (timer-based frame swaps).
- Water animation uses simple sine-wave paths.
- Camera uses linear interpolation (no expensive operations).
- Farm plot rendering is O(1) per plot per frame.
- Growth updates are O(plots) per frame, only for planted plots.
- Designed for 4 GB RAM Android device; no measurable frame drops expected.
- Debug APK size includes full Flutter engine.

## 7. Tests and build results

- Tests: 44 total, all passing (player movement, collision, bounds, farming
  plot states, watering, growth, harvest, serialization, save model,
  logger, app bootstrap, start menu).
- `flutter analyze`: clean (no errors or warnings, 33 info-level suggestions).
- `flutter build apk --debug`: succeeded.

## 8. Known bugs

- Currency display is not yet connected to actual gameplay economy.
- Inventory screen not yet implemented (button is placeholder).
- No visual highlight when approaching interactable objects.
- Player position is not persisted to save yet.

## 9. Recommended next steps

- Implement selling system: harvest → inventory → sell → coins
- Implement shops: seed shop, general store
- Implement NPCs with daily routines
- Replace procedural artwork with pixel art assets
- Real device testing on Infinix X6812

## 10. Environment details

- OS: Windows 11
- Flutter: 3.47.9 (stable), Dart 3.13.7 at `D:\flutter`
- Java: OpenJDK 17.0.20 (Temurin)
- Android SDK: `D:\Android\Sdk`
- Git: 2.56.0.windows.4
- RAM: 4 GB (constrained)

## 11. Git state

- Git initialized at `D:\Little_Town`, branch `master`.
- Phase 3 changes pending commit.

## 12. Instructions for another AI agent

1. Open `D:\Little_Town`. Confirm git on `master`, working tree clean
   (`git status`).
2. Read `AGENTS.md`, `HANDOFF.md`, `docs/PROJECT_STATUS.md`,
   `docs/MASTER_ROADMAP.md`, `docs/TECHNICAL_ARCHITECTURE.md`.
3. Use full path `D:\flutter\bin/flutter.bat` for all Flutter/Dart commands.
4. Continue with Phase 4 (Village & Economy) under `lib/features/economy/`
   and `lib/features/npc/`.
5. Run `dart format .`, `flutter analyze` (clean), `flutter test` (all pass).
6. Update `docs/PROJECT_STATUS.md`, `docs/MASTER_ROADMAP.md`, create
   `docs/PHASE_REPORTS/PHASE_4_...`.
7. Commit with a descriptive message; never commit secrets.
