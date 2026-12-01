import 'inventory.dart';
import 'item.dart';

/// Concrete implementation of [InventoryFeature].
///
/// Maintains item quantities keyed by item id. Supports adding, removing,
/// checking quantities, and stack limits per item definition.
class InventoryFeatureImpl implements InventoryFeature {
  InventoryFeatureImpl();

  final Map<String, int> _items = <String, int>{};

  @override
  Map<String, int> get items => Map.unmodifiable(_items);

  /// Returns the quantity of [itemId] currently held.
  int quantityOf(String itemId) => _items[itemId] ?? 0;

  /// Adds [quantity] of [itemId] to inventory.
  ///
  /// Returns the amount actually added (respecting stack limits).
  int add(String itemId, int quantity, [Item? item]) {
    if (quantity <= 0) {
      return 0;
    }

    final current = _items[itemId] ?? 0;
    final maxStack = item?.stackLimit ?? 99;
    final space = maxStack - current;
    final toAdd = quantity.clamp(0, space);

    if (toAdd > 0) {
      _items[itemId] = current + toAdd;
    }
    return toAdd;
  }

  /// Removes [quantity] of [itemId] from inventory.
  ///
  /// Returns the amount actually removed.
  int remove(String itemId, int quantity) {
    if (quantity <= 0) {
      return 0;
    }

    final current = _items[itemId] ?? 0;
    final toRemove = quantity.clamp(0, current);

    if (toRemove > 0) {
      final newValue = current - toRemove;
      if (newValue <= 0) {
        _items.remove(itemId);
      } else {
        _items[itemId] = newValue;
      }
    }
    return toRemove;
  }

  /// Checks whether at least [quantity] of [itemId] is available.
  bool has(String itemId, int quantity) => quantityOf(itemId) >= quantity;

  /// Clears all inventory.
  void clear() {
    _items.clear();
  }

  /// Sets the quantity of [itemId] directly (used for save/load).
  void setQuantity(String itemId, int quantity) {
    if (quantity <= 0) {
      _items.remove(itemId);
    } else {
      _items[itemId] = quantity;
    }
  }
}

/// Seed registry for looking up seed definitions by crop id.
class SeedRegistry {
  SeedRegistry();

  final Map<String, SeedItem> _seedsByCropId = <String, SeedItem>{};
  final Map<String, SeedItem> _seedsById = <String, SeedItem>{};

  /// Registers a [seed] definition.
  void register(SeedItem seed) {
    _seedsById[seed.id] = seed;
    _seedsByCropId[seed.cropId] = seed;
  }

  /// Returns the seed for [cropId], or null if not registered.
  SeedItem? seedForCrop(String cropId) => _seedsByCropId[cropId];

  /// Returns the seed with [seedId], or null if not found.
  SeedItem? seedById(String seedId) => _seedsById[seedId];

  /// Returns all registered seeds.
  List<SeedItem> get allSeeds => List.unmodifiable(_seedsById.values);
}

/// Harvest registry for looking up harvest definitions.
class HarvestRegistry {
  HarvestRegistry();

  final Map<String, HarvestItem> _harvestsById = <String, HarvestItem>{};

  /// Registers a [harvest] definition.
  void register(HarvestItem harvest) {
    _harvestsById[harvest.id] = harvest;
  }

  /// Returns the harvest definition with [harvestId], or null if not found.
  HarvestItem? harvestById(String harvestId) => _harvestsById[harvestId];

  /// Returns all registered harvest items.
  List<HarvestItem> get allHarvests => List.unmodifiable(_harvestsById.values);
}

/// Available tool definitions.
class ToolRegistry {
  ToolRegistry();

  final Map<ToolType, ToolConfig> _tools = <ToolType, ToolConfig>{};

  /// Registers a [tool] configuration.
  void register(ToolConfig tool) {
    _tools[tool.type] = tool;
  }

  /// Returns the config for [type], or null if not registered.
  ToolConfig? configFor(ToolType type) => _tools[type];

  /// Returns all registered tools.
  List<ToolConfig> get allTools => List.unmodifiable(_tools.values);
}
