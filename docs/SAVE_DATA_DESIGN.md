# Save Data Design — My Little Town: Pixel Days

## 1. Versioned player save model

`PlayerSave` carries:

- schemaVersion
- playerId
- lastSavedAt
- lastSyncedAt
- coins
- experience
- inventory (itemId -> quantity)

## 2. Local storage

- Hive database `my_little_town`.
- Box `player_save`.
- JSON string value under key `playerSave`.

## 3. Cloud storage

- `users/{uid}/gameSaves/main`.
- Upload metadata: schemaVersion, timestamps, coins, experience, inventory.

## 4. Migration policy

- Current schema version: `1`.
- Future versions must migrate in `PlayerSave.fromJson` before bumping.
- Newer saves than implemented version raise
  `SaveSchemaMigrationException`.

## 5. Offline-first rules

- Local writes never require network.
- Cloud upload pending flags handled by sync layer (Phase 2).
- Last-sync timestamp protects against stale overwrites.
