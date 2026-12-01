import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import 'world/game_world.dart';

/// Root Flame game for My Little Town: Pixel Days.
///
/// Phase 2 initializes the world with the player character, farm environment,
/// camera, and time system. The game loop updates all world entities each
/// frame.
class MyLittleTownGame extends FlameGame<World> {
  MyLittleTownGame({GameWorld? world}) : super(world: world ?? GameWorld());

  /// Loads the world and prepares the game loop.
  ///
  /// Initializes the GameWorld content: camera bounds, environment objects,
  /// farm plots, player position, and camera follow target.
  @override
  FutureOr<void> onLoad() async {
    final world = super.world as GameWorld;
    world.initialize();
  }
}
