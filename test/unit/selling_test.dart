import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

void main() {
  group('SellingFeatureImpl', () {
    late SellingFeatureImpl selling;
    late EconomyFeatureImpl economy;
    late InventoryFeatureImpl inventory;
    late ItemRegistry itemRegistry;

    setUp(() {
      economy = EconomyFeatureImpl(initialCoins: 100);
      economy.initialize();

      inventory = InventoryFeatureImpl(slotCount: 36);
      itemRegistry = createDefaultItemRegistry();

      for (final item in itemRegistry.allItems) {
        inventory.registerItem(item);
      }

      selling = SellingFeatureImpl(
        economy: economy,
        inventory: inventory,
        itemRegistry: itemRegistry,
      );
    });

    test('sellableItems returns only eligible sellable items and excludes protected items', () {
      inventory.add('turnip', 5);
      inventory.add('carrot', 3);
      inventory.add('tool_hoe', 1);
      inventory.add('seed_turnip', 4);
      inventory.add('sapling_apple', 1);

      final sellable = selling.sellableItems;
      expect(sellable.length, 2);
      expect(sellable.any((i) => i.itemId == 'turnip'), isTrue);
      expect(sellable.any((i) => i.itemId == 'carrot'), isTrue);
      expect(sellable.any((i) => i.itemId == 'tool_hoe'), isFalse);
      expect(sellable.any((i) => i.itemId == 'seed_turnip'), isFalse);
      expect(sellable.any((i) => i.itemId == 'sapling_apple'), isFalse);
    });

    test('sellableFor returns sellable item details', () {
      inventory.add('turnip', 5);

      final sellable = selling.sellableFor('turnip');
      expect(sellable, isNotNull);
      expect(sellable?.itemName, 'Turnip');
      expect(sellable?.sellPrice, 15);
      expect(sellable?.quantity, 5);
      expect(sellable?.totalValue, 75);
    });

    test('sellableFor returns null for unknown or protected items', () {
      inventory.add('seed_turnip', 5);
      expect(selling.sellableFor('seed_turnip'), isNull);
      expect(selling.sellableFor('nonexistent'), isNull);
    });

    test('sell removes items and adds coins', () {
      inventory.add('turnip', 5);

      final result = selling.sell('turnip', 3);
      expect(result.result, SellResult.success);
      expect(result.totalEarnings, 45);
      expect(result.newBalance, 145);
      expect(economy.coins, 145);
      expect(inventory.quantityOf('turnip'), 2);
    });

    test('sell all items of a type', () {
      inventory.add('carrot', 3);

      final result = selling.sell('carrot', 3);
      expect(result.result, SellResult.success);
      expect(result.totalEarnings, 60);
      expect(inventory.quantityOf('carrot'), 0);
    });

    test('rejects sell invalid quantity', () {
      inventory.add('turnip', 5);
      final result = selling.sell('turnip', 0);
      expect(result.result, SellResult.invalidQuantity);
    });

    test('rejects sell insufficient quantity', () {
      inventory.add('turnip', 2);
      final result = selling.sell('turnip', 5);
      expect(result.result, SellResult.insufficientQuantity);
    });

    test('rejects sell for protected and unknown items', () {
      inventory.add('seed_turnip', 5);
      final protectedResult = selling.sell('seed_turnip', 1);
      expect(protectedResult.result, SellResult.itemNotSellable);
      expect(inventory.quantityOf('seed_turnip'), 5);

      final result = selling.sell('nonexistent', 1);
      expect(result.result, SellResult.itemNotFound);
    });

    test('createSellingFeature factory works', () {
      final feature = createSellingFeature(
        economy: economy,
        inventory: inventory,
        itemRegistry: itemRegistry,
      );
      expect(feature, isA<SellingFeatureImpl>());
    });
  });
}
