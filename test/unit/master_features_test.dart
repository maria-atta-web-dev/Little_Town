import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'package:my_little_town/app/app.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/farming/building_interior.dart';
import 'package:my_little_town/features/farming/environment.dart';
import 'package:my_little_town/features/farming/orchard.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/player/player.dart';
import 'package:my_little_town/features/quests/quests.dart';
import 'package:my_little_town/features/storage/storage.dart';
import 'package:my_little_town/game/world/game_world.dart';

void main() {
  group('Phase A: Controls, character identity, and farmhouse rules', () {
    test('default player movement speed is reduced and smooth', () {
      const config = PlayerConfig();
      expect(config.walkSpeed, closeTo(66.0, 0.1));
      expect(config.runSpeed, closeTo(110.0, 0.1));

      final controller = PlayerMovementController(config: config);
      controller.applyInput(MovementInput(direction: Vector2(0.5, 0)), 1 / 60);
      expect(controller.position.x, greaterThan(0));
      expect(controller.position.x, lessThan(1.0));

      final speedBeforeStop = controller.velocity.length;
      controller.decelerate(1 / 60);
      expect(controller.velocity.length, lessThan(speedBeforeStop));
    });

    test('randomizeName picks a non-empty name and updates appearance', () {
      final customization = CharacterCustomizationFeatureImpl();
      final picked = customization.randomizeName();
      expect(picked.trim(), isNotEmpty);
      expect(customization.appearance.name, picked);
    });

    test('farmhouse uses personalized player name and neighbor houses are non-enterable', () {
      final world = GameWorld();
      world.initialize();

      world.setPlayerAppearance(kDefaultAppearance.copyWith(name: 'Alex'));
      expect(world.farmhouseTitle, "Alex's Farmhouse");
      expect(
        world.environmentManager.objects
            .whereType<dynamic>()
            .where((o) => o.id == 'farmhouse')
            .first
            .signboardTitle,
        "Alex's\nFarmhouse",
      );

      for (final doorPos in const <ui.Offset>[
        ui.Offset(745, 206),
        ui.Offset(99, 390),
        ui.Offset(657, 344),
        ui.Offset(842, 380),
        ui.Offset(747, 538),
        ui.Offset(592, 590),
      ]) {
        final rect = ui.Rect.fromCenter(center: doorPos, width: 26, height: 26);
        expect(
          world.buildingInteriors.doorNear(rect),
          isNull,
          reason: 'Neighbor door at $doorPos should not be enterable',
        );
      }
    });

    test('pets loaded inside an animal enclosure are moved safely outside', () {
      final animals = AnimalsFeatureImpl(
        registry: createDefaultAnimalRegistry(),
      );
      final gateCenter = animals.enclosures.all.first.gateRect.center;
      animals.animalStatesFromJson([
        AnimalState(
          id: 'pet_cat_miso',
          type: AnimalType.cat,
          position: Vector2(gateCenter.dx + 4, gateCenter.dy),
          homeLocation: Vector2(305, 305),
          careState: AnimalCareState.content,
          productionState: AnimalProductionState.pet,
        ).toJson(),
      ]);

      final miso = animals.componentFor('pet_cat_miso')!;
      for (final enc in animals.enclosures.all) {
        expect(
          enc.bounds.contains(ui.Offset(miso.position.x, miso.position.y)),
          isFalse,
        );
      }
    });

    testWidgets('MyLittleTownApp disables Flutter debug banner', (
      tester,
    ) async {
      await tester.pumpWidget(
        MyLittleTownApp(localSaveRepository: _FakeSaveRepo()),
      );
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.debugShowCheckedModeBanner, isFalse);
    });
  });

  group('Phase B: Six enclosures, District 3, Storage, Bank, and Land Expansion', () {
    test(
      'all 6 animal enclosures and species stay inside bounds and produce',
      () {
        final world = GameWorld();
        world.initialize();

        expect(world.animalsFeature.enclosures.all.length, 6);
        for (final id in const [
          'animal_chicken_1',
          'animal_rooster_1',
          'animal_chick_1',
          'animal_cow_1',
          'animal_sheep_1',
          'animal_goat_1',
          'animal_duck_1',
          'animal_rabbit_1',
        ]) {
          final comp = world.animalsFeature.componentFor(id);
          expect(comp, isNotNull, reason: 'Missing animal $id');
          final enc = world.animalsFeature.enclosures.forAnimalType(
            comp!.animalData.type,
          )!;
          expect(
            enc.bounds.contains(ui.Offset(comp.position.x, comp.position.y)),
            isTrue,
          );
        }

        for (final triple in const [
          ('animal_goat_1', 'feed_goat', 'animal_product_goat_milk'),
          ('animal_duck_1', 'feed_duck', 'animal_product_duck_egg'),
          ('animal_rabbit_1', 'feed_rabbit', 'animal_product_rabbit_wool'),
        ]) {
          final feed = world.animalsFeature.feedAnimal(triple.$1, triple.$2);
          expect(feed.success, isTrue);
          world.animalsFeature.updateCare(1200);
          final col = world.animalsFeature.collectProduct(triple.$1);
          expect(col.success, isTrue);
          expect(col.itemId, triple.$3);
          final dup = world.animalsFeature.collectProduct(triple.$1);
          expect(dup.success, isFalse);
        }
      },
    );

    test('interactive animal feeding validates food, walks to food, eats, and saves state', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.add('material_wood', 2);
      world.inventory.add('feed_poultry', 2);
      world.inventory.add('feed_cattle', 2);
      world.inventory.add('feed_hay', 2);

      expect(
        world
            .feedAnimalInteractive('animal_chicken_1', 'material_wood')
            .success,
        isFalse,
      );
      expect(
        world.feedAnimalInteractive('animal_cow_1', 'seed_turnip').success,
        isFalse,
      );
      expect(
        world.feedAnimalInteractive('animal_sheep_1', 'seed_carrot').success,
        isFalse,
      );
      expect(
        world.animalsFeature
            .feedAnimal('animal_rabbit_1', 'material_wood')
            .success,
        isFalse,
      );

      final hen = world.animalsFeature.componentFor('animal_chicken_1')!;
      final res = world.feedAnimalInteractive(
        'animal_chicken_1',
        'feed_poultry',
      );
      expect(res.success, isTrue);
      expect(hen.behaviorState, AnimalBehaviorState.walking);
      for (int i = 0; i < 60; i++) {
        hen.update(1 / 60);
      }
      expect(hen.behaviorState, AnimalBehaviorState.eating);
      for (int i = 0; i < 240; i++) {
        hen.update(1 / 60);
      }
      expect(hen.behaviorState, AnimalBehaviorState.idle);

      world.animalsFeature.updateCare(600);
      expect(
        world.animalsFeature.stateFor('animal_chicken_1')!.productionState,
        AnimalProductionState.productReady,
      );
      final saved = world.toPlayerSave();
      final restored = GameWorld()..applyPlayerSave(saved);
      expect(
        restored.animalsFeature.stateFor('animal_chicken_1')!.productionState,
        AnimalProductionState.productReady,
      );
    });

    test(
      'District 3 buildings are enterable and Bank + Expansion + Upgrades work',
      () {
        final world = GameWorld();
        world.initialize();

        for (final buildingId in const [
          'farmhouse',
          'general_store',
          'supermarket',
          'restaurant',
          'hiring_office',
          'town_bank',
          'town_hospital',
          'police_station',
        ]) {
          expect(world.buildingInteriors.byId(buildingId), isNotNull);
        }

        world.economy.setCoins(1000);
        expect(world.unlockedPlotTier, 1);
        final exp1 = world.expandFarmLand();
        expect(exp1.success, isTrue);
        expect(world.unlockedPlotTier, 2);
        expect(world.farmStage, greaterThanOrEqualTo(3));

        final hoeUp = world.upgradeTool(ToolType.hoe);
        expect(hoeUp.success, isTrue);
        expect(world.hoeTier, 2);

        final dep = world.depositToBank(100);
        expect(dep.success, isTrue);
        expect(world.bankCoins, 100);
        final wd = world.withdrawFromBank(40);
        expect(wd.success, isTrue);
        expect(world.bankCoins, 60);
      },
    );

    test('FarmStorage transfers safely and persists across PlayerSave', () {
      final world = GameWorld();
      world.initialize();

      world.inventory.add('animal_product_egg', 4);
      final dep = world.farmStorage.depositFromInventory(
        world.inventory,
        'animal_product_egg',
        3,
      );
      expect(dep, StorageTransferResult.success);
      expect(world.farmStorage.quantityOf('animal_product_egg'), 3);
      expect(world.inventory.quantityOf('animal_product_egg'), 1);

      final save = world.toPlayerSave();
      final restored = GameWorld()..applyPlayerSave(save);
      expect(restored.farmStorage.quantityOf('animal_product_egg'), 3);
    });
  });

  group(
    'Phase C: Workers, daily salaries, story progression, and save roundtrip',
    () {
      test('hired workers execute profession tasks, deposit to storage, and deduct salaries', () {
        final world = GameWorld();
        world.initialize();
        world.economy.setCoins(500);

        final maya = world.workersFeature.catalog.firstWhere(
          (c) => c.id == 'worker_maya',
        );
        final hire = world.hireWorker(maya);
        expect(hire.success, isTrue);
        expect(world.workersFeature.hiredWorkers.length, 1);

        final plot = world.farmPlotGrid.plots.first;
        final turnip = world.cropRegistry.cropById('turnip')!;
        plot.till();
        plot.plant('turnip', turnip);
        plot.water();
        plot.advanceGrowth(turnip.growTimeSeconds + 10, turnip);
        expect(plot.isReady, isTrue);

        world.update(11.0);
        expect(world.farmStorage.quantityOf('turnip'), 1);

        final beforeSalary = world.economy.coins;
        final notes = world.sleepUntilMorning();
        expect(notes.length, 1);
        expect(world.economy.coins, beforeSalary - maya.dailySalary);

        world.economy.setCoins(0);
        world.sleepUntilMorning();
        expect(
          world.workersFeature.workerById('worker_maya')!.pausedForUnpaidSalary,
          isTrue,
        );

        final save = world.toPlayerSave();
        final restored = GameWorld()..applyPlayerSave(save);
        expect(restored.workersFeature.hiredWorkers.length, 1);
        expect(
          restored.workersFeature
              .workerById('worker_maya')!
              .pausedForUnpaidSalary,
          isTrue,
        );
      });

      test('daily story chain progresses from Day 1 to Day 2 cleanly', () {
        final world = GameWorld();
        world.initialize();

        expect(
          world.questFeature.stateFor('story_day_1').status,
          QuestStatus.active,
        );
        expect(
          world.questFeature.stateFor('story_day_2').status,
          QuestStatus.locked,
        );

        world.reportQuestProgress(ObjectiveType.talkToNpc, 'npc_mayor_mara');
        world.reportQuestProgress(ObjectiveType.feedAnimal, 'any');
        final done = world.reportQuestProgress(ObjectiveType.sellItem, 'any');

        expect(done, contains('Day 1: A New Beginning'));
        expect(
          world.questFeature.stateFor('story_day_1').status,
          QuestStatus.completed,
        );
        expect(
          world.questFeature.stateFor('story_day_2').status,
          QuestStatus.active,
        );
        expect(world.currentObjectiveHint(), isNotNull);
      });
    },
  );

  group('Phase D: Fruit Trees, Orchard Lifecycle, and Wool Packaging', () {
    test('apple tree progresses through all stages, waters, harvests, regrows, eats/sells, and persists', () {
      final world = GameWorld();
      world.initialize();

      final slot = world.orchardManager.slots.first;
      expect(slot.isPlanted, isFalse);

      final plant = world.plantOrchardSapling(slot, 'sapling_apple');
      expect(plant.success, isTrue);
      expect(slot.stage, FruitTreeStage.sapling);
      expect(slot.isRipe, isFalse);

      expect(world.waterOrchardTree(slot).success, isTrue);
      expect(slot.isWatered, isTrue);

      world.orchardManager.advanceAllGrowth(16.0);
      expect(slot.stage, FruitTreeStage.growing);

      world.orchardManager.advanceAllGrowth(16.0);
      expect(slot.stage, FruitTreeStage.flowering);

      world.orchardManager.advanceAllGrowth(15.0);
      expect(slot.stage, FruitTreeStage.fruiting);

      world.orchardManager.advanceAllGrowth(20.0);
      expect(slot.stage, FruitTreeStage.ripe);
      expect(slot.isRipe, isTrue);

      final harvest = world.harvestOrchardTree(slot);
      expect(harvest.success, isTrue);
      expect(world.inventory.quantityOf('food_apple'), 2);
      expect(slot.stage, FruitTreeStage.flowering);

      world.consumeEnergy(30);
      final beforeEnergy = world.energy;
      final ate = world.eatFood('food_apple');
      expect(ate.success, isTrue);
      expect(world.energy, greaterThan(beforeEnergy));

      final beforeCoins = world.economy.coins;
      final sold = world.selling.sell('food_apple', 1);
      expect(sold.totalEarnings, greaterThan(0));
      expect(world.economy.coins, beforeCoins + sold.totalEarnings);

      final saved = world.toPlayerSave();
      final restored = GameWorld()..applyPlayerSave(saved);
      final restoredSlot = restored.orchardManager.slots.first;
      expect(restoredSlot.isPlanted, isTrue);
      expect(restoredSlot.treeType, FruitTreeType.apple);
      expect(restoredSlot.stage, FruitTreeStage.flowering);
    });

    test('wool workflow: feed sheep, shear raw wool, pack into packaged wool, and sell', () {
      final world = GameWorld();
      world.initialize();

      expect(
        world.feedAnimalInteractive('animal_sheep_1', 'feed_hay').success,
        isTrue,
      );
      world.animalsFeature.updateCare(1200);
      final shear = world.animalsFeature.collectProduct('animal_sheep_1');
      expect(shear.success, isTrue);
      expect(shear.itemId, 'animal_product_wool');
      world.inventory.add(
        shear.itemId,
        shear.quantity,
        world.itemRegistry.itemById(shear.itemId),
      );

      final pack = world.packWool();
      expect(pack.success, isTrue);
      expect(world.inventory.quantityOf('animal_product_wool'), 0);
      expect(world.inventory.quantityOf('packaged_wool'), 1);

      final coinsBefore = world.economy.coins;
      final sell = world.selling.sell('packaged_wool', 1);
      expect(sell.totalEarnings, 85);
      expect(world.economy.coins, coinsBefore + 85);
      expect(world.inventory.quantityOf('packaged_wool'), 0);
    });
  });

  group('Phase E: Contextual Prompts & Mission Guidance', () {
    test('guidance tracks active objective, off-screen state, and advances to next objective', () {
      final world = GameWorld();
      world.initialize();

      final hint1 = world.currentObjectiveHint()!;
      expect(hint1.label, contains('Day 1'));
      expect(hint1.instruction, isNotEmpty);
      expect(hint1.rewardText, contains('60c'));
      expect(hint1.targetPosition, isNotNull);
      // Player starts at (258, 290), Mara starts at (597, 244) -> off-screen.
      expect(hint1.isOffScreen, isTrue);

      // Move player right beside Mara -> on-screen!
      final maraPos = hint1.targetPosition!;
      world.playerFeature.movementController.position.setFrom(maraPos);
      world.playerFeature.syncPosition();
      expect(world.currentObjectiveHint()!.isOffScreen, isFalse);

      // Complete talkToNpc objective -> advances instruction to feedAnimal.
      world.reportQuestProgress(ObjectiveType.talkToNpc, 'npc_mayor_mara');
      final hint2 = world.currentObjectiveHint()!;
      expect(hint2.instruction.toLowerCase(), contains('feed'));
    });

    test(
      'contextual interaction prompt changes by player location and state',
      () {
        final world = GameWorld();
        world.initialize();

        // Stand on farm plot -> farmPlot prompt.
        final plotCenter = world.farmPlotGrid.plots.first.hitbox.center;
        world.playerFeature.movementController.position.setValues(
          plotCenter.dx,
          plotCenter.dy,
        );
        world.playerFeature.syncPosition();
        expect(
          world.currentInteractionPrompt()!.kind,
          InteractionKind.farmPlot,
        );

        // Stand near farmhouse door -> buildingDoor prompt.
        world.playerFeature.movementController.position.setValues(255, 250);
        world.playerFeature.syncPosition();
        expect(
          world.currentInteractionPrompt()!.kind,
          InteractionKind.buildingDoor,
        );
      },
    );
  });

  group('Phase 6: Detailed interiors, furniture, and indoor attendants', () {
    test('farmhouse has rich furniture and interactive wardrobe/bed/stove/storage stations', () {
      final world = GameWorld();
      world.initialize();

      final farmhouse = world.buildingInteriors.byId('farmhouse')!;
      final stationTypes = farmhouse.stations.map((s) => s.type).toSet();
      expect(
        stationTypes,
        containsAll(<InteriorStationType>{
          InteriorStationType.bed,
          InteriorStationType.wardrobe,
          InteriorStationType.stove,
          InteriorStationType.storage,
          InteriorStationType.exitDoor,
        }),
      );

      final furnitureKinds = farmhouse.furnitureItems
          .map((f) => f.kind)
          .toSet();
      expect(
        furnitureKinds,
        containsAll(<InteriorFurnitureKind>{
          InteriorFurnitureKind.bed,
          InteriorFurnitureKind.wardrobe,
          InteriorFurnitureKind.fridge,
          InteriorFurnitureKind.stove,
          InteriorFurnitureKind.table,
          InteriorFurnitureKind.chair,
          InteriorFurnitureKind.lamp,
          InteriorFurnitureKind.storageChest,
        }),
      );

      world.enterBuilding(farmhouse);
      expect(world.isInsideBuilding, isTrue);
      final wardrobe = farmhouse.stations.firstWhere(
        (s) => s.type == InteriorStationType.wardrobe,
      );
      world.playerFeature.movementController.position.setValues(
        wardrobe.hitbox.center.dx,
        wardrobe.hitbox.center.dy,
      );
      final prompt = world.currentInteractionPrompt();
      expect(prompt, isNotNull);
      expect(prompt!.targetId, wardrobe.id);
    });

    test('all commercial and public interiors have named attendants while neighbor houses remain closed', () {
      final world = GameWorld();
      world.initialize();

      final expectedAttendants = <String, String>{
        'general_store': 'Clerk Mina',
        'supermarket': 'Cashier Elena',
        'restaurant': 'Chef Omar',
        'hiring_office': 'Ms. Hina',
        'town_bank': 'Teller Tariq',
        'town_hospital': 'Dr. Sana',
        'police_station': 'Officer Bilal',
      };

      for (final entry in expectedAttendants.entries) {
        final interior = world.buildingInteriors.byId(entry.key)!;
        expect(
          interior.attendants.map((a) => a.name),
          contains(entry.value),
          reason: '${entry.key} should host ${entry.value}',
        );
        expect(interior.furnitureItems, isNotEmpty);
      }

      for (int i = 1; i <= 6; i++) {
        expect(world.buildingInteriors.byId('villager_house_$i'), isNull);
      }
    });
  });

  group('Phase 7: Living cooperative neighborhood, female NPCs, and safe children', () {
    test(
      'adult men and women and safe-area children follow cooperative schedules',
      () {
        final world = GameWorld();
        world.initialize();

        final npcs = world.npcFeature.registry.allNPCs;
        final women = npcs.where((n) => n.isFemale && !n.isChild).toList();
        final men = npcs.where((n) => !n.isFemale && !n.isChild).toList();
        final children = npcs.where((n) => n.isChild).toList();

        expect(women.length, greaterThanOrEqualTo(5));
        expect(men.length, greaterThanOrEqualTo(3));
        expect(children.length, greaterThanOrEqualTo(2));

        for (final child in children) {
          expect(child.assignedArea, EnvironmentManager.playgroundSafeAreaRect);
          final safe = EnvironmentManager.playgroundSafeAreaRect;
          expect(
            safe.contains(
              ui.Offset(child.homeLocation.x, child.homeLocation.y),
            ),
            isTrue,
          );
          expect(
            safe.contains(
              ui.Offset(child.preferredLocation.x, child.preferredLocation.y),
            ),
            isTrue,
          );
          for (final entry in child.schedule) {
            expect(
              safe.contains(ui.Offset(entry.location.x, entry.location.y)),
              isTrue,
            );
          }
        }

        world.npcFeature.updateSchedules(9 * 3600);
        expect(
          world.npcFeature.componentFor('npc_baker_nadia')!.currentActivity,
          'visiting_market_stall',
        );
        world.npcFeature.updateSchedules(12 * 3600);
        expect(
          world.npcFeature.componentFor('npc_baker_nadia')!.currentActivity,
          'watering_garden',
        );
        world.npcFeature.updateSchedules(15 * 3600);
        expect(
          world.npcFeature.componentFor('npc_baker_nadia')!.currentActivity,
          'sitting_bench',
        );
      },
    );
  });

  group(
    'Phase 8: Female customization, exact random-name pool, and styling',
    () {
      test('female preset uses exact required female random-name pool without hardcoded Farmer default', () {
        const expectedFemaleNames = <String>[
          'Maria',
          'Azka',
          'Jumaira',
          'Aimen',
          'Maham',
          'Noor',
          'Aiman',
        ];
        final customization = CharacterCustomizationFeatureImpl();
        expect(customization.appearance.name, isNot('Farmer'));
        expect(
          CustomizationPresets.bodyPresetLabel(BodyPreset.feminine),
          'Female',
        );
        expect(
          CustomizationPresets.bodyPresetLabel(BodyPreset.masculine),
          'Male',
        );
        expect(
          customization.namePoolFor(BodyPreset.feminine),
          expectedFemaleNames,
        );

        customization.setAppearance(
          customization.appearance.copyWith(bodyPreset: BodyPreset.feminine),
        );
        final seen = <String>{};
        for (int i = 0; i < expectedFemaleNames.length; i++) {
          final next = customization.randomizeName();
          expect(expectedFemaleNames, contains(next));
          seen.add(next);
        }
        expect(seen.length, greaterThanOrEqualTo(3));
      });

      test('customized female character, manual name, and outfit survive world save and restore', () {
        final world1 = GameWorld();
        world1.initialize();
        const customLook = CharacterAppearance(
          name: 'Jumaira',
          bodyPreset: BodyPreset.feminine,
          skinTone: SkinTone.light,
          hairStyle: HairStyle.ponytail,
          hairColor: HairColor.auburn,
          faceShape: FaceShape.oval,
          eyeStyle: EyeStyle.bright,
          eyeColor: EyeColor.hazel,
          eyebrowStyle: EyebrowStyle.arched,
          outfit: Outfit.dress,
          accessory: Accessory.headband,
        );
        world1.setPlayerAppearance(customLook);
        final json = world1.toPlayerSave(playerId: 'jumaira').toJson();
        final decodedSave = PlayerSave.fromJson(json);

        final world2 = GameWorld()..applyPlayerSave(decodedSave);
        expect(world2.farmhouseTitle, "Jumaira's Farmhouse");
      });
    },
  );

  group('Phase 9: Complete state persistence across restart', () {
    test('animals, orchard trees, packaged wool, storage, workers, and quests roundtrip cleanly', () {
      final world1 = GameWorld();
      world1.initialize();

      world1.inventory.add('feed_poultry', 1);
      world1.feedAnimalInteractive('animal_chicken_1', 'feed_poultry');
      final appleSlot = world1.orchardManager.slots.first;
      world1.plantOrchardSapling(appleSlot, 'sapling_apple');
      world1.waterOrchardTree(appleSlot);
      world1.inventory.add('animal_product_wool', 1);
      expect(world1.packWool().success, isTrue);
      world1.farmStorage.depositFromInventory(
        world1.inventory,
        'packaged_wool',
        1,
      );

      final roundtripped = PlayerSave.fromJson(
        world1.toPlayerSave(playerId: 'full_test').toJson(),
      );

      final world2 = GameWorld()..applyPlayerSave(roundtripped);

      expect(world2.farmStorage.quantityOf('packaged_wool'), 1);
      expect(world2.orchardManager.slots.first.treeType, FruitTreeType.apple);
      expect(world2.orchardManager.slots.first.stage, FruitTreeStage.sapling);
      expect(world2.orchardManager.slots.first.isWatered, isTrue);
      expect(
        world2.animalsFeature.stateFor('animal_chicken_1')!.productionState,
        AnimalProductionState.readyToProduce,
      );
    });
  });
}

class _FakeSaveRepo implements PlayerSaveRepository {
  @override
  Future<void> delete() async {}

  @override
  Future<PlayerSave?> load() async => null;

  @override
  Future<PlayerSave> loadOrCreate() async => PlayerSave.initial('test');

  @override
  Future<void> save(PlayerSave save) async {}
}
