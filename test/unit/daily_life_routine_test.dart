import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/features/farming/building_interior.dart';
import 'package:my_little_town/features/player/player.dart';
import 'package:my_little_town/game/systems/game_time_system.dart';
import 'package:my_little_town/game/world/game_world.dart';

void main() {
  group(
    'Daily Life Needs: Hunger, Energy, Hygiene, Cooking, Eating & Sleeping',
    () {
      test('gameplay actions adjust energy, hunger, and hygiene cleanly with safe bounds', () {
        final world = GameWorld();
        world.initialize();

        expect(world.energy, 100);
        expect(world.hunger, 100);
        expect(world.hygiene, 100);

        world.consumeEnergy(10);
        expect(world.energy, 90);
        expect(world.hunger, 98);
        expect(world.hygiene, 99);

        for (var i = 0; i < 60; i++) {
          world.consumeEnergy(1);
        }
        expect(world.hunger, greaterThanOrEqualTo(10));
        expect(world.hygiene, greaterThanOrEqualTo(15));
      });

      test('cooking checks ingredients & bag capacity before deducting and adds prepared dish', () {
        final world = GameWorld();
        world.initialize();
        world.inventory.clear();

        expect(
          world.cookingFeature.cook('recipe_vegetable_soup').success,
          isFalse,
        );

        world.inventory.add('carrot', 1, world.itemRegistry.itemById('carrot'));
        expect(
          world.cookingFeature.cook('recipe_vegetable_soup').success,
          isFalse,
        );
        expect(world.inventory.quantityOf('carrot'), 1);

        world.inventory.add('turnip', 1, world.itemRegistry.itemById('turnip'));
        for (final item in world.itemRegistry.allItems) {
          if (world.inventory.freeSlotCount == 0) break;
          if (world.inventory.quantityOf(item.id) == 0 &&
              item.id != 'vegetable_soup') {
            world.inventory.add(item.id, 1, item);
          }
        }
        final fullRes = world.cookingFeature.cook('recipe_vegetable_soup');
        expect(fullRes.success, isFalse);
        expect(world.inventory.quantityOf('carrot'), 1);
        expect(world.inventory.quantityOf('turnip'), 1);

        world.inventory.clear();
        world.inventory.add('carrot', 1, world.itemRegistry.itemById('carrot'));
        world.inventory.add('turnip', 1, world.itemRegistry.itemById('turnip'));
        final cooked = world.cookingFeature.cook('recipe_vegetable_soup');
        expect(cooked.success, isTrue);
        expect(cooked.outputItemId, 'vegetable_soup');
        expect(world.inventory.quantityOf('carrot'), 0);
        expect(world.inventory.quantityOf('turnip'), 0);
        expect(world.inventory.quantityOf('vegetable_soup'), 1);
      });

      test('eating deducts inventory safely, restores energy & hunger, and prevents duplicate consumption', () {
        final world = GameWorld();
        world.initialize();
        world.inventory.clear();

        world.consumeEnergy(50);
        world.adjustHunger(-40);
        final beforeEnergy = world.energy;
        final beforeHunger = world.hunger;

        expect(world.eatFood('material_wood').success, isFalse);
        expect(world.eatFood('vegetable_soup').success, isFalse);

        world.inventory.add(
          'vegetable_soup',
          1,
          world.itemRegistry.itemById('vegetable_soup'),
        );
        final ate = world.eatFood('vegetable_soup');
        expect(ate.success, isTrue);
        expect(world.inventory.quantityOf('vegetable_soup'), 0);
        expect(world.energy, greaterThan(beforeEnergy));
        expect(world.hunger, greaterThan(beforeHunger));
        expect(
          world.playerFeature.playerComponent.actionType,
          PlayerActionType.eat,
        );

        final secondAte = world.eatFood('vegetable_soup');
        expect(secondAte.success, isFalse);
      });

      test('farmhouse sink, shower, and functional furniture stations update hygiene & advance days on sleep', () {
        final world = GameWorld(
          time: const GameTime(day: 2, secondsOfDay: 18 * 3600),
        );
        world.initialize();

        final farmhouse = world.buildingInteriors.byId('farmhouse')!;
        expect(
          farmhouse.furnitureItems.map((f) => f.kind),
          containsAll(<InteriorFurnitureKind>[
            InteriorFurnitureKind.bed,
            InteriorFurnitureKind.wardrobe,
            InteriorFurnitureKind.fridge,
            InteriorFurnitureKind.kitchenCounter,
            InteriorFurnitureKind.stove,
            InteriorFurnitureKind.sink,
            InteriorFurnitureKind.shower,
            InteriorFurnitureKind.storageChest,
          ]),
        );
        expect(
          farmhouse.stations.map((s) => s.type),
          containsAll(<InteriorStationType>[
            InteriorStationType.bed,
            InteriorStationType.wardrobe,
            InteriorStationType.fridge,
            InteriorStationType.stove,
            InteriorStationType.sink,
            InteriorStationType.shower,
            InteriorStationType.storage,
            InteriorStationType.exitDoor,
          ]),
        );

        world.adjustHygiene(-60);
        expect(world.hygiene, 40);
        final washRes = world.washAtSink();
        expect(washRes.success, isTrue);
        expect(world.hygiene, 85);
        expect(
          world.playerFeature.playerComponent.actionType,
          PlayerActionType.wash,
        );

        world.consumeEnergy(15);
        final showerRes = world.takeShower();
        expect(showerRes.success, isTrue);
        expect(world.hygiene, 100);
        expect(world.energy, 90);
        expect(world.washAtSink().success, isFalse);

        world.adjustHunger(-78);
        expect(world.hunger, 20);
        world.sleepUntilMorning();
        expect(world.gameTime.day, 3);
        expect(world.gameTime.secondsOfDay, 6 * 3600);
        expect(world.energy, 100);
        expect(world.hunger, 75);
      });

      test('Hive persistence saves needs, cooking states, and clock accurately without advancing days on restart', () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'daily_life_hive_test',
        );
        Hive.init(tempDir.path);
        addTearDown(() async {
          await Hive.deleteFromDisk();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final repo = LocalPlayerSaveRepository();
        final world = GameWorld(
          time: const GameTime(day: 5, secondsOfDay: 14 * 3600 + 30 * 60),
        );
        world.initialize();
        world.consumeEnergy(25);
        world.adjustHunger(-30);
        world.adjustHygiene(-20);
        world.inventory.add('tomato', 2, world.itemRegistry.itemById('tomato'));
        expect(
          world.cookingFeature.cook('recipe_tomato_salad').success,
          isTrue,
        );

        await repo.save(world.toPlayerSave());
        final loaded = await repo.load();
        expect(loaded, isNotNull);

        final restored = GameWorld()..applyPlayerSave(loaded!);
        expect(restored.gameTime.day, 5);
        expect(restored.gameTime.secondsOfDay, 14 * 3600 + 30 * 60);
        expect(restored.energy, world.energy);
        expect(restored.hunger, world.hunger);
        expect(restored.hygiene, world.hygiene);
        expect(restored.inventory.quantityOf('tomato_salad'), 1);
        expect(
          restored.cookingFeature.stateFor('recipe_tomato_salad').timesCooked,
          1,
        );
      });
    },
  );
}
