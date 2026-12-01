import 'package:flutter/material.dart';
import 'package:flame/game.dart';

import 'package:my_little_town/game/my_little_town_game.dart';
import 'package:my_little_town/game/world/game_world.dart';
import 'package:my_little_town/features/player/player_model.dart';

import 'widgets/game_hud.dart';

/// Phase 2 game screen hosting the Flame game with an overlaid HUD.
///
/// The Flame game renders the world and player. Flutter widgets on top
/// provide touch controls (joystick) and HUD information (currency, time,
/// energy, action buttons). Input from the HUD is routed to the game world's
/// player movement controller.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final MyLittleTownGame _game = MyLittleTownGame();

  int _coins = 0;
  int _energy = 100;

  void _onDirectionChanged(MovementInput input) {
    final world = _game.world as GameWorld;
    world.playerFeature.applyInput(input, 1 / 60);
  }

  void _onInteract() {
    // Interaction handled in a later phase.
  }

  void _onInventory() {
    // Planned for a later phase.
  }

  void _onSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings'),
        content: const Text('Settings screen coming in a later phase.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _onPause() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Paused'),
        content: const Text('Game is paused.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resume'),
          ),
        ],
      ),
    );
  }

  String _formatTimeOfDay(int secondsOfDay) {
    final hours = (secondsOfDay ~/ 3600) % 24;
    final minutes = (secondsOfDay ~/ 60) % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final world = _game.world as GameWorld;
    final timeOfDay = _formatTimeOfDay(world.gameTime.secondsOfDay);

    return Stack(
      children: [
        GameWidget(game: _game),
        GameHUD(
          coins: _coins,
          day: world.gameTime.day,
          timeOfDay: timeOfDay,
          energy: _energy,
          onDirectionChanged: _onDirectionChanged,
          onInteract: _onInteract,
          onInventory: _onInventory,
          onSettings: _onSettings,
          onPause: _onPause,
        ),
      ],
    );
  }
}
