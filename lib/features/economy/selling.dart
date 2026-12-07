library;

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Result of a sell operation.
enum SellResult {
  success,
  itemNotFound,
  insufficientQuantity,
  itemNotSellable,
  invalidQuantity,
}

/// Error details for a failed sell operation.
class SellError {
  const SellError({required this.result, required this.message});

  final SellResult result;
  final String message;
}

/// Contract for selling items from inventory for coins.
///
/// Provides a standalone selling path (e.g., shipping bin) that is
/// independent of the shop UI.
abstract class SellingFeature {
  /// Returns all items in inventory that can be sold.
  List<SellableItem> get sellableItems;

  /// Returns the sellable item for [itemId], or null if not sellable.
  SellableItem? sellableFor(String itemId);

  /// Attempts to sell [quantity] of [itemId].
  ///
  /// Validates inventory quantity and sellability before completing.
  ({SellResult result, int totalEarnings, int newBalance}) sell(
    String itemId,
    int quantity,
  );
}

/// A sellable item with its current inventory quantity and sell price.
class SellableItem {
  const SellableItem({
    required this.itemId,
    required this.itemName,
    required this.description,
    required this.sellPrice,
    required this.quantity,
    required this.category,
    this.itemCategory = ItemCategory.material,
    this.iconColor,
  });

  final String itemId;
  final String itemName;
  final String description;
  final int sellPrice;
  final int quantity;
  final String category;
  final ItemCategory itemCategory;
  final int? iconColor;

  /// The total earnings if all units are sold.
  int get totalValue => sellPrice * quantity;
}

/// Concrete implementation of [SellingFeature].
///
/// Uses the economy and inventory features to sell items and add coins
/// to the player's balance.
class SellingFeatureImpl implements SellingFeature {
  SellingFeatureImpl({
    required this._economy,
    required this._inventory,
    required this._itemRegistry,
  });

  final EconomyFeature _economy;
  final InventoryFeature _inventory;
  final ItemRegistry _itemRegistry;

  @override
  List<SellableItem> get sellableItems {
    final result = <SellableItem>[];
    for (final slot in _inventory.slots) {
      if (slot.quantity <= 0) continue;
      final item = _itemRegistry.itemById(slot.itemId);
      if (item == null || !ItemSellingPolicy.canSell(item)) {
        continue;
      }
      result.add(
        SellableItem(
          itemId: item.id,
          itemName: item.name,
          description: item.description,
          sellPrice: item.sellValue!,
          quantity: slot.quantity,
          category: _categoryName(item.category),
          itemCategory: item.category,
          iconColor: item.iconColor.toARGB32(),
        ),
      );
    }
    return result;
  }

  @override
  SellableItem? sellableFor(String itemId) {
    final item = _itemRegistry.itemById(itemId);
    if (item == null || !ItemSellingPolicy.canSell(item)) {
      return null;
    }
    final quantity = _inventory.quantityOf(itemId);
    if (quantity <= 0) {
      return null;
    }
    return SellableItem(
      itemId: item.id,
      itemName: item.name,
      description: item.description,
      sellPrice: item.sellValue!,
      quantity: quantity,
      category: _categoryName(item.category),
      itemCategory: item.category,
      iconColor: item.iconColor.toARGB32(),
    );
  }

  @override
  ({SellResult result, int totalEarnings, int newBalance}) sell(
    String itemId,
    int quantity,
  ) {
    if (quantity <= 0) {
      return (
        result: SellResult.invalidQuantity,
        totalEarnings: 0,
        newBalance: _economy.coins,
      );
    }

    final item = _itemRegistry.itemById(itemId);
    if (item == null) {
      return (
        result: SellResult.itemNotFound,
        totalEarnings: 0,
        newBalance: _economy.coins,
      );
    }

    if (!ItemSellingPolicy.canSell(item)) {
      return (
        result: SellResult.itemNotSellable,
        totalEarnings: 0,
        newBalance: _economy.coins,
      );
    }

    final available = _inventory.quantityOf(itemId);
    if (available < quantity) {
      return (
        result: SellResult.insufficientQuantity,
        totalEarnings: 0,
        newBalance: _economy.coins,
      );
    }

    final totalEarnings = quantity * item.sellValue!;

    final removeResult = _inventory.remove(itemId, quantity);
    if (removeResult.result != InventoryResult.success ||
        removeResult.removed != quantity) {
      if (removeResult.removed > 0) {
        _inventory.add(itemId, removeResult.removed, item);
      }
      return (
        result: SellResult.insufficientQuantity,
        totalEarnings: 0,
        newBalance: _economy.coins,
      );
    }

    final addResult = _economy.addCoins(totalEarnings);
    if (addResult.result != EconomyResult.success) {
      _inventory.add(itemId, removeResult.removed, item);
      return (
        result: SellResult.insufficientQuantity,
        totalEarnings: 0,
        newBalance: _economy.coins,
      );
    }

    return (
      result: SellResult.success,
      totalEarnings: totalEarnings,
      newBalance: _economy.coins,
    );
  }

  String _categoryName(ItemCategory category) {
    switch (category) {
      case ItemCategory.seed:
        return 'Seeds';
      case ItemCategory.crop:
        return 'Crops';
      case ItemCategory.tool:
        return 'Tools';
      case ItemCategory.material:
        return 'Materials';
      case ItemCategory.food:
        return 'Food';
      case ItemCategory.crafting:
        return 'Crafting';
      case ItemCategory.special:
        return 'Special';
    }
  }
}

/// Builds a selling feature connected to the given economy, inventory,
/// and item registry.
SellingFeature createSellingFeature({
  required EconomyFeature economy,
  required InventoryFeature inventory,
  required ItemRegistry itemRegistry,
}) {
  return SellingFeatureImpl(
    economy: economy,
    inventory: inventory,
    itemRegistry: itemRegistry,
  );
}
