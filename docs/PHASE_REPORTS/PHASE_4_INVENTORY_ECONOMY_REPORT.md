# Phase 4 Inventory & Economy Report — My Little Town: Pixel Days

> This report documents Phase 4: implementing the complete inventory,
> shopping, and economy system.

## 1. Project directory

- Absolute project root: `D:\Little_Town`
- Project name: `my_little_town`
- Package name: `dev.mylittletown.my_little_town`

## 2. What was implemented

### Item model extensions

- `Item` class extended with `buyValue`, `sellValue`, `isSellable`,
  `isBuyable` fields
- `ItemCategory` enum: seed, crop, tool, material, food, crafting, special
- `isTradable` getter: true if `isBuyable || isSellable`
- `StackedItem` helper class with `totalSellValue` and `totalBuyValue`

### Inventory system

- **InventoryFeature contract** (item.dart): expanded from quantity-keyed
  to slot-based storage with:
  - `add(itemId, quantity, item?)` — adds items with stack-limit enforcement
  - `remove(itemId, quantity)` — removes items, clamps to available
  - `has(itemId, quantity)` — availability check
  - `move(fromSlot, toSlot)` — merges same-item stacks, swaps different items
  - `split(slotIndex, quantity)` — creates new slot from partial stack
  - `mergeStacks()` — merges compatible stacks across all slots
  - `setQuantity(itemId, quantity)` — direct set for save/load
  - `registerItem(item)` / `allItems` — item definition registry
  - `toJson()` / `fromJson()` — JSON serialization (summed by itemId)
- **InventoryFeatureImpl**: `List<InventorySlot>` internal storage,
  `quantityOf(itemId)` sums across all slots with matching itemId,
  stack-limit enforcement on add/split/move/merge
- **InventorySlot**: `itemId` + `quantity` per slot

### Item registry

- **ItemRegistry**: `itemById(id)`, `allItems`, `itemsInCategory(category)`,
  `buyableItems`, `sellableItems`
- **createDefaultItemRegistry()**: 20+ items across 7 categories:
  - Seeds (5): turnip, carrot, tomato, potato, strawberry
  - Crops (5): turnip, carrot, tomato, potato, strawberry
  - Tools (4): hoe, watering can, iron hoe, steel watering can
  - Materials (3): wood, stone, fiber
  - Food (2): bread, apple
  - Crafting (2): empty seed bag, fertilizer
  - Special (1): lucky coin
- **SeedRegistry / HarvestRegistry / ToolRegistry**: lookup registries
  retained from Phase 3

### Economy system

- **EconomyFeature contract** (economy.dart): `coins`, `addCoins`,
  `removeCoins`, `setCoins`, `canAfford`, `buyItem`, `sellItem`,
  `transactions`, `clearTransactions`, `initialize`, `toJson`/`fromJson`
- **EconomyFeatureImpl**: coin balance with validation, transaction
  history with `TransactionType` (earn/spend/buy/sell/other), JSON
  serialization
- **Transaction**: id, type, amount, balanceAfter, timestamp, description

### Shop system

- **ShopFeature contract** (shop.dart): `shopName`, `listings`,
  `listingFor(itemId)`, `buyableListings`, `sellableListings`,
  `buy(itemId, quantity)`, `sell(itemId, quantity)`, `restock()`
- **ShopFeatureImpl**: validates buy/sell against economy funds,
  inventory capacity, stack limits; sells unlisted items using registry
  sellValue (except special category items which require a listing)
- **createGeneralStore()**: general store with 16+ listings across seeds,
  tools, materials, food, crafting categories

### Selling system

- **SellingFeature contract** (selling.dart): `sellableItems`,
  `sellableFor(itemId)`, `sell(itemId, quantity)`, `sellAll(itemId)`
- **SellingFeatureImpl**: standalone selling path independent of shop UI,
  sell-all operation, sellValue from item registry
- **createSellingFeature()**: factory function

### Presentation (UI)

- **InventoryScreen** (inventory_screen.dart):
  - Slot-based grid layout with item icons and quantities
  - Category filter chips (All, Seeds, Crops, Tools, Materials, Food, Crafting, Special)
  - Item detail panel (name, description, category, stack limit, sell value)
  - "Sell All" button for selected item
  - Coin balance in app bar
  - Empty state message
