import 'package:flame/components.dart';

import '../rendering/world_renderer.dart';
import '../systems/game_time_system.dart';

/// Root world container of the game scene.
///
/// Phase 1 owns the world object itself; gameplay entities (farm, buildings,
/// characters) are added here in later phases.
class GameWorld extends World {
  GameWorld({GameTime? time}) : _time = time ?? const GameTime() {
    add(WorldRenderer(timeProvider: () => _time));
  }

  final GameTime _time;

  GameTime get gameTime => _time;
}
