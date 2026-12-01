import 'dart:ui' as ui;

import 'package:flame/components.dart';

import '../systems/game_time_system.dart';

/// World renderer for My Little Town: Pixel Days.
///
/// Draws the ground and sky background for the current game time. The sky
/// color transitions smoothly between day, evening, and night based on the
/// in-game clock. Later phases extend this with parallax layers, tiles and
/// atmospheric effects while keeping gameplay decoupled from rendering
/// details.
class WorldRenderer extends Component {
  WorldRenderer({required this.timeProvider});

  final GameTime Function() timeProvider;

  @override
  void render(ui.Canvas canvas) {
    final GameTime time = timeProvider();

    final game = findGame();
    final double width = game?.canvasSize.x ?? 800;
    final double height = game?.canvasSize.y ?? 600;

    // Draw ground
    final groundPaint = ui.Paint()..color = const ui.Color(0xFF6B8E23);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, height * 0.85, width, height * 0.15),
      groundPaint,
    );

    // Draw sky with day/night gradient
    final skyColor = _skyColorForTime(time);
    final skyPaint = ui.Paint()..color = skyColor;
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, width, height * 0.85), skyPaint);
  }

  ui.Color _skyColorForTime(GameTime time) {
    final seconds = time.secondsOfDay;
    final dayStart = 6 * 60 * 60;
    final sunsetStart = 18 * 60 * 60;
    final nightStart = 20 * 60 * 60;
    final sunriseStart = 4 * 60 * 60;

    final ui.Color dayColor = const ui.Color(0xFF8FCDE8);
    final ui.Color eveningColor = const ui.Color(0xFFFF9966);
    final ui.Color nightColor = const ui.Color(0xFF141B33);
    final ui.Color dawnColor = const ui.Color(0xFFFFB380);

    if (seconds >= dayStart && seconds < sunsetStart) {
      return dayColor;
    }
    if (seconds >= sunsetStart && seconds < nightStart) {
      final t = (seconds - sunsetStart) / (nightStart - sunsetStart);
      return _lerpColor(eveningColor, nightColor, t);
    }
    if (seconds >= nightStart || seconds < sunriseStart) {
      return nightColor;
    }
    final t = (seconds - sunriseStart) / (dayStart - sunriseStart);
    return _lerpColor(dawnColor, dayColor, t);
  }

  ui.Color _lerpColor(ui.Color a, ui.Color b, double t) {
    t = t.clamp(0.0, 1.0);
    return ui.Color.fromARGB(
      ((a.a * 255).round() + ((b.a * 255).round() - (a.a * 255).round()) * t)
          .round()
          .clamp(0, 255),
      ((a.r * 255).round() + ((b.r * 255).round() - (a.r * 255).round()) * t)
          .round()
          .clamp(0, 255),
      ((a.g * 255).round() + ((b.g * 255).round() - (a.g * 255).round()) * t)
          .round()
          .clamp(0, 255),
      ((a.b * 255).round() + ((b.b * 255).round() - (a.b * 255).round()) * t)
          .round()
          .clamp(0, 255),
    );
  }
}
