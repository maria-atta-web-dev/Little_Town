import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_config.dart';
import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/presentation/screens/character_customization_screen.dart';
import 'package:my_little_town/presentation/screens/game_screen.dart';
import 'package:my_little_town/presentation/screens/onboarding_screen.dart';
import 'package:my_little_town/presentation/screens/splash_screen.dart';
import 'package:my_little_town/presentation/screens/start_menu_screen.dart';

/// Root widget of My Little Town: Pixel Days.
class MyLittleTownApp extends StatelessWidget {
  const MyLittleTownApp({super.key, required this.localSaveRepository});

  final PlayerSaveRepository localSaveRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: kDebugMode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routes: <String, WidgetBuilder>{
        AppRouter.startMenuRoute: (_) => const StartMenuScreen(),
        AppRouter.gameRoute: (ctx) {
          final args = ModalRoute.of(ctx)?.settings.arguments;
          final loadSave = args is Map && args['loadExistingSave'] == true;
          return GameScreen(loadExistingSave: loadSave);
        },
        AppRouter.characterCustomizationRoute: (ctx) {
          final args = ModalRoute.of(ctx)?.settings.arguments;
          final startGameOnSave =
              args is Map && args['startGameOnSave'] == true;
          return CharacterCustomizationScreen(startGameOnSave: startGameOnSave);
        },
        AppRouter.onboardingRoute: (_) => const OnboardingScreen(),
      },
      onUnknownRoute: (_) =>
          MaterialPageRoute<void>(builder: (_) => const StartMenuScreen()),
      home: SplashScreen(localSaveRepository: localSaveRepository),
    );
  }
}
