import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/inventory/item.dart';
import 'package:my_little_town/features/inventory/item_registry.dart';
import 'package:my_little_town/features/shop/shop.dart';

void main() {
  group('ShopFeatureImpl', () {
    late ShopFeatureImpl shop;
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

      shop = createGeneralStore(
        economy: economy,
        inventory: inventory,
        itemRegistry: itemRegistry,
      );
    });

    test('has shop name and listings', () {
      expect(shop.shopName, 'General Store');
      expect(shop.listings.isNotEmpty, isTrue);
    });

    test('buyableListings returns items with buy price', () {
      final buyable = shop.buyableListings;
      expect(buyable.isNotEmpty, isTrue);
      expect(buyable.every((l) => l.isBuyable), isTrue);
    });

    test('listingFor returns correct listing', () {
      final listing = shop.listingFor('seed_turnip');
      expect(listing, isNotNull);
      expect(listing?.itemName, 'Turnip Seeds');
      expect(listing?.buyPrice, 5);
    });

    test('buy deducts coins and adds to inventory', () {
      final result = shop.buy('seed_turnip', 5);
      expect(result.result, ShopResult.success);
      expect(result.totalCost, 25);
      expect(result.remainingBalance, 75);
      expect(economy.coins, 75);
      expect(inventory.quantityOf('seed_turnip'), 5);
    });

    test('rejects buy when insufficient funds', () {
      economy.setCoins(3);
      final result = shop.buy('seed_turnip', 5);
      expect(result.result, ShopResult.insufficientFunds);
      expect(result.totalCost, 25);
      expect(inventory.quantityOf('seed_turnip'), 0);
    });

    test('rejects buy invalid quantity', () {
      final result = shop.buy('seed_turnip', 0);
      expect(result.result, ShopResult.invalidQuantity);
    });

    test('rejects buy unknown item', () {
      final result = shop.buy('nonexistent', 1);
      expect(result.result, ShopResult.itemNotFound);
    });

    test('sell removes from inventory and adds coins', () {
      inventory.add('turnip', 5);

      final result = shop.sell('turnip', 3);
      expect(result.result, ShopResult.success);
      expect(result.totalEarnings, 45);
      expect(result.remainingBalance, 145);
      expect(economy.coins, 145);
      expect(inventory.quantityOf('turnip'), 2);
    });

    test('rejects sell when not enough inventory', () {
      inventory.add('turnip', 2);
      final result = shop.sell('turnip', 5);
      expect(result.result, ShopResult.invalidQuantity);
      expect(inventory.quantityOf('turnip'), 2);
    });

    test('rejects sell non-sellable item', () {
      inventory.add('special_lucky_coin', 1);
      // Lucky coin is sellable in the registry but not in the shop listings
      // It's not in the shop listings at all
      final result = shop.sell('special_lucky_coin', 1);
      expect(result.result, ShopResult.itemNotFound);
    });

    test('restock resets shop stock', () {
      shop.restock();
      expect(shop.listings.isNotEmpty, isTrue);
    });
  });
}
