import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/core/audio/audio_manager.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/cloud_player_save_repository.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/data/synchronization/save_synchronizer.dart';

class _InMemoryLocalRepo implements PlayerSaveRepository {
  PlayerSave? _save;

  @override
  Future<void> delete() async => _save = null;

  @override
  Future<PlayerSave?> load() async => _save;

  @override
  Future<PlayerSave> loadOrCreate() async =>
      _save ?? PlayerSave.initial('local_player');

  @override
  Future<void> save(PlayerSave save) async => _save = save;
}

class _InMemoryCloudRepo implements CloudPlayerSaveRepository {
  PlayerSave? _cloud;

  @override
  Future<void> delete() async => _cloud = null;

  @override
  Future<PlayerSave?> download() async => _cloud;

  @override
  Future<void> upload(PlayerSave save) async => _cloud = save;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioManager & bundled WAV assets', () {
    test('bundled cozy BGM and SFX WAV files exist and playback controls work safely', () async {
      final expectedFiles = <String>[
        'assets/audio/bgm_menu.wav',
        'assets/audio/bgm_gameplay.wav',
        'assets/audio/sfx_click.wav',
        'assets/audio/sfx_hoe.wav',
        'assets/audio/sfx_water.wav',
        'assets/audio/sfx_harvest.wav',
        'assets/audio/sfx_coin.wav',
        'assets/audio/sfx_cook.wav',
        'assets/audio/sfx_wash.wav',
        'assets/audio/sfx_sleep.wav',
        'assets/audio/sfx_animal.wav',
      ];
      for (final path in expectedFiles) {
        expect(File(path).existsSync(), isTrue);
        expect(File(path).lengthSync(), greaterThan(1000));
      }

      final audio = AudioManager.instance;
      expect(audio.hasAudioAssets, isTrue);

      audio.setMusicVolume(0.5);
      audio.setSfxVolume(0.6);
      audio.setMuted(false);
      await audio.playMusic('bgm_cozy_town');
      expect(audio.isMusicPlaying, isTrue);

      await audio.pauseMusic();
      expect(audio.isMusicPlaying, isFalse);

      await audio.resumeMusic();
      expect(audio.isMusicPlaying, isTrue);

      await audio.playSfx('harvest');
      audio.setMuted(true);
      expect(audio.effectiveMusicVolume, 0.0);
      expect(audio.effectiveSfxVolume, 0.0);

      await audio.stopMusic();
      expect(audio.isMusicPlaying, isFalse);
      audio.setMuted(false);
    });
  });

  group(
    'Full save serialization & FirebaseSaveSynchronizer conflict safety',
    () {
      test(
        'newer local save with full routine/orchard fields wins cloud upload',
        () async {
          final localRepo = _InMemoryLocalRepo();
          final cloudRepo = _InMemoryCloudRepo();
          final sync = FirebaseSaveSynchronizer(
            localRepository: localRepo,
            cloudRepository: cloudRepo,
          );

          final olderCloud = PlayerSave(
            playerId: 'u1',
            lastSavedAt: DateTime.utc(2026, 12, 1, 8),
            coins: 50,
            hunger: 40,
            hygiene: 50,
          );
          await cloudRepo.upload(olderCloud);

          final newerLocal = PlayerSave(
            playerId: 'u1',
            lastSavedAt: DateTime.utc(2026, 12, 6, 12),
            coins: 350,
            bankCoins: 900,
            hunger: 88,
            hygiene: 95,
            orchardTrees: const [
              {'id': 'orchard_0', 'species': 'apple', 'stageName': 'fruiting'},
            ],
            feedingStationCharges: const {'chicken_coop_feeder': 4},
          );

          final result = await sync.synchronize(newerLocal);
          expect(result.success, isTrue);
          expect(result.localWins, isTrue);
          expect(result.cloudWins, isFalse);

          final uploaded = await cloudRepo.download();
          expect(uploaded, isNotNull);
          expect(uploaded!.coins, 350);
          expect(uploaded.bankCoins, 900);
          expect(uploaded.hunger, 88);
          expect(uploaded.hygiene, 95);
          expect(uploaded.orchardTrees.length, 1);
          expect(uploaded.feedingStationCharges['chicken_coop_feeder'], 4);
        },
      );
    },
  );
}
