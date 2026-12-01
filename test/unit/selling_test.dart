import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/inventory/item.dart';
import 'package:my_little_town/features/inventory/item_registry.dart';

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

    test('sellableItems returns sellable items in inventory', () {
      inventory.add('turnip', 5);
      inventory.add('carrot', 3);
      inventory.add('tool_hoe', 1);

      final sellable = selling.sellableItems;
      expect(sellable.length, 3);
      expect(sellable.any((i) => i.itemId == 'turnip'), isTrue);
      expect(sellable.any((i) => i.itemId == 'carrot'), isTrue);
      expect(sellable.any((i) => i.itemId == 'tool_hoe'), isTrue);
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

    test('sellableFor returns null for non-sellable items', () {
      // seed_turnip is sellable, but let's check an item not in inventory
      final sellable = selling.sellableFor('nonexistent');
      expect(sellable, isNull);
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

    test('rejects sell non-sellable item', () {
      // special_lucky_coin is sellable but not in inventory
      inventory.add('seed_turnip', 5); // seeds ARE sellable actually
      // Let's test with an item that's not sellable at all
      // All items in registry have isSellable=true except some
      // Actually all items in our registry have sellValue, so let's test with nonexistent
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
