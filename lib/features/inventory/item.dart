library;

import 'package:flutter/material.dart';

/// Categories used to group items in the inventory and shop.
enum ItemCategory { seed, crop, tool, material, food, crafting, special }

/// An item definition in the game inventory.
///
/// Each item has a unique [id], a human-readable [name], an optional
/// [description], a [category], a [stackLimit] for stacking, and an
/// [iconColor] used for procedural rendering when no sprite asset is
/// available. Items that can be traded have [buyValue] and [sellValue].
class Item {
  const Item({
    required this.id,
    required this.name,
    this.description = '',
    required this.category,
    this.stackLimit = 99,
    this.iconColor = Colors.white,
    this.buyValue,
    this.sellValue,
    this.isSellable = false,
    this.isBuyable = false,
    this.isProtectedFromSale = false,
  });

  /// Unique identifier for this item type.
  final String id;

  /// Human-readable display name.
  final String name;

  /// Short description shown in tooltips and inventory.
  final String description;

  /// Category for grouping items (seed, crop, tool, resource, etc.).
  final ItemCategory category;

  /// Maximum quantity per stack.
  final int stackLimit;

  /// Color used when rendering this item procedurally.
  final Color iconColor;

  /// Price in coins to buy one unit, or null if not buyable.
  final int? buyValue;

  /// Price in coins received when selling one unit, or null if not sellable.
  final int? sellValue;

  /// Whether this item can be sold to a shop or market stall.
  final bool isSellable;

  /// Whether this item can be bought from a shop.
  final bool isBuyable;

  /// Whether this item is explicitly protected from ordinary selling.
  final bool isProtectedFromSale;

  /// Returns true if this item can be traded (bought or sold).
  bool get isTradable => isBuyable || isSellable;

  /// Returns true if this item passes both [isSellable] and [ItemSellingPolicy].
  bool get canSell => ItemSellingPolicy.canSell(this);
}

/// Centralized item selling policy protecting essential progression items
/// (crop seeds, saplings, tools, equipment, and special quest/progression items).
class ItemSellingPolicy {
  ItemSellingPolicy._();

  static const Set<ItemCategory> protectedCategories = <ItemCategory>{
    ItemCategory.seed,
    ItemCategory.tool,
    ItemCategory.special,
  };

  static const Set<String> protectedItemIds = <String>{
    'seed_turnip',
    'seed_carrot',
    'seed_tomato',
    'seed_potato',
    'seed_strawberry',
    'sapling_apple',
    'sapling_cherry',
    'sapling_orange',
    'sapling_peach',
    'sapling_mango',
    'tool_hoe',
    'tool_watering_can',
    'tool_hoe_upgraded',
    'tool_watering_can_upgraded',
    'fishing_lure',
    'craft_seed_bag',
    'special_lucky_coin',
  };

  /// Returns true if [item] is protected from ordinary selling.
  static bool isProtected(Item item) {
    if (item.isProtectedFromSale) return true;
    if (protectedCategories.contains(item.category)) return true;
    if (protectedItemIds.contains(item.id)) return true;
    if (item.id.startsWith('seed_') ||
        item.id.startsWith('sapling_') ||
        item.id.startsWith('tool_') ||
        item.id.startsWith('special_')) {
      return true;
    }
    return false;
  }

  /// Returns true only when [item] is non-null, not protected, sellable,
  /// and has a positive [Item.sellValue].
  static bool canSell(Item? item) {
    if (item == null) return false;
    if (isProtected(item)) return false;
    if (!item.isSellable) return false;
    final price = item.sellValue;
    return price != null && price > 0;
  }
}

/// Seed item definitions.
class SeedItem {
  const SeedItem({required this.id, required this.name, required this.cropId});

  final String id;
  final String name;
  final String cropId;
}

/// Harvested crop item definitions.
class HarvestItem {
  const HarvestItem({
    required this.id,
    required this.name,
    required this.sellPrice,
  });

  final String id;
  final String name;
  final int sellPrice;
}

/// Tool types usable by the player.
enum ToolType { none, hoe, wateringCan, seeds, harvest }

/// Tool configuration.
class ToolConfig {
  const ToolConfig({
    required this.type,
    required this.name,
    required this.icon,
    this.description = '',
  });

  final ToolType type;
  final String name;
  final IconData icon;
  final String description;
}

/// A stack of items in a single inventory slot.
class InventorySlot {
  const InventorySlot({required this.itemId, required this.quantity});

  /// The item id stored in this slot.
  final String itemId;

  /// The quantity of this item in the slot.
  final int quantity;
}

/// Result of an inventory operation.
enum InventoryResult {
  success,
  inventoryFull,
  itemNotFound,
  insufficientQuantity,
  invalidSlot,
  stackLimitExceeded,
  invalidQuantity,
}

/// Error details for a failed inventory operation.
class InventoryError {
  const InventoryError({required this.result, required this.message});

  final InventoryResult result;
  final String message;
}

/// A concrete item instance with its definition and quantity.
class StackedItem {
  const StackedItem({required this.item, required this.quantity});

  final Item item;
  final int quantity;

  /// The total value if all units were sold at once.
  int get totalSellValue => (item.sellValue ?? 0) * quantity;

  /// The total cost if all units were bought at once.
  int get totalBuyValue => (item.buyValue ?? 0) * quantity;
}

/// Contract of the inventory feature module.
///
/// Phase 4 extends Phase 3's quantity-keyed inventory with slot-based
/// storage, stack split/merge, item movement, and full stack-limit
/// enforcement.
abstract class InventoryFeature {
  /// Maximum number of inventory slots.
  int get slotCount;

  /// Returns the number of currently occupied slots.
  int get occupiedSlotCount;

  /// Returns the number of free slots.
  int get freeSlotCount;

  /// Whether the inventory is full.
  bool get isFull;

  /// Returns all non-empty slots.
  List<InventorySlot> get slots;

  /// Returns the item definition for [itemId], or null if not registered.
  Item? itemDefinition(String itemId);

  /// Returns the quantity of [itemId] currently held.
  int quantityOf(String itemId);

  /// Adds [quantity] of [itemId] to inventory.
  ///
  /// Returns [InventoryResult] and the amount actually added.
  ({InventoryResult result, int added}) add(
    String itemId,
    int quantity, [
    Item? item,
  ]);

  /// Removes [quantity] of [itemId] from inventory.
  ///
  /// Returns [InventoryResult] and the amount actually removed.
  ({InventoryResult result, int removed}) remove(String itemId, int quantity);

  /// Checks whether at least [quantity] of [itemId] is available.
  bool has(String itemId, int quantity);

  /// Moves a stack from [fromSlot] to [toSlot].
  ///
  /// Returns [InventoryResult]. When stacks are compatible they are merged;
  /// otherwise the contents are swapped.
  InventoryResult move(int fromSlot, int toSlot);

  /// Splits [quantity] from [slotIndex] into a new slot.
  ///
  /// Returns [InventoryResult] and the index of the new slot when successful.
  ({InventoryResult result, int? newSlotIndex}) split(
    int slotIndex,
    int quantity,
  );

  /// Merges compatible stacks across all slots.
  ///
  /// Returns the number of merge operations performed.
  int mergeStacks();

  /// Clears all inventory.
  void clear();

  /// Sets the quantity of [itemId] directly (used for save/load).
  void setQuantity(String itemId, int quantity);

  /// Registers an [item] definition for use in the inventory system.
  void registerItem(Item item);

  /// Returns all registered item definitions.
  List<Item> get allItems;
}
