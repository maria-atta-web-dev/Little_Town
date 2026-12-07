import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:vector_math/vector_math.dart';

import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/features/farming/environment.dart';
import 'package:my_little_town/features/npc/npc.dart';
import 'package:my_little_town/features/quests/quests.dart';
import 'package:my_little_town/game/world/game_world.dart';

void main() {
  group('Living Neighbourhood: NPCs, schedules, activities & boundaries', () {
    test('includes male, female, and child NPCs with safe boundaries and non-enterable neighbor houses', () {
      final world = GameWorld();
      world.initialize();

      final npcs = world.npcFeature.registry.allNPCs;
      final women = npcs.where((n) => n.isFemale && !n.isChild).toList();
      final men = npcs.where((n) => !n.isFemale && !n.isChild).toList();
      final children = npcs.where((n) => n.isChild).toList();

      expect(women.length, greaterThanOrEqualTo(5));
      expect(men.length, greaterThanOrEqualTo(4));
      expect(children.length, greaterThanOrEqualTo(2));

      for (var i = 1; i <= 6; i++) {
        expect(world.buildingInteriors.byId('villager_house_$i'), isNull);
      }

      for (final npc in npcs) {
        final points = <Vector2>[
          npc.homeLocation,
          npc.preferredLocation,
          for (final entry in npc.schedule) entry.location,
        ];
        for (final pt in points) {
          expect(
            EnvironmentManager.farmPlotFenceRect.contains(
              ui.Offset(pt.x, pt.y),
            ),
            isFalse,
          );
          if (npc.isChild) {
            expect(
              EnvironmentManager.playgroundSafeAreaRect.contains(
                ui.Offset(pt.x, pt.y),
              ),
              isTrue,
            );
          }
          final bodyRect = ui.Rect.fromCenter(
            center: ui.Offset(pt.x, pt.y + 3),
            width: 16,
            height: 14,
          );
          for (final solid in world.environmentManager.solidHitboxes) {
            expect(solid.overlaps(bodyRect), isFalse);
          }
        }
      }
    });

    test('schedules run diverse daily activities, keep sitting NPCs on benches, and trigger social chatting', () {
      final world = GameWorld();
      world.initialize();

      world.npcFeature.updateSchedules(9 * 3600);
      expect(
        world.npcFeature.componentFor('npc_baker_nadia')!.currentActivity,
        'visiting_market_stall',
      );
      expect(
        world.npcFeature.componentFor('npc_resident_hassan')!.currentActivity,
        'shopping',
      );

      world.npcFeature.updateSchedules(12 * 3600);
      final luna = world.npcFeature.componentFor('npc_resident_luna')!;
      expect(luna.currentActivity, 'shopping');

      world.npcFeature.updateSchedules(17 * 3600);
      final sam = world.npcFeature.componentFor('npc_carpenter_sam')!;
      final hassan = world.npcFeature.componentFor('npc_resident_hassan')!;
      expect(sam.currentActivity, 'sitting_bench');
      expect(hassan.currentActivity, 'sitting_bench');

      sam.position.setValues(749, 293);
      sam.stop();
      world.npcFeature.updateSchedules(17 * 3600 + 200);
      expect(sam.currentTarget, isNull);

      final mara = world.npcFeature.componentFor('npc_mayor_mara')!;
      final ayesha = world.npcFeature.componentFor('npc_resident_ayesha')!;
      mara.setCurrentActivity('walking_town');
      ayesha.setCurrentActivity('walking_town');
      mara.position.setValues(600, 260);
      ayesha.position.setValues(620, 260);
      world.npcFeature.updateSocialInteractions();
      expect(mara.isSocializing, isTrue);
      expect(ayesha.isSocializing, isTrue);
      expect(mara.state, NPCAnimationState.talking);
      expect(ayesha.state, NPCAnimationState.talking);
    });
  });

  group(
    'Park Bench, Community Garden, Dialogue, Community Quests & Persistence',
    () {
      test('park bench resting, community garden watering, dialogue variety, and friendship updates work cleanly', () {
        final world = GameWorld();
        world.initialize();

        world.consumeEnergy(30);
        final beforeBench = world.energy;
        expect(world.restOnParkBench().success, isTrue);
        expect(world.energy, beforeBench + 5);
        expect(world.restOnParkBench().success, isFalse);

        world.questFeature.makeAvailable('quest_community_garden');
        world.questFeature.accept('quest_community_garden');

        final beforeElsa = world.npcFeature
            .friendshipFor('npc_gardener_elsa')
            .friendshipPoints;
        expect(world.waterCommunityGarden().success, isTrue);
        expect(world.environmentManager.communityGarden!.isWatered, isTrue);
        expect(
          world.npcFeature.friendshipFor('npc_gardener_elsa').friendshipPoints,
          beforeElsa + 2,
        );
        expect(world.waterCommunityGarden().success, isFalse);

        final gardenQuest = world.questFeature.stateFor(
          'quest_community_garden',
        );
        expect(gardenQuest.objectivesProgress['0'], 1);

        final dialogue = DialogueSystem(npcFeature: world.npcFeature);
        dialogue.start('npc_gardener_elsa');
        dialogue.selectTopic('community');
        expect(dialogue.currentLine, isNotEmpty);
        dialogue.end();

        final ptsBefore = world.npcFeature
            .friendshipFor('npc_resident_hassan')
            .friendshipPoints;
        final line1 = world.npcFeature.startConversation(
          'npc_resident_hassan',
          currentGameDay: 1,
        );
        final line2 = world.npcFeature.startConversation(
          'npc_resident_hassan',
          currentGameDay: 1,
        );
        expect(line1, isNot(line2));
        expect(
          world.npcFeature
              .friendshipFor('npc_resident_hassan')
              .friendshipPoints,
          ptsBefore + 2,
        );
        world.npcFeature.startConversation(
          'npc_resident_hassan',
          currentGameDay: 2,
        );
        expect(
          world.npcFeature
              .friendshipFor('npc_resident_hassan')
              .friendshipPoints,
          ptsBefore + 4,
        );
      });

      test('community missions progress from real actions and persist NPC state to Hive cleanly', () async {
        final tempDir = Directory.systemTemp.createTempSync('npc_hive_test');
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

        world.questFeature.makeAvailable('quest_community_helpers_care');
        world.questFeature.accept('quest_community_helpers_care');

        world.inventory.add('feed_poultry', 2);
        expect(
          world
              .feedAnimalInteractive('animal_chicken_1', 'feed_poultry')
              .success,
          isTrue,
        );
        expect(
          world
              .feedAnimalInteractive('animal_chicken_1', 'feed_poultry')
              .success,
          isTrue,
        );
        world.npcFeature.startConversation('npc_child_sara', currentGameDay: 1);
        world.reportQuestProgress(ObjectiveType.talkToNpc, 'npc_child_sara');
        world.npcFeature.endConversation('npc_child_sara');

        final helperState = world.questFeature.stateFor(
          'quest_community_helpers_care',
        );
        expect(helperState.status, QuestStatus.completed);

        final elsaBefore = world.npcFeature.friendshipFor('npc_gardener_elsa');
        elsaBefore.friendshipPoints = 14;
        elsaBefore.lastTalkedDay = 2;
        world.npcFeature.updateSchedules(12 * 3600);

        for (var i = 0; i < 60; i++) {
          world.update(1 / 60);
        }

        await repo.save(world.toPlayerSave());
        final loaded = await repo.load();
        expect(loaded, isNotNull);

        final restored = GameWorld()..applyPlayerSave(loaded!);
        final elsaAfter = restored.npcFeature.friendshipFor(
          'npc_gardener_elsa',
        );
        expect(elsaAfter.friendshipPoints, 14);
        expect(elsaAfter.lastTalkedDay, 2);
        expect(elsaAfter.lastActivity, isNotEmpty);
        expect(
          restored.questFeature.stateFor('quest_community_helpers_care').status,
          QuestStatus.completed,
        );
      });
    },
  );
}
