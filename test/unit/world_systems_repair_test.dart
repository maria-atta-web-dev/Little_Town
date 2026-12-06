import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/features/farming/environment.dart';
import 'package:my_little_town/features/npc/npc.dart';
import 'package:my_little_town/game/world/game_world.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  group('Animal enclosures and boundary enforcement', () {
    test(
      'chickens, sheep, and cows stay inside separate fenced enclosures',
      () {
        final world = GameWorld();
        world.initialize();

        final enclosures = world.animalsFeature.enclosures.all;
        expect(enclosures.length, 6);

        // Verify enclosures do not overlap one another or farm plots.
        for (int i = 0; i < enclosures.length; i++) {
          expect(
            enclosures[i].bounds.overlaps(EnvironmentManager.farmPlotFenceRect),
            isFalse,
          );
          for (int j = i + 1; j < enclosures.length; j++) {
            expect(
              enclosures[i].bounds.overlaps(enclosures[j].bounds),
              isFalse,
            );
          }
        }

        // Open all gates to prove animals still never escape their enclosures.
        for (final gate in world.animalsFeature.gates) {
          world.toggleEnclosureGate(gate);
          expect(gate.isOpen, isTrue);
        }

        for (int i = 0; i < 600; i++) {
          world.update(1 / 60);
        }

        for (final animal in world.animalsFeature.farmAnimals) {
          final enc = animal.enclosure;
          expect(enc, isNotNull);
          expect(
            enc!.walkableBounds.contains(
              ui.Offset(animal.position.x, animal.position.y),
            ),
            isTrue,
            reason: '${animal.id} escaped ${enc.id} at ${animal.position}',
          );
        }
      },
    );

    test('legacy out-of-bounds animal positions return inside enclosure', () {
      final animals = AnimalsFeatureImpl(
        registry: createDefaultAnimalRegistry(),
      );
      animals.animalStatesFromJson([
        {
          'id': 'animal_cow_1',
          'type': AnimalType.cow.index,
          'position_x': 50.0,
          'position_y': 50.0,
        },
      ]);

      final cow = animals.componentFor('animal_cow_1')!;
      expect(
        cow.enclosure!.walkableBounds.contains(
          ui.Offset(cow.position.x, cow.position.y),
        ),
        isTrue,
      );
    });
  });

  group('Animal feeding, production, and duplicate prevention', () {
    test(
      'animals require feeding before producing and prevent double collect',
      () {
        final animals = AnimalsFeatureImpl(
          registry: createDefaultAnimalRegistry(),
        );
        animals.spawnDefaultAnimals();

        // Unfed chicken must not become productReady even after long care time.
        for (int i = 0; i < 1200; i++) {
          animals.updateCare(1.0);
        }
        expect(
          animals.stateFor('animal_chicken_1')!.productionState,
          AnimalProductionState.needsFeeding,
        );
        expect(animals.collectProduct('animal_chicken_1').success, isFalse);

        // Feed chicken, advance production interval, collect Fresh Egg once.
        final rejectRes = animals.feedAnimal(
          'animal_chicken_1',
          'material_wood',
        );
        expect(rejectRes.success, isFalse);
        final feedRes = animals.feedAnimal('animal_chicken_1', 'feed_poultry');
        expect(feedRes.success, isTrue);

        final chickenData = animals.dataFor(AnimalType.chicken)!;
        animals.updateCare(chickenData.produceIntervalSeconds.toDouble());

        expect(
          animals.stateFor('animal_chicken_1')!.productionState,
          AnimalProductionState.productReady,
        );

        final collect1 = animals.collectProduct('animal_chicken_1');
        expect(collect1.success, isTrue);
        expect(collect1.itemId, 'animal_product_egg');
        expect(collect1.quantity, 1);

        // Duplicate collection in same cycle must fail.
        final collect2 = animals.collectProduct('animal_chicken_1');
        expect(collect2.success, isFalse);
      },
    );

    test('cow produces milk and sheep produces wool after feeding', () {
      final animals = AnimalsFeatureImpl(
        registry: createDefaultAnimalRegistry(),
      );
      animals.spawnDefaultAnimals();

      animals.feedAnimal('animal_cow_1', 'material_fiber');
      animals.feedAnimal('animal_sheep_1', 'material_fiber');
      animals.updateCare(1500);

      final cowCollect = animals.collectProduct('animal_cow_1');
      final sheepCollect = animals.collectProduct('animal_sheep_1');

      expect(cowCollect.success, isTrue);
      expect(cowCollect.itemId, 'animal_product_milk');
      expect(sheepCollect.success, isTrue);
      expect(sheepCollect.itemId, 'animal_product_wool');
    });

    test(
      'feeding station feeds enclosure animals and adds to inventory flow',
      () {
        final world = GameWorld();
        world.initialize();

        final res = world.animalsFeature.feedEnclosure(
          'enclosure_chicken',
          'feed_poultry',
        );
        expect(res.success, isTrue);
        expect(
          world.animalsFeature.stateFor('animal_chicken_1')!.productionState,
          AnimalProductionState.readyToProduce,
        );
      },
    );
  });

  group('NPC placement, schedules, and dialogue safety', () {
    test('all NPCs stay outside player crop plots and solid buildings', () {
      final world = GameWorld();
      world.initialize();

      final farmZone = EnvironmentManager.farmPlotFenceRect;
      final buildingSolids = world.environmentManager.solidHitboxes;

      for (final npc in world.npcFeature.registry.allNPCs) {
        final points = <Vector2>[
          npc.homeLocation,
          npc.preferredLocation,
          for (final entry in npc.schedule) entry.location,
        ];
        for (final pt in points) {
          final offset = ui.Offset(pt.x, pt.y);
          expect(
            farmZone.contains(offset),
            isFalse,
            reason: '${npc.id} point $pt fell inside player farm zone',
          );
          for (final enc in world.animalsFeature.enclosures.all) {
            expect(
              enc.bounds.contains(offset),
              isFalse,
              reason: '${npc.id} point $pt fell inside ${enc.id}',
            );
          }
          for (final solid in buildingSolids) {
            expect(
              solid.contains(offset),
              isFalse,
              reason: '${npc.id} point $pt fell inside solid $solid',
            );
            final bodyRect = ui.Rect.fromCenter(
              center: ui.Offset(pt.x, pt.y + 3),
              width: 16,
              height: 14,
            );
            expect(
              solid.overlaps(bodyRect),
              isFalse,
              reason: '${npc.id} bodyRect at $pt overlaps solid $solid',
            );
          }
        }
      }
    });

    test(
      'overnight schedule entries match early morning hours 00:00..05:00',
      () {
        final registry = createDefaultNPCRegistry();
        final mara = registry.npcById('npc_mayor_mara')!;
        expect(mara.entryAt(2 * 3600)?.action, 'sleeping');
        expect(mara.entryAt(23 * 3600)?.action, 'sleeping');
        expect(mara.entryAt(9 * 3600)?.action, 'tending_shop');
      },
    );

    test('dialogue handles all topics and missing NPC safely', () {
      final npcFeature = NpcFeatureImpl(
        registry: createDefaultNPCRegistry(),
        timeProvider: () => 9 * 3600,
      );
      npcFeature.spawnAll();
      final dialogue = DialogueSystem(npcFeature: npcFeature);

      // Missing NPC should not throw or activate dialogue.
      dialogue.start('npc_unknown');
      expect(dialogue.isActive, isFalse);

      for (final npc in npcFeature.registry.allNPCs) {
        dialogue.start(npc.id);
        expect(dialogue.isActive, isTrue);
        expect(dialogue.currentLine, isNotNull);

        for (final topic in const ['greeting', 'how_are_you', 'help']) {
          dialogue.selectTopic(topic);
          expect(dialogue.currentLine, isNotEmpty);
        }

        dialogue.end();
        expect(dialogue.isActive, isFalse);
      }
    });
  });

  group('House entrances, interiors, and bridge walkability', () {
    test(
      'building doors only trigger at front entrance and restore return pos',
      () {
        final world = GameWorld();
        world.initialize();

        // Back wall of Farmhouse (y=120) must NOT trigger door entry.
        const backWallRect = ui.Rect.fromLTWH(245, 115, 20, 20);
        expect(world.buildingInteriors.doorNear(backWallRect), isNull);

        // Front door step of Farmhouse (y=245) triggers entry.
        const frontDoorRect = ui.Rect.fromLTWH(245, 240, 20, 20);
        final def = world.buildingInteriors.doorNear(frontDoorRect);
        expect(def, isNotNull);
        expect(def!.buildingId, 'farmhouse');

        world.enterBuilding(def);
        expect(world.isInsideBuilding, isTrue);

        // Saving while indoors exports exterior return coordinates so player
        // never loads trapped inside walls.
        final save = world.toPlayerSave();
        expect(save.playerPosition['x'], def.exteriorReturnPosition.x);
        expect(save.playerPosition['y'], def.exteriorReturnPosition.y);

        world.exitBuilding();
        expect(world.isInsideBuilding, isFalse);
        expect(
          world.playerFeature.movementController.position.x,
          closeTo(def.exteriorReturnPosition.x, 0.01),
        );
      },
    );

    test('wooden bridge corridor across pond is walkable', () {
      final world = GameWorld();
      world.initialize();

      final bridgeCenter = EnvironmentManager.bridgeRect.center;
      final playerBox = ui.Rect.fromCenter(
        center: bridgeCenter,
        width: 16,
        height: 18,
      );
      for (final solid in world.playerFeature.movementController.solids) {
        expect(
          solid.overlaps(playerBox),
          isFalse,
          reason: 'Solid $solid unexpectedly blocked bridge center',
        );
      }
    });

    test(
      'closing an enclosure gate while standing inside never traps player',
      () {
        final world = GameWorld();
        world.initialize();

        final gate = world.animalsFeature.gates.first;
        world.toggleEnclosureGate(gate);
        expect(gate.isOpen, isTrue);

        final gateCenter = gate.hitbox.center;
        world.playerFeature.movementController.position.setValues(
          gateCenter.dx,
          gateCenter.dy,
        );
        world.playerFeature.syncPosition();

        world.toggleEnclosureGate(gate);
        expect(gate.isOpen, isFalse);

        final playerBox = world.playerFeature.movementController.hitbox;
        expect(playerBox.overlaps(gate.hitbox), isFalse);
      },
    );
  });

  group('NPC obstacle detouring and multi-hour schedule safety', () {
    test('house-crossing NPCs detour around buildings to reach their front doors', () {
      final world = GameWorld();
      world.initialize();

      for (final npcId in const [
        'npc_resident_luna',
        'npc_gardener_elsa',
        'npc_fisher_leo',
        'npc_carpenter_sam',
      ]) {
        final comp = world.npcFeature.componentFor(npcId)!;
        final data = comp.npcData;
        comp.position.setFrom(data.preferredLocation);
        comp.setTarget(data.homeLocation);

        for (int i = 0; i < 600; i++) {
          comp.update(1 / 60);
        }

        final dist = comp.position.distanceTo(data.homeLocation);
        expect(
          dist,
          lessThan(12.0),
          reason:
              '$npcId got stuck at ${comp.position} instead of ${data.homeLocation}',
        );
      }
    });

    test('NPC daytime strolling stays outside farm plots and enclosures', () {
      final world = GameWorld();
      world.initialize();

      for (int sec = 6 * 3600; sec <= 21 * 3600; sec += 90) {
        world.npcFeature.updateSchedules(sec);
        for (int step = 0; step < 30; step++) {
          for (final comp in world.npcFeature.components) {
            comp.update(1 / 60);
          }
        }
      }

      for (final comp in world.npcFeature.components) {
        final offset = ui.Offset(comp.position.x, comp.position.y);
        expect(
          EnvironmentManager.farmPlotFenceRect.contains(offset),
          isFalse,
          reason: '${comp.id} entered player farm area at ${comp.position}',
        );
        for (final enc in world.animalsFeature.enclosures.all) {
          expect(
            enc.bounds.contains(offset),
            isFalse,
            reason: '${comp.id} entered ${enc.id} at ${comp.position}',
          );
        }
      }
    });
  });

  group('Animal AI states, species speeds, and NPC gift dialogue', () {
    test('animals use distinct species speeds and transition animations', () {
      final world = GameWorld();
      world.initialize();

      final chicken = world.animalsFeature.componentFor('animal_chicken_1')!;
      final sheep = world.animalsFeature.componentFor('animal_sheep_1')!;
      final cow = world.animalsFeature.componentFor('animal_cow_1')!;

      expect(cow.animalData.walkSpeed, lessThan(sheep.animalData.walkSpeed));
      expect(
        sheep.animalData.walkSpeed,
        lessThan(chicken.animalData.walkSpeed),
      );

      chicken.triggerEating();
      expect(chicken.behaviorState, AnimalBehaviorState.eating);
      expect(chicken.animationState, AnimalAnimationState.eating);

      cow.triggerHappyReaction();
      expect(cow.behaviorState, AnimalBehaviorState.interacting);
      expect(cow.animationState, AnimalAnimationState.happy);
      for (int i = 0; i < 120; i++) {
        cow.update(1 / 60);
      }
      expect(cow.behaviorState, AnimalBehaviorState.idle);
    });

    test('NPC gift_response dialogue and endConversation restore idle', () {
      final npcFeature = NpcFeatureImpl(
        registry: createDefaultNPCRegistry(),
        timeProvider: () => 9 * 3600,
      );
      npcFeature.spawnAll();
      final dialogue = DialogueSystem(npcFeature: npcFeature);

      dialogue.start('npc_mayor_mara');
      npcFeature.startConversation('npc_mayor_mara');
      expect(
        npcFeature.componentFor('npc_mayor_mara')!.state,
        NPCAnimationState.talking,
      );

      final gift = npcFeature.giveGift('npc_mayor_mara', 'animal_product_egg');
      expect(gift.success, isTrue);
      dialogue.selectTopic('gift_response');
      expect(dialogue.currentLine, isNotEmpty);

      dialogue.end();
      expect(dialogue.isActive, isFalse);
      expect(
        npcFeature.componentFor('npc_mayor_mara')!.state,
        NPCAnimationState.idle,
      );
    });
  });
}
