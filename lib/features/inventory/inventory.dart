library;

import 'item.dart';

export 'item.dart';
export 'inventory_impl.dart';

/// Inventory feature module.
///
/// Phase 3 implements a functional inventory system with item quantities,
/// stack limits, seed/harvest registries, and tool definitions.

/// Contract of the inventory feature module.
abstract class InventoryFeature {
  /// Current item quantities keyed by item id.
  Map<String, int> get items;

  /// Returns the quantity of [itemId] currently held.
  int quantityOf(String itemId);

  /// Adds [quantity] of [itemId] to inventory. Returns amount actually added.
  int add(String itemId, int quantity, [Item? item]);

  /// Removes [quantity] of [itemId] from inventory. Returns amount removed.
  int remove(String itemId, int quantity);

  /// Checks whether at least [quantity] of [itemId] is available.
  bool has(String itemId, int quantity);
}
