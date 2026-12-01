import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../systems/game_time_system.dart';

/// Phase 1 world renderer.
///
/// Draws the sky background for the current game time. Later phases extend
/// this component with parallax layers, tiles and atmospheric effects while
/// keeping gameplay decoupled from rendering details.
class WorldRenderer extends Component {
  WorldRenderer({required this.timeProvider});

  final GameTime Function() timeProvider;

  @override
  void render(ui.Canvas canvas) {
    final GameTime time = timeProvider();

    final bool isNight = time.isNight;
    final ui.Color skyColor = isNight
        ? const ui.Color(0xFF141B33)
        : const ui.Color(0xFF8FCDE8);

    final Game? game = findGame();
    final double width = game == null ? 800 : game.canvasSize.x;
    final double height = game == null ? 600 : game.canvasSize.y;

    final ui.Paint paint = ui.Paint()..color = skyColor;
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, width, height), paint);
  }
}
