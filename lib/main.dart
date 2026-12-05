import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:my_little_town/app/app.dart';
import 'package:my_little_town/core/audio/audio_manager.dart';
import 'package:my_little_town/core/logging/logger.dart';
import 'package:my_little_town/core/services/firebase_service.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/data/repositories/firebase_cloud_player_save_repository.dart';
import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/data/synchronization/save_synchronizer.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/settings/settings.dart';

/// Application entry point of My Little Town: Pixel Days.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);

  final Logger logger = ConsoleLogger();
  ServiceLocator.instance.registerSingleton<Logger>(logger);

  await Hive.initFlutter();

  final LocalPlayerSaveRepository localSaveRepository =
      LocalPlayerSaveRepository();
  ServiceLocator.instance.registerSingleton<PlayerSaveRepository>(
    localSaveRepository,
  );

  final FirebaseService firebaseService = FirebaseService.instance;
  ServiceLocator.instance.registerSingleton<FirebaseService>(firebaseService);
  final initResult = await firebaseService.initialize();
  if (initResult.success) {
    try {
      await firebaseService.signInAnonymously();
    } catch (_) {
      // Offline/unconfigured Firebase continues safely in local mode.
    }
  }

  final SaveSynchronizer synchronizer =
      (firebaseService.isInitialized && firebaseService.isSignedIn)
      ? FirebaseSaveSynchronizer(
          localRepository: localSaveRepository,
          cloudRepository: FirebaseCloudPlayerSaveRepository(),
        )
      : NoopSaveSynchronizer();
  ServiceLocator.instance.registerSingleton<SaveSynchronizer>(synchronizer);

  final PersistedSettingsFeature settings = SettingsFeatureImpl();
  await settings.load();
  ServiceLocator.instance.registerSingleton<PersistedSettingsFeature>(settings);

  final CharacterCustomizationFeatureImpl characterCustomization =
      CharacterCustomizationFeatureImpl();
  await characterCustomization.load();
  ServiceLocator.instance.registerSingleton<CharacterCustomizationFeature>(
    characterCustomization,
  );
  ServiceLocator.instance.registerSingleton<CharacterCustomizationFeatureImpl>(
    characterCustomization,
  );
  ServiceLocator.instance
      .registerSingleton<SynchronizedCharacterCustomizationFeature>(
        characterCustomization,
      );

  AudioManager.instance
    ..setMusicVolume(settings.musicVolume)
    ..setSfxVolume(settings.sfxVolume)
    ..setMuted(settings.isMuted);
  ServiceLocator.instance.registerSingleton<AudioManager>(
    AudioManager.instance,
  );

  runApp(MyLittleTownApp(localSaveRepository: localSaveRepository));
}
