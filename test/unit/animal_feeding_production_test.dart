import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/game/world/game_world.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  group('Animal feeding, movement, eating, production, and persistence', () {
    test('enforces species-specific food compatibility without consuming invalid items', () {
      final world = GameWorld();
      world.initialize();

      world.inventory.add('material_wood', 3);
      world.inventory.add('feed_poultry', 2);
      world.inventory.add('feed_cattle', 2);
      world.inventory.add('feed_hay', 2);
      world.inventory.add('carrot', 2);
      world.inventory.add('fish_minnow', 2);
      world.inventory.add('food_bread', 2);

      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.chicken, 'feed_poultry'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.chicken, 'seed_turnip'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.chicken, 'feed_cattle'),
        isFalse,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.cow, 'feed_cattle'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.cow, 'feed_hay'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.cow, 'seed_turnip'),
        isFalse,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.sheep, 'feed_hay'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.goat, 'feed_goat'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.duck, 'feed_duck'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.rabbit, 'carrot'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.dog, 'food_bread'),
        isTrue,
      );
      expect(
        world.animalsFeature.acceptsFeedFor(AnimalType.cat, 'fish_minnow'),
        isTrue,
      );

      final beforeWood = world.inventory.quantityOf('material_wood');
      final badChicken = world.feedAnimalInteractive(
        'animal_chicken_1',
        'material_wood',
      );
      expect(badChicken.success, isFalse);
      expect(world.inventory.quantityOf('material_wood'), beforeWood);

      final badCow = world.feedAnimalInteractive('animal_cow_1', 'carrot');
      expect(badCow.success, isFalse);
      expect(world.inventory.quantityOf('carrot'), 2);
    });

    test(
      'consumes food from inventory, moves animal to food, and animates eating',
      () {
        final world = GameWorld();
        world.initialize();

        world.inventory.setQuantity('feed_poultry', 2);
        final hen = world.animalsFeature.componentFor('animal_chicken_1')!;
        final enc = hen.enclosure!;
        hen.position.setValues(
          enc.walkableBounds.right - 6,
          enc.walkableBounds.center.dy,
        );
        final startPos = hen.position.clone();

        final feedRes = world.feedAnimalInteractive(
          'animal_chicken_1',
          'feed_poultry',
        );
        expect(feedRes.success, isTrue);
        expect(world.inventory.quantityOf('feed_poultry'), 1);
        expect(hen.behaviorState, AnimalBehaviorState.walking);

        final piles = world.children.whereType<PlacedFeedComponent>().toList();
        expect(piles.length, 1);
        final pile = piles.first;
        expect(pile.position.distanceTo(startPos), greaterThanOrEqualTo(12.0));
        expect(pile.isBeingEaten, isFalse);

        for (int i = 0; i < 120; i++) {
          hen.update(1 / 60);
          pile.update(1 / 60);
          if (hen.behaviorState == AnimalBehaviorState.eating) break;
        }

        expect(hen.behaviorState, AnimalBehaviorState.eating);
        expect(hen.animationState, AnimalAnimationState.eating);
        expect(pile.isBeingEaten, isTrue);

        for (int i = 0; i < 210; i++) {
          hen.update(1 / 60);
          pile.update(1 / 60);
        }

        expect(hen.behaviorState, AnimalBehaviorState.idle);
        expect(pile.isConsumed, isTrue);
      },
    );

    test('following pet walks to placed food and eats', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.add('fish_minnow', 1);

      final cat = world.animalsFeature.componentFor('animal_cat_1')!;
      world.animalsFeature.togglePetFollow('animal_cat_1', Vector2(200, 300));
      expect(cat.isFollowingPlayer, isTrue);

      final res = world.feedAnimalInteractive('animal_cat_1', 'fish_minnow');
      expect(res.success, isTrue);
      expect(world.inventory.quantityOf('fish_minnow'), 0);

      for (int i = 0; i < 120; i++) {
        cat.update(1 / 60);
        if (cat.behaviorState == AnimalBehaviorState.eating) break;
      }

      expect(cat.behaviorState, AnimalBehaviorState.eating);
      expect(cat.animationState, AnimalAnimationState.eating);
    });

    test(
      'hunger progression and timed non-instant production across species',
      () {
        final world = GameWorld();
        world.initialize();
        world.inventory.add('feed_poultry', 1);
        world.inventory.add('feed_duck', 1);
        world.inventory.add('feed_cattle', 1);
        world.inventory.add('feed_goat', 1);
        world.inventory.add('feed_hay', 1);
        world.inventory.add('feed_rabbit', 1);

        final specs =
            <({String id, String feed, String product, int interval})>[
              (
                id: 'animal_chicken_1',
                feed: 'feed_poultry',
                product: 'animal_product_egg',
                interval: 600,
              ),
              (
                id: 'animal_duck_1',
                feed: 'feed_duck',
                product: 'animal_product_duck_egg',
                interval: 600,
              ),
              (
                id: 'animal_cow_1',
                feed: 'feed_cattle',
                product: 'animal_product_milk',
                interval: 900,
              ),
              (
                id: 'animal_goat_1',
                feed: 'feed_goat',
                product: 'animal_product_goat_milk',
                interval: 720,
              ),
              (
                id: 'animal_sheep_1',
                feed: 'feed_hay',
                product: 'animal_product_wool',
                interval: 1080,
              ),
              (
                id: 'animal_rabbit_1',
                feed: 'feed_rabbit',
                product: 'animal_product_rabbit_wool',
                interval: 660,
              ),
            ];

        for (final s in specs) {
          expect(world.feedAnimalInteractive(s.id, s.feed).success, isTrue);
          expect(
            world.animalsFeature.stateFor(s.id)!.productionState,
            AnimalProductionState.readyToProduce,
          );
          expect(world.collectAnimalProduct(s.id).success, isFalse);
        }

        world.animalsFeature.updateCare(599);
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.productionState,
          AnimalProductionState.readyToProduce,
        );

        world.animalsFeature.updateCare(1);
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.productionState,
          AnimalProductionState.productReady,
        );
        expect(
          world.animalsFeature.stateFor('animal_duck_1')!.productionState,
          AnimalProductionState.productReady,
        );
        expect(
          world.animalsFeature.stateFor('animal_sheep_1')!.productionState,
          AnimalProductionState.readyToProduce,
        );

        world.animalsFeature.updateCare(500);
        for (final s in specs) {
          expect(
            world.animalsFeature.stateFor(s.id)!.productionState,
            AnimalProductionState.productReady,
          );
          final beforeQty = world.inventory.quantityOf(s.product);
          final col = world.collectAnimalProduct(s.id);
          expect(col.success, isTrue);
          expect(col.itemId, s.product);
          expect(world.inventory.quantityOf(s.product), beforeQty + 1);

          final dup = world.collectAnimalProduct(s.id);
          expect(dup.success, isFalse);
          expect(world.inventory.quantityOf(s.product), beforeQty + 1);
        }

        world.animalsFeature.updateCare(1200);
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.careState,
          AnimalCareState.content,
        );
        world.animalsFeature.updateCare(1200);
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.careState,
          AnimalCareState.hungry,
        );
        world.animalsFeature.updateCare(60);
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.careState,
          AnimalCareState.hungry,
        );
      },
    );

    test(
      'inventory capacity prevents product loss and wool loss when bag is full',
      () {
        final world = GameWorld();
        world.initialize();

        world.inventory.add('feed_poultry', 1);
        world.feedAnimalInteractive('animal_chicken_1', 'feed_poultry');
        world.animalsFeature.updateCare(600);
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.productionState,
          AnimalProductionState.productReady,
        );

        world.inventory.clear();
        for (int i = 0; i < world.inventory.slotCount; i++) {
          world.inventory.add('filler_$i', 1);
        }
        expect(world.inventory.isFull, isTrue);

        final blockedCollect = world.collectAnimalProduct('animal_chicken_1');
        expect(blockedCollect.success, isFalse);
        expect(blockedCollect.message.toLowerCase(), contains('full'));
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.productionState,
          AnimalProductionState.productReady,
        );

        world.inventory.remove('filler_0', 1);
        final okCollect = world.collectAnimalProduct('animal_chicken_1');
        expect(okCollect.success, isTrue);
        expect(world.inventory.quantityOf('animal_product_egg'), 1);

        world.inventory.clear();
        world.inventory.add('animal_product_wool', 2);
        for (int i = 0; i < world.inventory.slotCount - 1; i++) {
          world.inventory.add('pack_filler_$i', 1);
        }
        expect(world.inventory.isFull, isTrue);

        final blockedPack = world.packWool();
        expect(blockedPack.success, isFalse);
        expect(world.inventory.quantityOf('animal_product_wool'), 2);
        expect(world.inventory.quantityOf('packaged_wool'), 0);

        world.inventory.remove('animal_product_wool', 1);
        expect(world.inventory.quantityOf('animal_product_wool'), 1);
        final swapPack = world.packWool();
        expect(swapPack.success, isTrue);
        expect(world.inventory.quantityOf('animal_product_wool'), 0);
        expect(world.inventory.quantityOf('packaged_wool'), 1);
      },
    );

    test('feeding station consumes compatible feeds from inventory and feeds enclosure', () {
      final world = GameWorld();
      world.initialize();

      world.inventory.setQuantity('seed_turnip', 2);
      final res = world.feedEnclosureFromInventory(
        'enclosure_chicken',
        'seed_turnip',
      );
      expect(res.success, isTrue);
      expect(world.inventory.quantityOf('seed_turnip'), 1);
      expect(
        world.animalsFeature.stateFor('animal_chicken_1')!.productionState,
        AnimalProductionState.readyToProduce,
      );
      expect(
        world.animalsFeature.stateFor('animal_chicken_2')!.productionState,
        AnimalProductionState.readyToProduce,
      );
      expect(
        world.animalsFeature
            .feedingStationFor('enclosure_chicken')!
            .foodCharges,
        0,
      );

      final res2 = world.feedEnclosureFromInventory(
        'enclosure_chicken',
        'seed_turnip',
      );
      expect(res2.success, isTrue);
      expect(world.inventory.quantityOf('seed_turnip'), 0);
      expect(
        world.animalsFeature
            .feedingStationFor('enclosure_chicken')!
            .foodCharges,
        2,
      );
    });

    test('Hive persistence accurately restores animal states, timers, trough charges, and wool', () async {
      final tempDir = Directory.systemTemp.createTempSync('animal_hive_test');
      Hive.init(tempDir.path);
      addTearDown(() async {
        await Hive.deleteFromDisk();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final repo = LocalPlayerSaveRepository();
      final world1 = GameWorld();
      world1.initialize();

      world1.inventory.add('feed_poultry', 1);
      world1.inventory.add('feed_cattle', 1);
      world1.inventory.add('feed_hay', 1);
      world1.feedAnimalInteractive('animal_chicken_1', 'feed_poultry');
      world1.feedAnimalInteractive('animal_cow_1', 'feed_cattle');
      world1.feedEnclosureFromInventory('enclosure_sheep', 'feed_hay');

      world1.animalsFeature.updateCare(300);
      expect(
        world1.animalsFeature
            .stateFor('animal_chicken_1')!
            .secondsSinceProduced,
        300,
      );
      expect(
        world1.animalsFeature.stateFor('animal_cow_1')!.secondsSinceProduced,
        300,
      );

      world1.animalsFeature.updateCare(300);
      expect(
        world1.animalsFeature.stateFor('animal_chicken_1')!.productionState,
        AnimalProductionState.productReady,
      );
      expect(
        world1.animalsFeature.stateFor('animal_cow_1')!.productionState,
        AnimalProductionState.readyToProduce,
      );
      expect(
        world1.animalsFeature.stateFor('animal_cow_1')!.secondsSinceProduced,
        600,
      );

      world1.inventory.add('animal_product_wool', 1);
      expect(world1.packWool().success, isTrue);

      await repo.save(world1.toPlayerSave());

      final loadedSave = await repo.load();
      expect(loadedSave, isNotNull);

      final world2 = GameWorld()..applyPlayerSave(loadedSave!);
      expect(
        world2.animalsFeature.stateFor('animal_chicken_1')!.productionState,
        AnimalProductionState.productReady,
      );
      expect(
        world2.animalsFeature.stateFor('animal_cow_1')!.productionState,
        AnimalProductionState.readyToProduce,
      );
      expect(
        world2.animalsFeature.stateFor('animal_cow_1')!.secondsSinceProduced,
        600,
      );
      expect(world2.inventory.quantityOf('packaged_wool'), 1);

      world2.animalsFeature.updateCare(300);
      expect(
        world2.animalsFeature.stateFor('animal_cow_1')!.productionState,
        AnimalProductionState.productReady,
      );
      expect(
        world2.collectAnimalProduct('animal_cow_1').itemId,
        'animal_product_milk',
      );
    });
  });
}
