import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_config.dart';
import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/presentation/screens/game_screen.dart';
import 'package:my_little_town/presentation/screens/splash_screen.dart';
import 'package:my_little_town/presentation/screens/start_menu_screen.dart';

/// Root widget of My Little Town: Pixel Days.
///
/// Phase 1 wires the local save repository into the application shell and
/// starts at the splash screen, which boots local persistence and then shows
/// the start menu.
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
        AppRouter.gameRoute: (_) => const GameScreen(),
      },
      home: SplashScreen(localSaveRepository: localSaveRepository),
    );
  }
}
