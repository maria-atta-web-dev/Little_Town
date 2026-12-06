import 'package:my_little_town/features/inventory/inventory.dart';

/// Result of a storage transfer operation.
enum StorageTransferResult {
  success,
  invalidQuantity,
  insufficientItems,
  inventoryFull,
}

/// Persistent farm storage chest shared by the player and hired workers.
abstract class FarmStorageFeature {
  Map<String, int> get items;
  int get totalItemCount;
  int quantityOf(String itemId);

  StorageTransferResult depositDirect(String itemId, int quantity);
  bool consumeDirect(String itemId, int quantity);
  StorageTransferResult depositFromInventory(
    InventoryFeature inventory,
    String itemId,
    int quantity,
  );
  StorageTransferResult withdrawToInventory(
    InventoryFeature inventory,
    String itemId,
    int quantity,
    ItemRegistry itemRegistry,
  );

  Map<String, int> toJson();
  void fromJson(Map<String, int> json);
  void clear();
}

/// Concrete implementation of [FarmStorageFeature].
class FarmStorageImpl implements FarmStorageFeature {
  final Map<String, int> _items = <String, int>{};

  @override
  Map<String, int> get items => Map<String, int>.unmodifiable(_items);

  @override
  int get totalItemCount => _items.values.fold<int>(0, (sum, qty) => sum + qty);

  @override
  int quantityOf(String itemId) => _items[itemId] ?? 0;

  @override
  StorageTransferResult depositDirect(String itemId, int quantity) {
    if (quantity <= 0 || itemId.isEmpty) {
      return StorageTransferResult.invalidQuantity;
    }
    _items[itemId] = (_items[itemId] ?? 0) + quantity;
    return StorageTransferResult.success;
  }

  @override
  bool consumeDirect(String itemId, int quantity) {
    if (quantity <= 0) return false;
    final available = _items[itemId] ?? 0;
    if (available < quantity) return false;
    final remaining = available - quantity;
    if (remaining <= 0) {
      _items.remove(itemId);
    } else {
      _items[itemId] = remaining;
    }
    return true;
  }

  @override
  StorageTransferResult depositFromInventory(
    InventoryFeature inventory,
    String itemId,
    int quantity,
  ) {
    if (quantity <= 0) {
      return StorageTransferResult.invalidQuantity;
    }
    if (!inventory.has(itemId, quantity)) {
      return StorageTransferResult.insufficientItems;
    }
    final removed = inventory.remove(itemId, quantity);
    if (removed.removed <= 0) {
      return StorageTransferResult.insufficientItems;
    }
    _items[itemId] = (_items[itemId] ?? 0) + removed.removed;
    return StorageTransferResult.success;
  }

  @override
  StorageTransferResult withdrawToInventory(
    InventoryFeature inventory,
    String itemId,
    int quantity,
    ItemRegistry itemRegistry,
  ) {
    if (quantity <= 0) {
      return StorageTransferResult.invalidQuantity;
    }
    final available = _items[itemId] ?? 0;
    if (available < quantity) {
      return StorageTransferResult.insufficientItems;
    }
    final def = itemRegistry.itemById(itemId);
    final added = inventory.add(itemId, quantity, def);
    if (added.added <= 0) {
      return StorageTransferResult.inventoryFull;
    }
    final remaining = available - added.added;
    if (remaining <= 0) {
      _items.remove(itemId);
    } else {
      _items[itemId] = remaining;
    }
    return StorageTransferResult.success;
  }

  @override
  Map<String, int> toJson() => Map<String, int>.from(_items);

  @override
  void fromJson(Map<String, int> json) {
    _items.clear();
    for (final entry in json.entries) {
      if (entry.value > 0) {
        _items[entry.key] = entry.value;
      }
    }
  }

  @override
  void clear() {
    _items.clear();
  }
}
