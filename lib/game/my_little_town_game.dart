import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import 'world/game_world.dart';

/// Root Flame game for My Little Town: Pixel Days.
class MyLittleTownGame extends FlameGame<World> {
  MyLittleTownGame({GameWorld? world}) : super(world: world ?? GameWorld());

  @override
  FutureOr<void> onLoad() async {
    await super.onLoad();
    final gameWorld = super.world as GameWorld;
    gameWorld.initialize();
    gameWorld.cameraController.attach(camera);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    final gameWorld = super.world as GameWorld;
    gameWorld.cameraController.updateResponsiveZoom();
  }
}
