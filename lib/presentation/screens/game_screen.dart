import 'package:flutter/material.dart';
import 'package:flame/game.dart';

import 'package:my_little_town/game/my_little_town_game.dart';

/// Phase 1 game screen hosting the Flame game.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final MyLittleTownGame _game = MyLittleTownGame();

  @override
  Widget build(BuildContext context) {
    return GameWidget(game: _game);
  }
}
