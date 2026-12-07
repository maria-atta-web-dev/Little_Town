import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:vector_math/vector_math.dart';

import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/farming/orchard.dart';
import 'package:my_little_town/features/seasons/seasons.dart';
import 'package:my_little_town/features/shop/shop.dart';
import 'package:my_little_town/features/storage/storage_impl.dart';
import 'package:my_little_town/game/systems/game_time_system.dart';
import 'package:my_little_town/game/world/game_world.dart';

void main() {
  group('Orchard System: sapling purchase, placement, and protection', () {
    test(
      'buys all 5 saplings into inventory and keeps saplings unsellable',
      () {
        final world = GameWorld();
        world.initialize();
        world.inventory.clear();
        world.economy.setCoins(500);

        const saplingIds = <String>[
          'sapling_apple',
          'sapling_cherry',
          'sapling_orange',
          'sapling_peach',
          'sapling_mango',
        ];

        var expectedCoins = 500;
        for (final saplingId in saplingIds) {
          final item = world.itemRegistry.itemById(saplingId)!;
          expect(item.isBuyable, isTrue);
          expect(item.isSellable, isFalse);
          expect(item.canSell, isFalse);

          final pay = world.economy.removeCoins(item.buyValue!);
          expect(pay.result, EconomyResult.success);
          world.inventory.add(saplingId, 1, item);
          expectedCoins -= item.buyValue!;

          expect(world.economy.coins, expectedCoins);
          expect(world.inventory.quantityOf(saplingId), 1);

          expect(world.selling.sellableFor(saplingId), isNull);
          final sellRes = world.selling.sell(saplingId, 1);
          expect(sellRes.result, SellResult.itemNotSellable);
          expect(world.inventory.quantityOf(saplingId), 1);
          expect(world.shop.sell(saplingId, 1).result, ShopResult.itemNotFound);
        }
      },
    );

    test('prevents invalid orchard positions, obstacle overlap, and double planting', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();
      world.inventory.add(
        'sapling_cherry',
        2,
        world.itemRegistry.itemById('sapling_cherry'),
      );

      final outOfBounds = Vector2(20, 200);
      expect(
        world.orchardManager.isValidPlantingPosition(outOfBounds),
        isFalse,
      );
      expect(
        world.plantSaplingAt(outOfBounds, 'sapling_cherry').success,
        isFalse,
      );
      expect(world.inventory.quantityOf('sapling_cherry'), 2);

      final slot0 = world.orchardManager.slots[0];
      expect(
        world.orchardManager.isValidPlantingPosition(
          slot0.position,
          solidObstacles: <ui.Rect>[
            ui.Rect.fromCenter(
              center: ui.Offset(slot0.position.x, slot0.position.y),
              width: 30,
              height: 30,
            ),
          ],
        ),
        isFalse,
      );

      final planted = world.plantSaplingAt(slot0.position, 'sapling_cherry');
      expect(planted.success, isTrue);
      expect(slot0.isPlanted, isTrue);
      expect(slot0.treeType, FruitTreeType.cherry);
      expect(world.inventory.quantityOf('sapling_cherry'), 1);

      final overlapCheck = Vector2(slot0.position.x + 20, slot0.position.y);
      expect(
        world.orchardManager.isValidPlantingPosition(overlapCheck),
        isFalse,
      );
      final doublePlant = world.plantOrchardSapling(slot0, 'sapling_cherry');
      expect(doublePlant.success, isFalse);
      expect(world.inventory.quantityOf('sapling_cherry'), 1);
    });
  });

  group(
    'Orchard System: 7-stage lifecycle, watering, seasons, and harvesting',
    () {
      test('progresses sequentially through all 7 planted stages and watering accelerates growth', () {
        final world = GameWorld();
        world.initialize();
        world.inventory.clear();
        world.inventory.add(
          'sapling_mango',
          2,
          world.itemRegistry.itemById('sapling_mango'),
        );

        final wateredSlot = world.orchardManager.slots[0];
        final drySlot = world.orchardManager.slots[1];
        expect(
          world.plantOrchardSapling(wateredSlot, 'sapling_mango').success,
          isTrue,
        );
        expect(
          world.plantOrchardSapling(drySlot, 'sapling_mango').success,
          isTrue,
        );

        expect(wateredSlot.stage, FruitTreeStage.sapling);
        expect(world.harvestOrchardTree(wateredSlot).success, isFalse);

        final energyBefore = world.energy;
        expect(world.waterOrchardTree(wateredSlot).success, isTrue);
        expect(wateredSlot.isWatered, isTrue);
        expect(world.energy, lessThan(energyBefore));
        expect(world.waterOrchardTree(wateredSlot).success, isFalse);

        final observedStages = <FruitTreeStage>[wateredSlot.stage];
        for (var i = 0; i < 90; i++) {
          world.orchardManager.advanceAllGrowth(1.5);
          if (observedStages.last != wateredSlot.stage) {
            observedStages.add(wateredSlot.stage);
          }
        }

        expect(observedStages, <FruitTreeStage>[
          FruitTreeStage.sapling,
          FruitTreeStage.young,
          FruitTreeStage.growing,
          FruitTreeStage.mature,
          FruitTreeStage.flowering,
          FruitTreeStage.fruiting,
          FruitTreeStage.ripe,
        ]);
        expect(drySlot.growthSeconds, lessThan(wateredSlot.growthSeconds));
        expect(drySlot.isRipe, isFalse);
      });

      test('applies spring, summer, and winter seasonal growth multipliers accurately', () {
        final manager = OrchardManager()..initializeDefaultOrchard();
        final springSlot = manager.slots[0];
        final summerSlot = manager.slots[1];
        final winterSlot = manager.slots[2];

        springSlot.plant(FruitTreeType.apple);
        summerSlot.plant(FruitTreeType.apple);
        winterSlot.plant(FruitTreeType.apple);

        springSlot.water();
        summerSlot.water();
        winterSlot.water();

        springSlot.advanceGrowth(36.0);
        summerSlot.advanceGrowth(50.0);
        expect(springSlot.stage, FruitTreeStage.flowering);
        expect(summerSlot.stage, FruitTreeStage.fruiting);

        final springBefore = springSlot.growthSeconds;
        final winterBefore = winterSlot.growthSeconds;
        springSlot.advanceGrowth(4.0, season: SeasonType.spring);
        winterSlot.advanceGrowth(4.0, season: SeasonType.winter);
        expect(
          springSlot.growthSeconds - springBefore,
          closeTo(4.0 * 1.5 * 1.15, 0.01),
        );
        expect(
          winterSlot.growthSeconds - winterBefore,
          closeTo(4.0 * 1.5 * 0.4, 0.01),
        );

        final summerBefore = summerSlot.growthSeconds;
        summerSlot.advanceGrowth(4.0, season: SeasonType.summer);
        expect(
          summerSlot.growthSeconds - summerBefore,
          closeTo(4.0 * 1.5 * 1.15, 0.01),
        );
      });

      test('all 5 species yield correct fruit, guard full inventory, and prevent duplicate harvest', () {
        final world = GameWorld();
        world.initialize();
        world.inventory.clear();

        const cases = <(FruitTreeType, String, String)>[
          (FruitTreeType.apple, 'sapling_apple', 'food_apple'),
          (FruitTreeType.cherry, 'sapling_cherry', 'fruit_cherry'),
          (FruitTreeType.orange, 'sapling_orange', 'fruit_orange'),
          (FruitTreeType.peach, 'sapling_peach', 'fruit_peach'),
          (FruitTreeType.mango, 'sapling_mango', 'fruit_mango'),
        ];

        for (var i = 0; i < cases.length; i++) {
          final (treeType, saplingId, fruitId) = cases[i];
          final slot = world.orchardManager.slots[i];
          world.inventory.add(
            saplingId,
            1,
            world.itemRegistry.itemById(saplingId),
          );
          expect(world.plantOrchardSapling(slot, saplingId).success, isTrue);
          expect(slot.treeType, treeType);
          expect(world.waterOrchardTree(slot).success, isTrue);

          world.orchardManager.advanceAllGrowth(120.0);
          expect(slot.isRipe, isTrue);
          expect(slot.floweringProgress, 1.0);
          expect(slot.fruitProgress, 1.0);

          final harvest = world.harvestOrchardTree(slot);
          expect(harvest.success, isTrue);
          expect(
            world.inventory.quantityOf(fruitId),
            slot.treeDef!.harvestQuantity,
          );
          expect(slot.stage, FruitTreeStage.flowering);
          expect(slot.isRipe, isFalse);

          final duplicateHarvest = world.harvestOrchardTree(slot);
          expect(duplicateHarvest.success, isFalse);
          expect(
            world.inventory.quantityOf(fruitId),
            slot.treeDef!.harvestQuantity,
          );
        }

        final fullSlot = world.orchardManager.slots[5];
        world.inventory.add(
          'sapling_peach',
          1,
          world.itemRegistry.itemById('sapling_peach'),
        );
        expect(
          world.plantOrchardSapling(fullSlot, 'sapling_peach').success,
          isTrue,
        );
        fullSlot.water();
        fullSlot.advanceGrowth(120.0);
        expect(fullSlot.isRipe, isTrue);

        for (final item in world.itemRegistry.allItems) {
          if (world.inventory.freeSlotCount == 0) break;
          if (world.inventory.quantityOf(item.id) == 0) {
            world.inventory.add(item.id, 1, item);
          }
        }
        final peachDef = world.itemRegistry.itemById('fruit_peach')!;
        final currentPeaches = world.inventory.quantityOf('fruit_peach');
        final fillToStack = peachDef.stackLimit - currentPeaches;
        if (fillToStack > 0) {
          world.inventory.add('fruit_peach', fillToStack, peachDef);
        }

        final blockedHarvest = world.harvestOrchardTree(fullSlot);
        expect(blockedHarvest.success, isFalse);
        expect(fullSlot.isRipe, isTrue);
        expect(world.inventory.quantityOf('fruit_peach'), peachDef.stackLimit);
      });
    },
  );

  group('Orchard System: market, cooking, eating, storage, quests, and Hive persistence', () {
    test('integrates harvested fruit with selling, cooking, eating, farm storage, and quests', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();
      world.farmStorage.clear();
      world.economy.setCoins(100);

      for (final fruitId in const <String>[
        'food_apple',
        'fruit_cherry',
        'fruit_orange',
        'fruit_peach',
        'fruit_mango',
      ]) {
        final item = world.itemRegistry.itemById(fruitId)!;
        expect(item.canSell, isTrue);
        world.inventory.add(fruitId, 3, item);

        final sell = world.selling.sell(fruitId, 1);
        expect(sell.result, SellResult.success);
        expect(sell.totalEarnings, item.sellValue);
        expect(world.inventory.quantityOf(fruitId), 2);
      }

      world.inventory.add('wheat', 1, world.itemRegistry.itemById('wheat'));
      world.inventory.add(
        'cooking_flour',
        1,
        world.itemRegistry.itemById('cooking_flour'),
      );
      world.inventory.add(
        'animal_product_milk',
        1,
        world.itemRegistry.itemById('animal_product_milk'),
      );

      for (final recipeId in const <String>[
        'recipe_fruit_salad',
        'recipe_cherry_tart',
        'recipe_peach_cobbler',
        'recipe_mango_smoothie',
      ]) {
        final cookRes = world.cookingFeature.cook(recipeId);
        expect(cookRes.success, isTrue, reason: 'Failed to cook $recipeId');
      }

      world.consumeEnergy(60);
      final beforeEat = world.energy;
      expect(world.eatFood('food_cherry_tart').success, isTrue);
      expect(world.energy, greaterThan(beforeEat));

      final stored = world.farmStorage.depositFromInventory(
        world.inventory,
        'food_mango_smoothie',
        1,
      );
      expect(stored, StorageTransferResult.success);
      expect(world.farmStorage.quantityOf('food_mango_smoothie'), 1);

      final withdrawn = world.farmStorage.withdrawToInventory(
        world.inventory,
        'food_mango_smoothie',
        1,
        world.itemRegistry,
      );
      expect(withdrawn, StorageTransferResult.success);
      expect(world.inventory.quantityOf('food_mango_smoothie'), 1);

      world.questFeature.makeAvailable('story_day_2');
      world.questFeature.accept('story_day_2');
      final slot = world.orchardManager.slots.first;
      world.inventory.add(
        'sapling_apple',
        1,
        world.itemRegistry.itemById('sapling_apple'),
      );
      expect(world.plantOrchardSapling(slot, 'sapling_apple').success, isTrue);
      slot.water();
      slot.advanceGrowth(120.0);
      expect(world.harvestOrchardTree(slot).success, isTrue);
      final harvestQuest = world.questFeature.stateFor('story_day_2');
      expect(harvestQuest.objectivesProgress['1'], greaterThanOrEqualTo(1));
    });

    test('persists complete orchard tree metadata to Hive without resetting timers or duplicating fruit', () async {
      final tempDir = Directory.systemTemp.createTempSync('orchard_hive_test');
      Hive.init(tempDir.path);
      addTearDown(() async {
        await Hive.deleteFromDisk();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final repo = LocalPlayerSaveRepository();
      final world = GameWorld(
        time: const GameTime(day: 4, secondsOfDay: 11 * 3600),
      );
      world.initialize();
      world.inventory.clear();

      world.inventory.add(
        'sapling_cherry',
        1,
        world.itemRegistry.itemById('sapling_cherry'),
      );
      world.inventory.add(
        'sapling_orange',
        1,
        world.itemRegistry.itemById('sapling_orange'),
      );

      final cherrySlot = world.orchardManager.slots[0];
      final orangeSlot = world.orchardManager.slots[1];
      expect(
        world.plantOrchardSapling(cherrySlot, 'sapling_cherry').success,
        isTrue,
      );
      expect(
        world.plantOrchardSapling(orangeSlot, 'sapling_orange').success,
        isTrue,
      );

      cherrySlot.water();
      orangeSlot.water();
      cherrySlot.advanceGrowth(40.0);
      orangeSlot.advanceGrowth(120.0);
      cherrySlot.syncGameTime(4, 11 * 3600);
      orangeSlot.syncGameTime(4, 11 * 3600);

      expect(cherrySlot.stage, FruitTreeStage.flowering);
      expect(orangeSlot.stage, FruitTreeStage.ripe);

      final rawJson = cherrySlot.toJson();
      expect(rawJson['slotId'], cherrySlot.slotId);
      expect(rawJson['treeType'], FruitTreeType.cherry.index);
      expect(rawJson['position_x'], cherrySlot.position.x);
      expect(rawJson['position_y'], cherrySlot.position.y);
      expect(rawJson['isWatered'], isTrue);
      expect(
        rawJson['floweringProgress'],
        closeTo(cherrySlot.floweringProgress, 0.001),
      );
      expect(
        rawJson['fruitProgress'],
        closeTo(cherrySlot.fruitProgress, 0.001),
      );
      expect(rawJson['isReadyToHarvest'], isFalse);
      expect(rawJson['lastGameDay'], 4);
      expect(rawJson['lastGameSeconds'], 11 * 3600);

      await repo.save(world.toPlayerSave());

      final loadedSave = await repo.load();
      expect(loadedSave, isNotNull);

      final restored = GameWorld()..applyPlayerSave(loadedSave!);
      final restoredCherry = restored.orchardManager.slots[0];
      final restoredOrange = restored.orchardManager.slots[1];

      expect(restoredCherry.treeType, FruitTreeType.cherry);
      expect(restoredCherry.position.x, cherrySlot.position.x);
      expect(restoredCherry.position.y, cherrySlot.position.y);
      expect(restoredCherry.stage, FruitTreeStage.flowering);
      expect(restoredCherry.isWatered, isTrue);
      expect(
        restoredCherry.growthSeconds,
        closeTo(cherrySlot.growthSeconds, 0.001),
      );
      expect(
        restoredCherry.floweringProgress,
        closeTo(cherrySlot.floweringProgress, 0.001),
      );
      expect(restoredCherry.lastGameDay, 4);
      expect(restoredCherry.lastGameSeconds, 11 * 3600);

      expect(restoredOrange.treeType, FruitTreeType.orange);
      expect(restoredOrange.isRipe, isTrue);
      expect(restored.harvestOrchardTree(restoredOrange).success, isTrue);
      expect(
        restored.inventory.quantityOf('fruit_orange'),
        restoredOrange.treeDef!.harvestQuantity,
      );
      expect(restored.harvestOrchardTree(restoredOrange).success, isFalse);
    });
  });
}
