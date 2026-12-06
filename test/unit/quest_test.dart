import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/quests/quests.dart';

void main() {
  group('QuestRegistry', () {
    late QuestRegistry registry;

    setUp(() {
      registry = createDefaultQuestRegistry();
    });

    test('registers all sample quests', () {
      expect(registry.allQuests.length, 11);
    });

    test('questById returns correct quest', () {
      final quest = registry.questById('quest_first_harvest');
      expect(quest, isNotNull);
      expect(quest?.title, 'First Harvest');
    });

    test('questsByType filters correctly', () {
      final farmingQuests = registry.questsByType(QuestType.farming);
      expect(farmingQuests.length, 2);
    });
  });

  group('QuestFeatureImpl', () {
    late QuestFeatureImpl questFeature;

    setUp(() {
      questFeature = QuestFeatureImpl(
        registry: createDefaultQuestRegistry(),
        inventory: _TestInventory(),
        economy: _TestEconomy(),
      );
    });

    test('starts with locked quests', () {
      final state = questFeature.stateFor('quest_first_harvest');
      expect(state.status, QuestStatus.locked);
    });

    test('makeAvailable changes status to available', () {
      final result = questFeature.makeAvailable('quest_first_harvest');
      expect(result.success, isTrue);
      expect(
        questFeature.stateFor('quest_first_harvest').status,
        QuestStatus.available,
      );
    });

    test('accept changes status to active', () {
      questFeature.makeAvailable('quest_first_harvest');
      final result = questFeature.accept('quest_first_harvest');
      expect(result.success, isTrue);
      expect(
        questFeature.stateFor('quest_first_harvest').status,
        QuestStatus.active,
      );
    });

    test('rejects accept on locked quest', () {
      final result = questFeature.accept('quest_first_harvest');
      expect(result.success, isFalse);
    });

    test('reportProgress updates objective progress', () {
      questFeature.makeAvailable('quest_first_harvest');
      questFeature.accept('quest_first_harvest');

      final result = questFeature.reportProgress('quest_first_harvest', 0, 1);
      expect(result.success, isTrue);

      final state = questFeature.stateFor('quest_first_harvest');
      expect(state.objectivesProgress['0'], 1);
    });

    test('completes quest when all objectives done', () {
      questFeature.makeAvailable('quest_first_harvest');
      questFeature.accept('quest_first_harvest');

      final result = questFeature.reportProgress('quest_first_harvest', 0, 3);
      expect(result.success, isTrue);
      expect(
        questFeature.stateFor('quest_first_harvest').status,
        QuestStatus.completed,
      );
    });

    test('claimReward grants coins and items', () {
      questFeature.makeAvailable('quest_first_harvest');
      questFeature.accept('quest_first_harvest');
      questFeature.reportProgress('quest_first_harvest', 0, 3);

      final result = questFeature.claimReward('quest_first_harvest');
      expect(result.success, isTrue);

      final state = questFeature.stateFor('quest_first_harvest');
      expect(state.claimed, isTrue);
    });

    test('prevents duplicate reward claims', () {
      questFeature.makeAvailable('quest_first_harvest');
      questFeature.accept('quest_first_harvest');
      questFeature.reportProgress('quest_first_harvest', 0, 3);
      questFeature.claimReward('quest_first_harvest');

      final result = questFeature.claimReward('quest_first_harvest');
      expect(result.success, isFalse);
      expect(result.message, 'Reward already claimed.');
    });

    test('serializes and deserializes quest states', () {
      questFeature.makeAvailable('quest_first_harvest');
      questFeature.accept('quest_first_harvest');
      questFeature.reportProgress('quest_first_harvest', 0, 2);

      final json = questFeature.questStatesToJson();
      expect(json.length, 1);

      final questFeature2 = QuestFeatureImpl(
        registry: createDefaultQuestRegistry(),
        inventory: _TestInventory(),
        economy: _TestEconomy(),
      );
      questFeature2.questStatesFromJson(json);

      final state = questFeature2.stateFor('quest_first_harvest');
      expect(state.status, QuestStatus.active);
      expect(state.objectivesProgress['0'], 2);
    });
  });
}

class _TestInventory implements InventoryFeature {
  @override
  int get slotCount => 20;

  @override
  int get occupiedSlotCount => 0;

  @override
  int get freeSlotCount => 20;

  @override
  bool get isFull => false;

  @override
  List<InventorySlot> get slots => const [];

  @override
  Item? itemDefinition(String itemId) => null;

  @override
  int quantityOf(String itemId) => 0;

  @override
  ({InventoryResult result, int added}) add(
    String itemId,
    int quantity, [
    Item? item,
  ]) {
    return (result: InventoryResult.success, added: quantity);
  }

  @override
  ({InventoryResult result, int removed}) remove(String itemId, int quantity) {
    return (result: InventoryResult.success, removed: quantity);
  }

  @override
  bool has(String itemId, int quantity) => false;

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
  void clear() {}

  @override
  void setQuantity(String itemId, int quantity) {}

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
