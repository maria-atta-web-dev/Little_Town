# Master Roadmap — My Little Town: Pixel Days

## Phase 1 — Foundation (complete)

- [x] Flutter project scaffold.
- [x] Flame minimal game screen.
- [x] Modular architecture.
- [x] Versioned local save model + Hive repository.
- [x] Firebase integration points prepared.
- [x] Error handling, logging, theme, navigation.
- [x] Starter tests, formatting, analysis.
- [x] Android debug build verification.
- [x] Phase 1 foundation report.

## Phase 2 — Visual World & Animated Player (complete)

- [x] Player character with idle/walk animation, 4 directions
- [x] Touch virtual joystick movement with diagonal normalization
- [x] Collision with solid objects and world boundaries
- [x] Camera follow with smooth interpolation and bounds clamping
- [x] Farm environment: farmhouse, barn, trees, bushes, flowers, grass, paths, bridge, pond
- [x] Farm plots with till/plant/grow/harvest states and crop growth stages
- [x] Day/night lighting foundation with smooth transitions
- [x] HUD: currency, day/time, energy, joystick, action buttons
- [x] Interactive object system with interaction range detection
- [x] 36 tests passing, analyze clean, debug APK built
- [x] Phase 2 visual world report

## Phase 3 — Complete Farming System (complete)

- [x] Inventory system: Item model, InventoryFeatureImpl, registries
- [x] 5 crop types: Turnip, Carrot, Tomato, Potato, Strawberry
- [x] Farm plots: watering state, unique IDs, JSON serialization
- [x] Farming tools: Hoe, Watering Can, Seeds, Harvest
- [x] FarmingSystem: action validation, feedback messages
- [x] Player tool-use animation
- [x] Farming HUD: tool selector, seed quantities, feedback
- [x] Persistence: farm plot states saved/restored
- [x] 44 tests passing, analyze clean, debug APK built
- [x] Phase 3 farming system report

## Phase 4 — Village & Economy (complete)

- [x] Selling system: harvest → inventory → sell → coins
- [x] Shops: general store with buying/selling
- [x] Economy: coins, buy/sell transactions, transaction history
- [x] Inventory screen: slot-based grid, category filtering, sell all
- [x] Phase 4 inventory & economy report

## Phase 5 — NPCs, Dialogue, Animals & Town Environment (complete)

- [x] NPCs with daily routines and dialogue (6 villagers)
- [x] Friendship system with gift-giving
- [x] Animals: chicken, cow, sheep, dog, cat with care and products
- [x] Town environment: general store, villager houses, notice board, bench, garden
- [x] NPCComponent and AnimalComponent procedural rendering
- [x] PlayerSave extended with npcFriendships and animalStates
- [x] GameWorld/GameScreen integration for NPCs and animals
- [x] Phase 5 NPCs, animals & town report

## Phase 6 — Advanced Gameplay Systems & Firebase Cloud Save (complete)

- [x] Quest system: 6 sample quests (farming, villager request, fishing, crafting)
- [x] Crafting system: 5 recipes consuming inventory ingredients
- [x] Fishing system: 6 fish types across 2 locations (pond, river)
- [x] Cooking system: 5 recipes restoring player energy
- [x] Weather system: Sunny, Cloudy, Rainy, Stormy with seasonal modifiers
- [x] Seasons system: Spring, Summer, Autumn, Winter with growth/water bonuses
- [x] PlayerSave schema v2: energy, quests, recipes, cooking, fishing, weather, season, position
- [x] Firebase integration: init, anonymous auth, cloud save, synchronizer, security rules
- [x] UI screens: Quest, Crafting, Cooking journals + HUD buttons
- [x] 151 tests passing, analyze clean, debug APK built
- [x] Phase 6 advanced gameplay & Firebase report

## Phase 7 — Final Game Polish & Android APK Delivery (complete)

- [x] Settings feature: music/SFX volume, mute, vibration, language, persisted via Hive
- [x] SettingsScreen widget wired into GameScreen
- [x] Main menu: New Game (with confirmation), Continue Game, Settings, Credits
- [x] Onboarding: 4 tutorial pages, skippable, first-launch only
- [x] Audio Manager: music/SFX volume, mute, play/stop music, play SFX
- [x] Firebase integration prepared (not connected — user setup required)
- [x] 147 unit tests passing, analyze clean, debug APK built

## Phase 8 — Remaining Items

- [ ] Real device testing on Infinix X6812
- [ ] Firebase cloud save enablement (user project setup)
- [ ] Audio assets (none bundled)
- [ ] Storage system: chests, refrigerators
- [ ] Festivals
- [ ] Achievements
- [ ] Visual quality pass (pixel art assets)
- [ ] Beta, store readiness, performance tuning
