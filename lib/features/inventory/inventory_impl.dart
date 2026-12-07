import 'item.dart';

/// Concrete implementation of [InventoryFeature].
///
/// Maintains slot-based storage with stack limits, split/merge, and item
/// movement. All operations validate against stack limits and slot
/// availability.
class InventoryFeatureImpl implements InventoryFeature {
  InventoryFeatureImpl({this.slotCount = 36});

  @override
  final int slotCount;

  final List<InventorySlot> _slots = <InventorySlot>[];
  final Map<String, Item> _itemDefinitions = <String, Item>{};

  @override
  int get occupiedSlotCount => _slots.length;

  @override
  int get freeSlotCount => slotCount - _slots.length;

  @override
  bool get isFull => _slots.length >= slotCount;

  @override
  List<InventorySlot> get slots =>
      List<InventorySlot>.from(_slots)
        ..sort((a, b) => a.itemId.compareTo(b.itemId));

  @override
  Item? itemDefinition(String itemId) => _itemDefinitions[itemId];

  @override
  int quantityOf(String itemId) => _slots
      .where((s) => s.itemId == itemId)
      .fold(0, (sum, s) => sum + s.quantity);

  /// Returns whether all [quantity] units of [itemId] fit into inventory
  /// without exceeding stack limits or available slot count.
  bool canFitAll(String itemId, int quantity, [Item? item]) {
    if (quantity <= 0) return false;
    final definition = item ?? _itemDefinitions[itemId];
    final maxStack = definition?.stackLimit ?? 99;
    final current = quantityOf(itemId);
    if (current == 0 && quantity > maxStack) {
      return false;
    }
    var remaining = quantity;
    for (final slot in _slots) {
      if (slot.itemId != itemId) continue;
      final space = maxStack - slot.quantity;
      if (space > 0) {
        remaining -= space;
        if (remaining <= 0) return true;
      }
    }
    final slotsNeeded = (remaining + maxStack - 1) ~/ maxStack;
    return slotsNeeded <= freeSlotCount;
  }

  @override
  ({InventoryResult result, int added}) add(
    String itemId,
    int quantity, [
    Item? item,
  ]) {
    if (quantity <= 0) {
      return (result: InventoryResult.invalidQuantity, added: 0);
    }

    final definition = item ?? _itemDefinitions[itemId];
    final maxStack = definition?.stackLimit ?? 99;
    final current = quantityOf(itemId);

    if (current == 0 && quantity > maxStack) {
      return (result: InventoryResult.stackLimitExceeded, added: 0);
    }

    var remaining = quantity;
    var totalAdded = 0;

    // Fill existing stacks first
    for (int i = 0; i < _slots.length && remaining > 0; i++) {
      final slot = _slots[i];
      if (slot.itemId != itemId) continue;
      final space = maxStack - slot.quantity;
      if (space <= 0) continue;
      final toAdd = remaining.clamp(0, space);
      _slots[i] = InventorySlot(
        itemId: itemId,
        quantity: slot.quantity + toAdd,
      );
      remaining -= toAdd;
      totalAdded += toAdd;
    }

    // Create new slots for any remaining quantity
    while (remaining > 0) {
      if (isFull) break;
      final toAdd = remaining.clamp(0, maxStack);
      _slots.add(InventorySlot(itemId: itemId, quantity: toAdd));
      remaining -= toAdd;
      totalAdded += toAdd;
    }

    if (totalAdded == 0) {
      final current = quantityOf(itemId);
      if (current >= maxStack) {
        return (result: InventoryResult.stackLimitExceeded, added: 0);
      }
      return (result: InventoryResult.inventoryFull, added: 0);
    }

    return (result: InventoryResult.success, added: totalAdded);
  }

  @override
  ({InventoryResult result, int removed}) remove(String itemId, int quantity) {
    if (quantity <= 0) {
      return (result: InventoryResult.invalidQuantity, removed: 0);
    }

    var totalRemoved = 0;
    var remaining = quantity;

    for (int i = _slots.length - 1; i >= 0 && remaining > 0; i--) {
      if (_slots[i].itemId != itemId) continue;
      final toRemove = remaining.clamp(0, _slots[i].quantity);
      final newQty = _slots[i].quantity - toRemove;
      if (newQty <= 0) {
        _slots.removeAt(i);
      } else {
        _slots[i] = InventorySlot(itemId: itemId, quantity: newQty);
      }
      remaining -= toRemove;
      totalRemoved += toRemove;
    }

    if (totalRemoved == 0) {
      return (result: InventoryResult.itemNotFound, removed: 0);
    }

    return (result: InventoryResult.success, removed: totalRemoved);
  }

  @override
  bool has(String itemId, int quantity) => quantityOf(itemId) >= quantity;

