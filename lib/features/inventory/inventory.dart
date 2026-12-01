/// Inventory feature module.
///
/// Phase 1 establishes the module boundary. Item stacking and storage are
/// implemented in Phase 2.
library;

/// Contract of the inventory feature module.
abstract class InventoryFeature {
  /// Current item quantities keyed by item id.
  Map<String, int> get items;
}
