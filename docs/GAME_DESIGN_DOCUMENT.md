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

### Phase 3 (implemented)
- **Farming loop**: Till soil → Plant seeds → Water crops → Watch growth → Harvest → Add to inventory
- **Tools**: Hoe, Watering Can, Seeds, Harvest — each with distinct functionality
- **Crops**: Turnip, Carrot, Tomato, Potato, Strawberry — each with unique growth time, sell price, visual stages
- **Inventory**: Item quantities, stack limits, seed/harvest item types
- **Persistence**: Farm plot states and inventory saved/restored across sessions

### Phase 4 (implemented)
- **Economy**: Coin balance, buy/sell transactions, transaction history.
- **Inventory**: Slot-based storage with stack limits, split/merge/move,
  category filtering, sell-all, item details view.
- **Selling**: Sell harvested crops and other items for coins,
  standalone selling path independent of shop UI.
- **Shops**: General store with seed packets, tools, materials, food,
  crafting items; buy/sell with funds/stock/inventory validation.
- **Item data**: 20+ items with buy/sell values, categories, stack limits.
- **UI screens**: InventoryScreen (grid, filter, details, sell all),
  ShopScreen (listings, quantity, buy/sell, funds feedback).
- **Game integration**: Economy coins wired to HUD, inventory button
  opens InventoryScreen, shop interaction at world coordinates.

## 5. Controls

- **Virtual joystick** (left side): Touch and drag for movement in all directions.
- **Diagonal movement**: Normalized so speed doesn't increase diagonally.
- **Tool selection**: Hoe, Water, Seeds, Harvest buttons on HUD.
- **Seed selection**: When Seeds tool is active, specific seed type is chosen.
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
