import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:my_little_town/app/app.dart';
import 'package:my_little_town/core/audio/audio_manager.dart';
import 'package:my_little_town/core/logging/logger.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/features/settings/settings_impl.dart';

/// Application entry point of My Little Town: Pixel Days.
///
/// Phase 1 responsibilities:
/// - initialize platform bindings and local persistence (Hive),
/// - resolve application services (logger, save repository),
/// - bootstrap the root widget with the local save repository wired in.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final Logger logger = ConsoleLogger();
  ServiceLocator.instance.registerSingleton<Logger>(logger);

  Hive.initFlutter();
  final LocalPlayerSaveRepository localSaveRepository =
      LocalPlayerSaveRepository();
  ServiceLocator.instance.registerSingleton<PlayerSaveRepository>(
    localSaveRepository,
  );

  final PersistedSettingsFeature settings = SettingsFeatureImpl();
  ServiceLocator.instance.registerSingleton<PersistedSettingsFeature>(settings);
  ServiceLocator.instance.registerSingleton<AudioManager>(
    AudioManager.instance,
  );

  runApp(MyLittleTownApp(localSaveRepository: localSaveRepository));
}
