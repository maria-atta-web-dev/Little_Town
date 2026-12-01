import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/inventory/item.dart';
import 'package:my_little_town/features/inventory/item_registry.dart';

void main() {
  group('InventoryFeatureImpl', () {
    late InventoryFeatureImpl inventory;
    late ItemRegistry itemRegistry;

    setUp(() {
      inventory = InventoryFeatureImpl(slotCount: 12);
      itemRegistry = createDefaultItemRegistry();

      for (final item in itemRegistry.allItems) {
        inventory.registerItem(item);
      }
    });

    test('starts empty', () {
      expect(inventory.occupiedSlotCount, 0);
      expect(inventory.freeSlotCount, 12);
      expect(inventory.isFull, isFalse);
    });

    test('adds items and respects stack limits', () {
      final result = inventory.add('seed_turnip', 5);
      expect(result.result, InventoryResult.success);
      expect(result.added, 5);
      expect(inventory.quantityOf('seed_turnip'), 5);
    });

    test('rejects add when inventory is full', () {
      // Fill all 12 slots with different items
      final items = itemRegistry.allItems.take(12).toList();
      for (final item in items) {
        inventory.add(item.id, 1);
      }
      expect(inventory.isFull, isTrue);

      final result = inventory.add('special_lucky_coin', 1);
      expect(result.result, InventoryResult.inventoryFull);
      expect(result.added, 0);
    });

    test('respects stack limits', () {
      final result = inventory.add('tool_hoe', 5);
      expect(result.result, InventoryResult.stackLimitExceeded);
      expect(result.added, 0);
    });

    test('removes items', () {
      inventory.add('seed_turnip', 10);
      final result = inventory.remove('seed_turnip', 3);
      expect(result.result, InventoryResult.success);
      expect(result.removed, 3);
      expect(inventory.quantityOf('seed_turnip'), 7);
    });

    test('removing more than available removes all', () {
      inventory.add('seed_turnip', 3);
      final result = inventory.remove('seed_turnip', 10);
      expect(result.removed, 3);
      expect(inventory.quantityOf('seed_turnip'), 0);
    });

    test('checks item availability', () {
      inventory.add('turnip', 5);
      expect(inventory.has('turnip', 3), isTrue);
      expect(inventory.has('turnip', 6), isFalse);
      expect(inventory.has('nonexistent', 1), isFalse);
    });

    test('mergeStacks combines compatible stacks', () {
      // Stack limit is 99, add 50 then 50 of same item - they merge into one slot
      inventory.add('seed_turnip', 50);
      expect(inventory.occupiedSlotCount, 1);

      // Adding more of same item should merge into existing slot
      inventory.add('seed_turnip', 40);
      expect(inventory.occupiedSlotCount, 1);
      expect(inventory.quantityOf('seed_turnip'), 90);
    });

    test('move swaps different items', () {
      inventory.add('seed_turnip', 5);
      inventory.add('seed_carrot', 3);

      inventory.move(0, 1);
      expect(inventory.quantityOf('seed_turnip'), 5);
      expect(inventory.quantityOf('seed_carrot'), 3);
    });

    test('split creates new slot', () {
      inventory.add('seed_turnip', 10);
      final result = inventory.split(0, 4);
      expect(result.result, InventoryResult.success);
      expect(result.newSlotIndex, isNotNull);
      expect(inventory.quantityOf('seed_turnip'), 10);
      expect(inventory.occupiedSlotCount, 2);
    });

    test('rejects invalid split', () {
      inventory.add('seed_turnip', 5);
      final result = inventory.split(0, 5);
      expect(result.result, InventoryResult.invalidQuantity);
      expect(result.newSlotIndex, isNull);
    });
  });

  group('ItemRegistry', () {
    test('registers and looks up items', () {
      final registry = createDefaultItemRegistry();

      expect(registry.itemById('seed_turnip'), isNotNull);
      expect(registry.itemById('turnip'), isNotNull);
      expect(registry.itemById('nonexistent'), isNull);

      final turnip = registry.itemById('turnip');
      expect(turnip?.name, 'Turnip');
      expect(turnip?.category, ItemCategory.crop);
      expect(turnip?.sellValue, 15);
      expect(turnip?.isSellable, isTrue);
    });

    test('filters by category', () {
      final registry = createDefaultItemRegistry();
      final seeds = registry.itemsInCategory(ItemCategory.seed);
      expect(seeds.length, 5);
      expect(seeds.every((i) => i.category == ItemCategory.seed), isTrue);
    });

    test('identifies buyable and sellable items', () {
      final registry = createDefaultItemRegistry();
      expect(registry.buyableItems.isNotEmpty, isTrue);
      expect(registry.sellableItems.isNotEmpty, isTrue);

      // Lucky coin is sellable but not buyable
      final luckyCoin = registry.itemById('special_lucky_coin');
      expect(luckyCoin?.isSellable, isTrue);
      expect(luckyCoin?.isBuyable, isFalse);
    });
  });
}
