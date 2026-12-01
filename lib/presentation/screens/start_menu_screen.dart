import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/core/constants/app_constants.dart';

/// Phase 1 start menu screen.
class StartMenuScreen extends StatelessWidget {
  const StartMenuScreen({super.key});

  void _startGame(BuildContext context) {
    Navigator.of(context).pushNamed(AppRouter.gameRoute);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EA),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              kAppName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              kAppTagline,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: () => _startGame(context),
              child: const Text('Start Game'),
            ),
          ],
        ),
      ),
    );
  }
}
