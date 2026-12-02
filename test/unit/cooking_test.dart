import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/cooking/cooking.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

void main() {
  group('CookingRecipeRegistry', () {
    late CookingRecipeRegistry registry;

    setUp(() {
      registry = createDefaultCookingRecipeRegistry();
    });

    test('registers all sample recipes', () {
      expect(registry.allRecipes.length, 5);
    });

    test('recipeById returns correct recipe', () {
      final recipe = registry.recipeById('recipe_vegetable_soup');
      expect(recipe, isNotNull);
      expect(recipe?.name, 'Vegetable Soup');
      expect(recipe?.energyRestored, 25);
    });

    test('canCook checks ingredients', () {
      final recipe = registry.recipeById('recipe_vegetable_soup')!;
      expect(recipe.canCook({'turnip': 1, 'carrot': 1}), isTrue);
      expect(recipe.canCook({'turnip': 1}), isFalse);
    });
  });

  group('CookingFeatureImpl', () {
    late CookingFeatureImpl cooking;
    late _TestInventory inventory;

    setUp(() {
      inventory = _TestInventory();
      cooking = CookingFeatureImpl(
        registry: createDefaultCookingRecipeRegistry(),
        inventory: inventory,
        economy: _TestEconomy(),
      );
    });

    test('starts with unlocked recipes', () {
      expect(cooking.unlockedRecipes.length, 5);
    });

    test('canCook returns false when insufficient ingredients', () {
      expect(cooking.canCook('recipe_vegetable_soup'), isFalse);
    });

    test('canCook returns true when sufficient ingredients', () {
      inventory.setQuantity('turnip', 2);
      inventory.setQuantity('carrot', 2);
      expect(cooking.canCook('recipe_vegetable_soup'), isTrue);
    });

    test('cook consumes ingredients and adds output', () {
      inventory.setQuantity('turnip', 2);
      inventory.setQuantity('carrot', 2);

      final result = cooking.cook('recipe_vegetable_soup');
      expect(result.success, isTrue);
      expect(result.outputItemId, 'vegetable_soup');
      expect(result.outputQuantity, 1);
      expect(result.energyRestored, 25);
    });

    test('cook fails with insufficient ingredients', () {
      final result = cooking.cook('recipe_vegetable_soup');
      expect(result.success, isFalse);
      expect(result.message, contains('Not enough'));
    });

    test('tracks timesCooked', () {
      inventory.setQuantity('turnip', 10);
      inventory.setQuantity('carrot', 10);

      cooking.cook('recipe_vegetable_soup');
      cooking.cook('recipe_vegetable_soup');

      final state = cooking.stateFor('recipe_vegetable_soup');
      expect(state.timesCooked, 2);
    });

    test('serializes and deserializes recipe states', () {
      inventory.setQuantity('turnip', 10);
      inventory.setQuantity('carrot', 10);
      cooking.cook('recipe_vegetable_soup');

      final json = cooking.recipeStatesToJson();
      expect(json.length, 1);

      final cooking2 = CookingFeatureImpl(
        registry: createDefaultCookingRecipeRegistry(),
        inventory: _TestInventory(),
        economy: _TestEconomy(),
      );
      cooking2.recipeStatesFromJson(json);

      final state = cooking2.stateFor('recipe_vegetable_soup');
      expect(state.timesCooked, 1);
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
