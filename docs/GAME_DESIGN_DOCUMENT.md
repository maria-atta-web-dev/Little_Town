# Game Design Document — My Little Town: Pixel Days

## 1. Vision

My Little Town: Pixel Days is an original cozy 2.5D farming and life-simulation
game. The player manages a small farm, tends crops, raises animals, interacts
with a village and lives a relaxed daily life in a charming pixel world.

Phase 1 delivered the technical foundation. Gameplay design content starts in
Phase 2.

## 2. Core Pillars

1. **Cozy progression** — slow, satisfying loops (plant, water, grow, harvest).
2. **Pixel charm** — consistent pixel art style with readable silhouettes.
3. **Life simulation** — day/night, weather, seasons, routines.
4. **Polish over quantity** — one well implemented system beats many stubs.

## 3. Player Fantasy

The player is a small-town resident who inherits or moves to a farm and slowly
builds a livable town around themselves.

## 4. Core Gameplay Loops (Phase 2+)

- **Farming**: till → plant → water → grow → harvest → sell/craft.
- **Animal care**: feed, clean, breed, pet.
- **Village life**: NPCs with routines and friendship arcs.
- **Economy**: local currency, shops, trade, seasonal market.

## 5. Controls (target)

- Virtual joystick / pointer for movement.
- Tap / hold for interact, water, harvest.
- Camera drag for inspection.

Phase 1 exposes no final control scheme; Flame input integration arrives in a
later phase.

## 6. Success Metrics (Phase 1)

- Stable 30 FPS target on a 4 GB RAM device.
- Save/load roundtrip integrity.
- No crashes on startup.