- **ShopScreen** (shop_screen.dart):
  - Shop name and coin balance in app bar
  - Shop listings grid with buy/sell prices
  - Quantity selector (+/- buttons)
  - Buy/sell action buttons with validation feedback
  - Insufficient funds warning
- **GameScreen**: economy coins wired to HUD, inventory button opens
  InventoryScreen, shop interaction at world coordinates (~550, 230)
- **ActionButtons**: inventory button enabled (no longer placeholder)
- **AppRouter**: `inventoryRoute` and `shopRoute` route constants

### Game integration

- **GameWorld**: owns `EconomyFeatureImpl`, `ItemRegistry`,
  `SellingFeatureImpl`, `ShopFeatureImpl` (lazy-initialized),
  starting seeds added to inventory on first launch
- **FarmingSystem**: retains `SeedRegistry` for seed-to-crop lookups

## 3. What works

- Game launches from splash → start menu → game screen.
- Player walks, farms, harvests crops into inventory.
- Inventory screen: view items by category, see details, sell all of one type.
- Shop screen: browse general store listings, buy items with coins,
  sell items for coins.
- Economy: coin balance tracked, transactions recorded, JSON serializable.
- Invalid operations prevented: insufficient funds, stack limits,
  inventory full, non-sellable items, invalid quantities.
- Save/load: inventory quantities serialized via `toJson`/`fromJson`.
- 91 unit tests all pass (44 existing + 47 new).
- `flutter analyze`: clean (0 errors, ~30 pre-existing info/warnings).
- `flutter build apk --debug`: succeeded.

## 4. Test breakdown

| Test file | Tests |
|-----------|-------|
| inventory_test.dart | 14 |
| economy_test.dart | 19 |
| shop_test.dart | 11 |
| selling_test.dart | 9 |
| Existing tests (farming, movement, save, etc.) | 38 |
| **Total** | **91** |

## 5. What remains incomplete

- NPCs with daily routines and dialogue (Phase 5)
- Storage system (Phase 5)
- Weather, seasons, day/night expansion (Phase 5)
- Festivals, achievements (Phase 5)
- Real device testing on Infinix X6812
- Firebase cloud save connection
- Audio system
- External pixel art assets (procedural placeholders used)

## 6. Controls and how to test

1. Launch the game: `D:\flutter\bin/flutter.bat run`.
2. Start game from the start menu.
3. Farm crops: till → plant → water → harvest.
4. Tap **Inventory** button on HUD to open InventoryScreen.
5. In InventoryScreen: tap category filter, tap item for details,
   tap **Sell All** to sell all of that item type.
6. Tap **Shop** interaction near world coordinates (~550, 230) to open ShopScreen.
7. In ShopScreen: browse listings, adjust quantity, tap **Buy** or **Sell**.
8. Coin balance updates in HUD and app bars.
9. Close and reopen the app — inventory and coins are restored.

## 7. Performance observations

- Inventory uses `List<InventorySlot>` internal storage; `quantityOf()`
  is O(slots) but slot counts are small (<36).
- Shop listings are immutable `List<ShopListing>`; filtering is O(listings).
- All rendering uses procedural canvas drawing.
- Designed for 4 GB RAM Android device; no measurable frame drops expected.

## 8. Tests and build results

- Tests: 91 total, all passing.
- `flutter analyze`: clean (0 errors).
- `flutter build apk --debug`: succeeded.

## 9. Known bugs

- None known at this time.

## 10. Recommended next steps

- Implement NPCs with daily routines and dialogue (Phase 5).
- Implement storage system (chests, refrigerators) (Phase 5).
- Implement weather and seasons (Phase 5).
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
- Phase 4 changes pending commit.

## 13. Instructions for another AI agent

1. Open `D:\Little_Town`. Confirm git on `master`, working tree clean
   (`git status`).
2. Read `AGENTS.md`, `HANDOFF.md`, `docs/PROJECT_STATUS.md`,
   `docs/MASTER_ROADMAP.md`, `docs/TECHNICAL_ARCHITECTURE.md`.
3. Use full path `D:\flutter\bin/flutter.bat` for all Flutter/Dart commands.
4. Continue with Phase 5 (Life Systems: NPCs, storage, weather, seasons).
5. Run `dart format .`, `flutter analyze` (clean), `flutter test` (all pass).
6. Update `docs/PROJECT_STATUS.md`, `docs/MASTER_ROADMAP.md`, create
   `docs/PHASE_REPORTS/PHASE_5_...`.
7. Commit with a descriptive message; never commit secrets.
