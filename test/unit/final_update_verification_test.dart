import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:vector_math/vector_math.dart';

import 'package:my_little_town/core/audio/audio_manager.dart';
import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/features/player/player_model.dart';
import 'package:my_little_town/features/quests/quests.dart';
import 'package:my_little_town/game/world/game_world.dart';

void main() {
  group('Final Update: Speed, facing interactions, sequential missions, sleep & audio', () {
    test('reduced movement speed stops immediately when input clears', () {
      final world = GameWorld();
      world.initialize();

      expect(world.playerFeature.config.walkSpeed, 48.0);
      expect(world.playerFeature.config.runSpeed, 74.0);

      world.setMovementInput(MovementInput(direction: Vector2(1, 0)));
      world.update(0.25);
      final movedX = world.playerFeature.movementController.position.x;
      expect(movedX, greaterThan(258.0));
      expect(
        world.playerFeature.movementController.velocity.length,
        greaterThan(0),
      );

      world.stopMovement();
      expect(world.playerFeature.movementController.velocity.length, 0.0);
      expect(
        world.playerFeature.playerComponent.state,
        PlayerAnimationState.idle,
      );

      world.update(0.25);
      expect(world.playerFeature.movementController.position.x, equals(movedX));
    });

    test('facing-aware target selection prevents nearby neighbor hijack behind player', () {
      final world = GameWorld();
      world.initialize();

      final plot = world.farmPlotGrid.plots.first;
      final plotCenter = plot.hitbox.center;
      world.playerFeature.movementController.position.setValues(
        plotCenter.dx,
        plotCenter.dy,
      );
      world.playerFeature.syncPosition();

      world.setMovementInput(MovementInput(direction: Vector2(0, 1)));
      world.stopMovement();

      final mara = world.npcFeature.componentFor('npc_mayor_mara')!;
      mara.position.setValues(plotCenter.dx, plotCenter.dy - 24);

      final targets = world.nearbyInteractionPrompts();
      expect(targets.length, greaterThanOrEqualTo(2));
      expect(targets.first.kind, InteractionKind.farmPlot);

      final activePrompt = world.currentInteractionPrompt();
      expect(activePrompt?.kind, InteractionKind.farmPlot);

      final npcTarget = targets.firstWhere(
        (t) => t.kind == InteractionKind.npc,
      );
      world.selectInteractionTarget(npcTarget);
      expect(world.currentInteractionPrompt()?.kind, InteractionKind.npc);
    });

    test('sequential missions, bed sleep transition, and Hive save persist without restart skip', () async {
      final dir = Directory.systemTemp.createTempSync('mlt_final_update_');
      Hive.init(dir.path);

      try {
        final world = GameWorld();
        world.initialize();

        expect(world.gameTime.day, 1);
        expect(
          world.questFeature.stateFor('story_day_1').status,
          QuestStatus.active,
        );
        expect(
          world.currentObjectiveHint()!.label,
          contains('Day 1: A New Beginning'),
        );

        world.reportQuestProgress(ObjectiveType.talkToNpc, 'npc_mayor_mara');
        world.reportQuestProgress(ObjectiveType.feedAnimal, 'any');
        world.reportQuestProgress(ObjectiveType.sellItem, 'any');

        expect(
          world.questFeature.stateFor('story_day_1').status,
          QuestStatus.completed,
        );
        expect(
          world.questFeature.stateFor('story_day_2').status,
          QuestStatus.active,
        );
        expect(
          world.currentObjectiveHint()!.label,
          contains('Day 2: A Growing Farm'),
        );

        world.consumeEnergy(30);
        expect(world.energy, 70);

        final repo = LocalPlayerSaveRepository(hive: Hive);
        await repo.save(world.toPlayerSave(playerId: 'local_player'));
        world.sleepUntilMorning();
        await repo.save(world.toPlayerSave(playerId: 'local_player'));

        expect(world.gameTime.day, 2);
        expect(world.gameTime.secondsOfDay, 6 * 3600);
        expect(world.energy, 100);

        final loadedSave = await repo.load();
        expect(loadedSave, isNotNull);

        final reopened = GameWorld()
          ..initialize()
          ..applyPlayerSave(loadedSave!);
        expect(reopened.gameTime.day, 2);
        expect(reopened.gameTime.secondsOfDay, 6 * 3600);
        expect(
          reopened.questFeature.stateFor('story_day_1').status,
          QuestStatus.completed,
        );
        expect(
          reopened.questFeature.stateFor('story_day_2').status,
          QuestStatus.active,
        );
        expect(
          reopened.currentObjectiveHint()!.label,
          contains('Day 2: A Growing Farm'),
        );
      } finally {
        await Hive.close();
        if (dir.existsSync()) {
          dir.deleteSync(recursive: true);
        }
      }
    });

    test(
      'distinct menu and gameplay music tracks switch without overlap',
      () async {
        final menuFile = File('assets/audio/bgm_menu.wav');
        final gameFile = File('assets/audio/bgm_gameplay.wav');
        final clickFile = File('assets/audio/sfx_click.wav');

        expect(menuFile.existsSync(), isTrue);
        expect(gameFile.existsSync(), isTrue);
        expect(clickFile.existsSync(), isTrue);
        expect(menuFile.lengthSync(), isNot(equals(gameFile.lengthSync())));

        final audio = AudioManager.instance;
        await audio.playMusic(AudioManager.menuMusicTrack);
        expect(audio.currentMusicTrack, AudioManager.menuMusicTrack);
        expect(audio.isMusicPlaying, isTrue);

        await audio.playMusic(AudioManager.gameplayMusicTrack);
        expect(audio.currentMusicTrack, AudioManager.gameplayMusicTrack);
        expect(audio.isMusicPlaying, isTrue);

        await audio.playClick();
        await audio.stopMusic();
        expect(audio.isMusicPlaying, isFalse);
      },
    );
  });
}