  @override
  InventoryResult move(int fromSlot, int toSlot) {
    if (fromSlot < 0 || fromSlot >= _slots.length) {
      return InventoryResult.invalidSlot;
    }
    if (toSlot < 0 || toSlot >= _slots.length) {
      return InventoryResult.invalidSlot;
    }
    if (fromSlot == toSlot) {
      return InventoryResult.success;
    }

    final from = _slots[fromSlot];
    final to = _slots[toSlot];

    if (from.itemId == to.itemId) {
      // Same item: merge stacks
      final definition = _itemDefinitions[from.itemId];
      final maxStack = definition?.stackLimit ?? 99;
      final space = maxStack - to.quantity;
      if (space > 0) {
        final toMove = from.quantity.clamp(0, space);
        _slots[toSlot] = InventorySlot(
          itemId: to.itemId,
          quantity: to.quantity + toMove,
        );
        final remaining = from.quantity - toMove;
        if (remaining <= 0) {
          _slots.removeAt(fromSlot);
          // Adjust toSlot if it was after fromSlot
          if (fromSlot < toSlot) {
            // toSlot index shifts down by 1 after removal
          }
        } else {
          _slots[fromSlot] = InventorySlot(
            itemId: from.itemId,
            quantity: remaining,
          );
        }
      }
      return InventoryResult.success;
    }

    // Different items: swap slots
    _slots[fromSlot] = to;
    _slots[toSlot] = from;
    return InventoryResult.success;
  }

  @override
  ({InventoryResult result, int? newSlotIndex}) split(
    int slotIndex,
    int quantity,
  ) {
    if (slotIndex < 0 || slotIndex >= _slots.length) {
      return (result: InventoryResult.invalidSlot, newSlotIndex: null);
    }

    final target = _slots[slotIndex];
    if (quantity <= 0 || quantity >= target.quantity) {
      return (result: InventoryResult.invalidQuantity, newSlotIndex: null);
    }

    if (isFull) {
      return (result: InventoryResult.inventoryFull, newSlotIndex: null);
    }

    _slots[slotIndex] = InventorySlot(
      itemId: target.itemId,
      quantity: target.quantity - quantity,
    );
    _slots.add(InventorySlot(itemId: target.itemId, quantity: quantity));

    return (result: InventoryResult.success, newSlotIndex: _slots.length - 1);
  }

  @override
  int mergeStacks() {
    int merges = 0;
    var i = 0;
    while (i < _slots.length) {
      final itemId = _slots[i].itemId;
      final definition = _itemDefinitions[itemId];
      final maxStack = definition?.stackLimit ?? 99;

      if (_slots[i].quantity >= maxStack) {
        i++;
        continue;
      }

      var merged = false;
      var j = i + 1;
      while (j < _slots.length) {
        if (_slots[j].itemId != itemId) {
          j++;
          continue;
        }

        final space = maxStack - _slots[i].quantity;
        if (space <= 0) break;

        final toMove = _slots[j].quantity.clamp(0, space);
        _slots[i] = InventorySlot(
          itemId: itemId,
          quantity: _slots[i].quantity + toMove,
        );

        final remaining = _slots[j].quantity - toMove;
        if (remaining <= 0) {
          _slots.removeAt(j);
        } else {
          _slots[j] = InventorySlot(itemId: itemId, quantity: remaining);
          j++;
        }

        merges++;
        merged = true;
        break;
      }

      if (!merged) {
        i++;
      }
    }

    return merges;
  }

  @override
  void clear() {
    _slots.clear();
  }

  @override
  void setQuantity(String itemId, int quantity) {
    if (quantity <= 0) {
      _slots.removeWhere((s) => s.itemId == itemId);
    } else {
      _slots.removeWhere((s) => s.itemId == itemId);
      final definition = _itemDefinitions[itemId];
      final maxStack = definition?.stackLimit ?? 99;
      var remaining = quantity;
      while (remaining > 0) {
        final toAdd = remaining.clamp(0, maxStack);
        _slots.add(InventorySlot(itemId: itemId, quantity: toAdd));
        remaining -= toAdd;
      }
    }
  }

  @override
  void registerItem(Item item) {
    _itemDefinitions[item.id] = item;
  }

  @override
  List<Item> get allItems => List.unmodifiable(_itemDefinitions.values);

  /// Serializes all item quantities to a JSON-compatible map (summed by itemId).
  Map<String, int> toJson() {
    final result = <String, int>{};
    for (final slot in _slots) {
      result[slot.itemId] = (result[slot.itemId] ?? 0) + slot.quantity;
    }
    return Map.unmodifiable(result);
  }

  /// Restores item quantities from a JSON-compatible map.
  void fromJson(Map<String, dynamic> json) {
    _slots.clear();
    json.forEach((key, value) {
      if (value is num && value.toInt() > 0) {
        final maxStack = _itemDefinitions[key]?.stackLimit ?? 99;
        var remaining = value.toInt();
        while (remaining > 0 && !isFull) {
          final chunk = remaining.clamp(0, maxStack);
          _slots.add(InventorySlot(itemId: key, quantity: chunk));
          remaining -= chunk;
        }
      }
    });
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
