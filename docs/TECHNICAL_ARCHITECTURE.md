# Technical Architecture — My Little Town: Pixel Days

## 1. Overview

The project follows a layered architecture:

```
UI (presentation) -> Game (Flame) -> Systems/World
                -> Data (models, repositories, sync) -> Storage (Hive / Firebase)
Core (constants, errors, logging, result, services)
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
Flame. Data code depends on Hive/Firebase interfaces only. Firebase is never
referenced directly from gameplay.

## 4. Phase 1 implementation notes

- Local persistence uses Hive with a JSON string box value.
- Save model carries schemaVersion, timestamps and playerId.
- Cloud repository prepared behind `CloudPlayerSaveRepository`.
- No real Firebase project is connected yet.

## 5. Future decisions

- Introduce Riverpod or equivalent for state management.
- Add Forge2D once gameplay physics are required.
- Add Flame input handling in Phase 2.
