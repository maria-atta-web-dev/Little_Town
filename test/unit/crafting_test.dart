import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/crafting/crafting.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

void main() {
  group('CraftingRegistry', () {
    late CraftingRegistry registry;

    setUp(() {
      registry = createDefaultCraftingRegistry();
    });

    test('registers all sample recipes', () {
      expect(registry.allRecipes.length, 5);
    });

    test('recipeById returns correct recipe', () {
      final recipe = registry.recipeById('wooden_fence');
      expect(recipe, isNotNull);
      expect(recipe?.name, 'Wooden Fence');
      expect(recipe?.outputItemId, 'wooden_fence');
      expect(recipe?.outputQuantity, 1);
    });

    test('canCraft checks ingredients', () {
      final recipe = registry.recipeById('wooden_fence')!;
      expect(
        recipe.canCraft({'material_wood': 5, 'material_fiber': 2}),
        isTrue,
      );
      expect(
        recipe.canCraft({'material_wood': 3, 'material_fiber': 2}),
        isFalse,
      );
    });
  });

  group('CraftingFeatureImpl', () {
    late CraftingFeatureImpl crafting;
    late _TestInventory inventory;

    setUp(() {
      inventory = _TestInventory();
      crafting = CraftingFeatureImpl(
        registry: createDefaultCraftingRegistry(),
        inventory: inventory,
      );
    });

    test('starts with unlocked recipes', () {
      expect(crafting.unlockedRecipes.length, 5);
    });

    test('canCraft returns false when insufficient ingredients', () {
      expect(crafting.canCraft('wooden_fence'), isFalse);
    });

    test('canCraft returns true when sufficient ingredients', () {
      inventory.setQuantity('material_wood', 10);
      inventory.setQuantity('material_fiber', 5);
      expect(crafting.canCraft('wooden_fence'), isTrue);
    });

    test('craft consumes ingredients and adds output', () {
      inventory.setQuantity('material_wood', 10);
      inventory.setQuantity('material_fiber', 5);

      final result = crafting.craft('wooden_fence');
      expect(result.success, isTrue);
      expect(result.outputItemId, 'wooden_fence');
      expect(result.outputQuantity, 1);
    });

    test('craft fails with insufficient ingredients', () {
      final result = crafting.craft('wooden_fence');
      expect(result.success, isFalse);
      expect(result.message, contains('Not enough'));
    });

    test('tracks timesCrafted', () {
      inventory.setQuantity('material_wood', 50);
      inventory.setQuantity('material_fiber', 25);

      crafting.craft('wooden_fence');
      crafting.craft('wooden_fence');

      final state = crafting.stateFor('wooden_fence');
      expect(state.timesCrafted, 2);
    });

    test('serializes and deserializes recipe states', () {
      inventory.setQuantity('material_wood', 10);
      inventory.setQuantity('material_fiber', 5);
      crafting.craft('wooden_fence');

      final json = crafting.recipeStatesToJson();
      expect(json.length, 1);

      final crafting2 = CraftingFeatureImpl(
        registry: createDefaultCraftingRegistry(),
        inventory: _TestInventory(),
      );
      crafting2.recipeStatesFromJson(json);

      final state = crafting2.stateFor('wooden_fence');
      expect(state.timesCrafted, 1);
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
