import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/economy/economy.dart';

void main() {
  group('EconomyFeatureImpl', () {
    late EconomyFeatureImpl economy;

    setUp(() {
      economy = EconomyFeatureImpl(initialCoins: 100);
      economy.initialize();
    });

    test('starts with initial coins', () {
      expect(economy.coins, 100);
    });

    test('canAfford reports correctly', () {
      expect(economy.canAfford(50), isTrue);
      expect(economy.canAfford(100), isTrue);
      expect(economy.canAfford(101), isFalse);
    });

    test('addCoins increases balance', () {
      final result = economy.addCoins(50);
      expect(result.result, EconomyResult.success);
      expect(result.newBalance, 150);
      expect(economy.coins, 150);
    });

    test('rejects negative addCoins', () {
      final result = economy.addCoins(-10);
      expect(result.result, EconomyResult.invalidQuantity);
      expect(economy.coins, 100);
    });

    test('removeCoins decreases balance', () {
      final result = economy.removeCoins(30);
      expect(result.result, EconomyResult.success);
      expect(result.newBalance, 70);
      expect(economy.coins, 70);
    });

    test('rejects removeCoins when insufficient funds', () {
      final result = economy.removeCoins(150);
      expect(result.result, EconomyResult.insufficientFunds);
      expect(result.newBalance, 100);
      expect(economy.coins, 100);
    });

    test('buyItem deducts coins and records transaction', () {
      final result = economy.buyItem('seed_turnip', 10, 5);
      expect(result.result, EconomyResult.success);
      expect(result.totalCost, 50);
      expect(result.newBalance, 50);
      expect(economy.coins, 50);
      expect(economy.transactions.length, 1);
      expect(economy.transactions.first.type, TransactionType.buy);
      expect(economy.transactions.first.itemId, 'seed_turnip');
    });

    test('rejects buyItem when insufficient funds', () {
      final result = economy.buyItem('tool_hoe_upgraded', 1, 150);
      expect(result.result, EconomyResult.insufficientFunds);
      expect(result.totalCost, 150);
      expect(result.newBalance, 100);
      expect(economy.coins, 100);
    });

    test('sellItem adds coins and records transaction', () {
      final result = economy.sellItem('turnip', 5, 15);
      expect(result.result, EconomyResult.success);
      expect(result.totalEarnings, 75);
      expect(result.newBalance, 175);
      expect(economy.coins, 175);
      expect(economy.transactions.length, 1);
      expect(economy.transactions.first.type, TransactionType.sell);
    });

    test('rejects invalid quantity', () {
      final result = economy.buyItem('seed_turnip', 0, 5);
      expect(result.result, EconomyResult.invalidQuantity);
    });

    test('setCoins sets balance directly', () {
      economy.setCoins(500);
      expect(economy.coins, 500);

      economy.setCoins(-10);
      expect(economy.coins, 0);
    });

    test('clearTransactions empties history', () {
      economy.buyItem('seed_turnip', 1, 5);
      expect(economy.transactions.length, 1);
      economy.clearTransactions();
      expect(economy.transactions.isEmpty, isTrue);
    });

    test('toJson and fromJson preserve state', () {
      economy.buyItem('seed_turnip', 2, 5);
      economy.sellItem('turnip', 3, 15);

      final json = economy.toJson();
      final economy2 = EconomyFeatureImpl(initialCoins: 0);
      economy2.fromJson(json);

      expect(economy2.coins, economy.coins);
      expect(economy2.transactions.length, economy.transactions.length);
    });
  });
}
