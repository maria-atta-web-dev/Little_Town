import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/farming/building_interior.dart';
import 'package:my_little_town/game/world/game_world.dart';

void main() {
  group('Building Entry, Exit, Layout & Residential Rule', () {
    test('enters and exits all 8 buildings cleanly, prevents multi-entry, and keeps neighbour houses non-enterable', () {
      final world = GameWorld();
      world.initialize();

      const expectedBuildings = <String>[
        'farmhouse',
        'general_store',
        'supermarket',
        'restaurant',
        'hiring_office',
        'town_bank',
        'town_hospital',
        'police_station',
      ];
      expect(
        world.buildingInteriors.all.map((b) => b.buildingId),
        containsAll(expectedBuildings),
      );
      for (var i = 1; i <= 6; i++) {
        expect(world.buildingInteriors.byId('villager_house_$i'), isNull);
      }

      for (final buildingId in expectedBuildings) {
        final def = world.buildingInteriors.byId(buildingId)!;
        final doorCenter = def.exteriorDoorZone.center;
        world.playerFeature.movementController.position.setValues(
          doorCenter.dx,
          doorCenter.dy,
        );
        final doorPrompt = world.currentInteractionPrompt();
        expect(doorPrompt, isNotNull);
        expect(doorPrompt!.kind, InteractionKind.buildingDoor);
        expect(doorPrompt.targetId, buildingId);
        expect(doorPrompt.label.startsWith('Enter '), isTrue);

        world.enterBuilding(def);
        expect(world.isInsideBuilding, isTrue);
        expect(world.activeInterior?.buildingId, buildingId);

        final other = world.buildingInteriors.byId(
          buildingId == 'farmhouse' ? 'town_bank' : 'farmhouse',
        )!;
        world.enterBuilding(other);
        expect(world.activeInterior?.buildingId, buildingId);

        world.exitBuilding();
        expect(world.isInsideBuilding, isFalse);
        expect(
          world.playerFeature.movementController.position.x,
          closeTo(def.exteriorReturnPosition.x, 0.01),
        );
        expect(
          world.playerFeature.movementController.position.y,
          closeTo(def.exteriorReturnPosition.y, 0.01),
        );
      }
    });

    test('every building interior has reachable spawn/stations, clear exits, and distinct visual identity', () {
      final registry = BuildingInteriorRegistry();
      final defs = registry.all;

      final signatures = <String>{};
      for (final def in defs) {
        final spawnRect = ui.Rect.fromCenter(
          center: ui.Offset(def.spawnPosition.x, def.spawnPosition.y),
          width: 14,
          height: 14,
        );
        expect(
          def.walkableBounds.contains(
            ui.Offset(def.spawnPosition.x, def.spawnPosition.y),
          ),
          isTrue,
          reason: '${def.buildingId} spawn must sit inside walkableBounds',
        );
        for (final solid in def.furnitureSolids) {
          expect(
            solid.overlaps(spawnRect),
            isFalse,
            reason: '${def.buildingId} solid $solid overlaps spawnPosition',
          );
        }

        final exitStations = def.stations
            .where((s) => s.type == InteriorStationType.exitDoor)
            .toList();
        expect(
          exitStations.length,
          1,
          reason: '${def.buildingId} needs an exitDoor station',
        );
        final serviceStations = def.stations
            .where((s) => s.type != InteriorStationType.exitDoor)
            .toList();
        expect(
          serviceStations,
          isNotEmpty,
          reason: '${def.buildingId} needs at least one interactive station',
        );

        for (final st in def.stations) {
          expect(
            st.hitbox.inflate(6).overlaps(def.walkableBounds),
            isTrue,
            reason:
                '${def.buildingId} station ${st.id} must touch walkable floor',
          );
        }
        for (final staff in def.attendants) {
          expect(
            staff.position.distanceTo(def.spawnPosition),
            greaterThan(36.0),
            reason: '${staff.name} in ${def.buildingId} should not block spawn',
          );
        }

        final kinds =
            def.furnitureItems.map((f) => f.kind.name).toSet().toList()..sort();
        signatures.add(
          '${def.floorColor.toARGB32()}_${def.rugColor.toARGB32()}_${kinds.join(",")}',
        );
      }
      expect(signatures.length, defs.length);
    });
  });

  group('Town Services: Supermarket, Restaurant, Bank, Clinic, Police, Hiring & Persistence', () {
    test(
      'bank deposits, withdrawals, balance guards, and ledger work safely',
      () {
        final world = GameWorld();
        world.initialize();
        world.economy.setCoins(200);

        expect(world.depositToBank(0).success, isFalse);
        expect(world.depositToBank(-20).success, isFalse);
        expect(world.depositToBank(500).success, isFalse);
        expect(world.economy.coins, 200);
        expect(world.bankCoins, 0);

        final dep = world.depositToBank(120);
        expect(dep.success, isTrue);
        expect(world.economy.coins, 80);
        expect(world.bankCoins, 120);
        expect(world.bankTransactions.first, contains('+120 c'));

        expect(world.withdrawFromBank(0).success, isFalse);
        expect(world.withdrawFromBank(-10).success, isFalse);
        expect(world.withdrawFromBank(150).success, isFalse);
        expect(world.bankCoins, 120);

        final wd = world.withdrawFromBank(50);
        expect(wd.success, isTrue);
        expect(world.economy.coins, 130);
        expect(world.bankCoins, 70);
        expect(world.bankTransactions.first, contains('-50 c'));
      },
    );

    test('restaurant meals charge exact price, restore energy on eat, and pack cleanly to Bag', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();
      world.economy.setCoins(100);
      world.consumeEnergy(50);

      final eatRes = world.orderRestaurantMeal(
        'meal_cheese_toast',
        eatNow: true,
      );
      expect(eatRes.success, isTrue);
      expect(world.economy.coins, 80);
      expect(world.energy, 75);

      final packRes = world.orderRestaurantMeal(
        'food_cherry_tart',
        eatNow: false,
      );
      expect(packRes.success, isTrue);
      expect(world.inventory.quantityOf('food_cherry_tart'), 1);

      world.restoreEnergy(100);
      final fullEnergyEat = world.orderRestaurantMeal(
        'meal_pancakes',
        eatNow: true,
      );
      expect(fullEnergyEat.success, isFalse);

      world.economy.setCoins(5);
      final brokeOrder = world.orderRestaurantMeal(
        'meal_fish_platter',
        eatNow: false,
      );
      expect(brokeOrder.success, isFalse);
    });

    test('clinic free first aid, paid checkup, and police lost & found safety rules', () {
      final world = GameWorld();
      world.initialize();
      world.economy.setCoins(20);

      expect(world.clinicFirstAid().success, isFalse);
      expect(world.clinicCheckup().success, isFalse);

      world.consumeEnergy(70);
      expect(world.energy, 30);
      expect(world.clinicFirstAid().success, isTrue);
      expect(world.energy, 60);
      expect(world.clinicFirstAid().success, isFalse);

      expect(world.clinicCheckup().success, isTrue);
      expect(world.energy, 100);
      expect(world.economy.coins, 5);

      world.consumeEnergy(20);
      expect(world.clinicCheckup().success, isFalse);
      expect(world.economy.coins, 5);

      expect(world.claimLostFoundToolAssistance().success, isFalse);
      world.inventory.remove(
        'tool_hoe',
        world.inventory.quantityOf('tool_hoe'),
      );
      final reclaimed = world.claimLostFoundToolAssistance();
      expect(reclaimed.success, isTrue);
      expect(reclaimed.restoredItemId, 'tool_hoe');
      expect(world.inventory.quantityOf('tool_hoe'), 1);
      expect(world.claimLostFoundToolAssistance().success, isFalse);

      final safety = world.townSafetyStatus();
      expect(safety.totalGates, greaterThan(0));
      expect(safety.weatherSummary, isNotEmpty);
    });

    test('worker hiring, zone reassignment, daily salary payout/pause, and supermarket protected tools work together', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();
      world.economy.setCoins(500);

      final starterWorker = world.workersFeature.catalog.firstWhere(
        (w) => w.requiredFarmStage == 1,
      );
      final hired = world.hireWorker(starterWorker);
      expect(hired.success, isTrue);
      expect(world.economy.coins, 500 - starterWorker.hireCost);

      world.workersFeature.reassignZone(starterWorker.id, 'enclosure_goat');
      expect(
        world.workersFeature.workerById(starterWorker.id)!.assignedZone,
        'enclosure_goat',
      );

      final beforeSalary = world.economy.coins;
      world.workersFeature.processDailySalaries(world.economy);
      expect(world.economy.coins, beforeSalary - starterWorker.dailySalary);

      world.economy.setCoins(0);
      world.workersFeature.processDailySalaries(world.economy);
      expect(
        world.workersFeature
            .workerById(starterWorker.id)!
            .pausedForUnpaidSalary,
        isTrue,
      );

      world.economy.setCoins(starterWorker.dailySalary);
      expect(
        world.workersFeature
            .payAndResume(starterWorker.id, world.economy)
            .success,
        isTrue,
      );
      expect(
        world.workersFeature
            .workerById(starterWorker.id)!
            .pausedForUnpaidSalary,
        isFalse,
      );

      for (final protectedSupplyId in const <String>[
        'tool_hoe',
        'tool_watering_can',
        'craft_seed_bag',
        'sapling_apple',
        'seed_turnip',
      ]) {
        final item = world.itemRegistry.itemById(protectedSupplyId)!;
        expect(item.isBuyable, isTrue);
        world.inventory.add(protectedSupplyId, 1, item);
        expect(
          world.selling.sell(protectedSupplyId, 1).result,
          SellResult.itemNotSellable,
        );
      }
    });

    test('Hive persistence saves bank balance, energy, tools, and workers across restarts without corrupting exterior position', () async {
      final tempDir = Directory.systemTemp.createTempSync(
        'buildings_hive_test',
      );
      Hive.init(tempDir.path);
      addTearDown(() async {
        await Hive.deleteFromDisk();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final repo = LocalPlayerSaveRepository();
      final world = GameWorld();
      world.initialize();
      world.economy.setCoins(300);
      expect(world.depositToBank(180).success, isTrue);

      final bankDef = world.buildingInteriors.byId('town_bank')!;
      world.enterBuilding(bankDef);
      expect(world.isInsideBuilding, isTrue);

      final starterWorker = world.workersFeature.catalog.firstWhere(
        (w) => w.requiredFarmStage == 1,
      );
      expect(world.hireWorker(starterWorker).success, isTrue);
      world.consumeEnergy(45);
      expect(world.clinicFirstAid().success, isTrue);

      await repo.save(world.toPlayerSave());
      final loadedSave = await repo.load();
      expect(loadedSave, isNotNull);

      final restored = GameWorld()..applyPlayerSave(loadedSave!);
      expect(restored.bankCoins, 180);
      expect(restored.energy, 60);
      expect(restored.isInsideBuilding, isFalse);
      expect(
        restored.workersFeature.workerById(starterWorker.id)?.name,
        starterWorker.name,
      );
      expect(
        restored.playerFeature.movementController.position.x,
        closeTo(bankDef.exteriorReturnPosition.x, 0.01),
      );
      expect(
        restored.playerFeature.movementController.position.y,
        closeTo(bankDef.exteriorReturnPosition.y, 0.01),
      );
    });
  });
}
