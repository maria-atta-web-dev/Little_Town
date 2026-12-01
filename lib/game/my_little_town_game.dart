import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import 'world/game_world.dart';

/// Root Flame game for My Little Town: Pixel Days.
///
/// Phase 1 creates the minimal game instance: a [GameWorld] that owns the
/// world renderer, plus the default Flame camera. Gameplay subsystems are
/// attached in later phases.
class MyLittleTownGame extends FlameGame<World> {
  MyLittleTownGame({GameWorld? world}) : super(world: world ?? GameWorld());

  /// Loads the world and prepares the game loop.
  ///
  /// Phase 2 will initialize the world content and gameplay systems here.
  @override
  FutureOr<void> onLoad() async {
    // Phase 2: load world content, systems and initial player state.
  }
}
