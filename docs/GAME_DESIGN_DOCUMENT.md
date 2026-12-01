# Game Design Document — My Little Town: Pixel Days

## 1. Vision

My Little Town: Pixel Days is an original cozy 2.5D farming and life-simulation
game. The player manages a small farm, tends crops, raises animals, interacts
with a village and lives a relaxed daily life in a charming pixel world.

## 2. Core Pillars

1. **Cozy progression** — slow, satisfying loops (plant, water, grow, harvest).
2. **Pixel charm** — consistent pixel art style with readable silhouettes.
3. **Life simulation** — day/night, weather, seasons, routines.
4. **Polish over quantity** — one well implemented system beats many stubs.

## 3. Player Fantasy

The player is a small-town resident who inherits or moves to a farm and slowly
builds a livable town around themselves.

## 4. Core Gameplay Loops

### Phase 2 (implemented)
- **Movement**: Walk around the farm using touch virtual joystick.
- **Camera**: Smooth follow as the player explores the world.
- **Environment**: Explore a starting farm with farmhouse, barn, fields, pond, and paths.
- **Day/night**: Sky lighting transitions from dawn to day to evening to night.

### Phase 2+ (planned)
- **Farming**: till → plant → water → grow → harvest → sell/craft.
- **Animal care**: feed, clean, breed, pet.
- **Village life**: NPCs with routines and friendship arcs.
- **Economy**: local currency, shops, trade, seasonal market.

## 5. Controls

- **Virtual joystick** (left side): Touch and drag for movement in all directions.
- **Diagonal movement**: Normalized so speed doesn't increase diagonally.
- **Interaction**: Approach objects within range; interact button on HUD.
- **Buttons**: Interact, Inventory (planned), Settings, Pause.

## 6. World

Starting farm includes:
- Player farmhouse with door and windows
- Barn with red roof
- Cultivable farm plots (6x4 grid)
- Trees, bushes, flowers, grass patches
- Dirt and stone pathways
- Wooden bridge over water
- Pond with animated water
- Town path leading toward market area

## 7. Success Metrics

- Stable 30 FPS target on a 4 GB RAM device.
- Save/load roundtrip integrity.
- No crashes on startup.
- All major gameplay systems connected (farming loop end-to-end).
