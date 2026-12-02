import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/fishing/fishing.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

void main() {
  group('FishingRegistry', () {
    late FishingRegistry registry;

    setUp(() {
      registry = createDefaultFishingRegistry();
    });

    test('registers all fish types', () {
      expect(registry.allFish.length, 6);
    });

    test('registers fishing locations', () {
      expect(registry.allLocations.length, 2);
    });

    test('fishById returns correct fish', () {
      final fish = registry.fishById('fish_minnow');
      expect(fish, isNotNull);
      expect(fish?.name, 'Minnow');
      expect(fish?.rarity, 'common');
      expect(fish?.sellValue, 5);
    });

    test('fishAvailableAt returns fish for location', () {
      final fish = registry.fishAvailableAt(
        'fishing_pond',
        hourOfDay: 10,
        seasonId: 'spring',
        weatherId: 'sunny',
      );
      expect(fish.length, 3);
    });

    test('fishAvailability respects hours', () {
      final fish = registry.fishAvailableAt(
        'fishing_pond',
        hourOfDay: 3,
        seasonId: 'spring',
        weatherId: 'sunny',
      );
      expect(fish.isEmpty, isTrue);
    });
  });

  group('FishingFeatureImpl', () {
    late FishingFeatureImpl fishing;
    late _TestInventory inventory;
    late _TestEconomy economy;

    setUp(() {
      inventory = _TestInventory();
      economy = _TestEconomy();
      fishing = FishingFeatureImpl(
        registry: createDefaultFishingRegistry(),
        inventory: inventory,
        economy: economy,
      );
    });

    test('starts idle', () {
      expect(fishing.state, FishingState.idle);
    });

    test('selectLocation sets current location', () {
      fishing.selectLocation('fishing_pond');
      expect(fishing.currentLocationId, 'fishing_pond');
    });

    test('cast transitions to casting state', () {
      fishing.selectLocation('fishing_pond');
      fishing.cast();
      expect(fishing.state, FishingState.casting);
    });

    test('update advances casting to waiting', () {
      fishing.selectLocation('fishing_pond');
      fishing.cast();
      fishing.update(2.0);
      expect(fishing.state, FishingState.waiting);
    });

    test('attemptCatch without bite returns failure', () {
      final result = fishing.attemptCatch();
      expect(result.success, isFalse);
    });

    test('addCatch adds fish to inventory', () {
      final fish = fishing.registry.fishById('fish_minnow')!;
      fishing.addCatch(fish);
      expect(inventory.quantityOf('fish_minnow'), 1);
    });

    test('serializes and deserializes fishing progress', () {
      final fish = fishing.registry.fishById('fish_minnow')!;
      fishing.addCatch(fish);
      fishing.addCatch(fish);

      final json = fishing.fishingProgressToJson();
      expect(json.length, 1);
      expect(json[0]['fishCaughtCount'], 2);

      final fishing2 = FishingFeatureImpl(
        registry: createDefaultFishingRegistry(),
        inventory: _TestInventory(),
        economy: _TestEconomy(),
      );
      fishing2.fishingProgressFromJson(json);
      expect(fishing2.fishCaughtCount, 2);
    });
  });
}

class _TestInventory implements InventoryFeature {
  final Map<String, int> _quantities = {};

  @override
  int get slotCount => 20;

  @override
  int get occupiedSlotCount => _quantities.length;

  @override
  int get freeSlotCount => 20 - _quantities.length;

  @override
  bool get isFull => _quantities.length >= 20;

  @override
  List<InventorySlot> get slots => _quantities.entries
      .map((e) => InventorySlot(itemId: e.key, quantity: e.value))
      .toList();

  @override
  Item? itemDefinition(String itemId) => null;

  @override
  int quantityOf(String itemId) => _quantities[itemId] ?? 0;

  @override
  ({InventoryResult result, int added}) add(
    String itemId,
    int quantity, [
    Item? item,
  ]) {
    _quantities[itemId] = (_quantities[itemId] ?? 0) + quantity;
    return (result: InventoryResult.success, added: quantity);
  }

  @override
  ({InventoryResult result, int removed}) remove(String itemId, int quantity) {
    final current = _quantities[itemId] ?? 0;
    final removed = quantity.clamp(0, current);
    _quantities[itemId] = current - removed;
    if (_quantities[itemId] == 0) {
      _quantities.remove(itemId);
    }
    return (result: InventoryResult.success, removed: removed);
  }

  @override
  bool has(String itemId, int quantity) =>
      (_quantities[itemId] ?? 0) >= quantity;

  @override
  InventoryResult move(int fromSlot, int toSlot) => InventoryResult.success;

  @override
  ({InventoryResult result, int? newSlotIndex}) split(
    int slotIndex,
    int quantity,
  ) {
    return (result: InventoryResult.success, newSlotIndex: null);
  }

  @override
  int mergeStacks() => 0;

  @override
  void clear() => _quantities.clear();

  @override
  void setQuantity(String itemId, int quantity) {
    _quantities[itemId] = quantity;
  }

  @override
  void registerItem(Item item) {}

  @override
  List<Item> get allItems => const [];
}

class _TestEconomy implements EconomyFeature {
  @override
  int get coins => 0;

  @override
  bool canAfford(int amount) => true;

  @override
  List<Transaction> get transactions => const [];

  @override
  ({EconomyResult result, int newBalance}) addCoins(int amount) {
    return (result: EconomyResult.success, newBalance: amount);
  }

  @override
  ({EconomyResult result, int newBalance}) removeCoins(int amount) {
    return (result: EconomyResult.success, newBalance: 0);
  }

  @override
  ({EconomyResult result, int totalCost, int newBalance}) buyItem(
    String itemId,
    int quantity,
    int unitPrice,
  ) {
    return (result: EconomyResult.success, totalCost: 0, newBalance: 0);
  }

  @override
  ({EconomyResult result, int totalEarnings, int newBalance}) sellItem(
    String itemId,
    int quantity,
    int unitPrice,
  ) {
    return (result: EconomyResult.success, totalEarnings: 0, newBalance: 0);
  }

  @override
  void setCoins(int amount) {}

  @override
  void clearTransactions() {}
}
