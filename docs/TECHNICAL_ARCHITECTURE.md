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
- **features**: feature module boundaries (contracts) implemented in Phase 2+.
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
- **HUD**: Flutter widgets overlaid on `GameWidget` via `Stack` — currency,
  day/time, energy, virtual joystick, action buttons.
- **Input**: Virtual joystick widget outputs `MovementInput` to the game
  world's player movement controller.

## 6. Future decisions

- Introduce Riverpod or equivalent for state management.
- Add Forge2D once gameplay physics are required.
- Replace procedural artwork with pixel art assets.
- Add Riverpod or similar for HUD state management.
