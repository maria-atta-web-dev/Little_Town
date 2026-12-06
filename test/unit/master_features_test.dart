import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'package:my_little_town/app/app.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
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

        for (final pair in const [
          ('animal_goat_1', 'animal_product_goat_milk'),
          ('animal_duck_1', 'animal_product_duck_egg'),
          ('animal_rabbit_1', 'animal_product_rabbit_wool'),
        ]) {
          final feed = world.animalsFeature.feedAnimal(
            pair.$1,
            'material_fiber',
          );
          expect(feed.success, isTrue);
          world.animalsFeature.updateCare(1200);
          final col = world.animalsFeature.collectProduct(pair.$1);
          expect(col.success, isTrue);
          expect(col.itemId, pair.$2);
          final dup = world.animalsFeature.collectProduct(pair.$1);
          expect(dup.success, isFalse);
        }
      },
    );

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
