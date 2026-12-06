import 'dart:ui' as ui;

import 'package:flame/components.dart';

import '../../features/seasons/seasons.dart';
import '../../features/weather/weather.dart';
import '../systems/game_time_system.dart';

/// Top-down pixel meadow renderer with cached static terrain picture and
/// dynamic day/night/weather atmospheric overlay.
class WorldRenderer extends Component {
  WorldRenderer({
    required this.timeProvider,
    this.weatherProvider,
    this.seasonProvider,
    this.worldWidth = 1000,
    this.worldHeight = 820,
  }) : super(priority: -100);

  final GameTime Function() timeProvider;
  final WeatherType Function()? weatherProvider;
  final SeasonType Function()? seasonProvider;
  final double worldWidth;
  final double worldHeight;

  ui.Picture? _cachedTerrain;
  double _weatherTimer = 0.0;
  static final ui.Paint _tintPaint = ui.Paint();
  static final ui.Paint _rainPaint = ui.Paint()
    ..color = const ui.Color(0x55D4ECFF)
    ..strokeWidth = 1.2
    ..strokeCap = ui.StrokeCap.round;

  ui.Picture _buildTerrainPicture() {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint();

    paint.color = const ui.Color(0xFF72A74A);
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, worldWidth, worldHeight), paint);

    const tile = 32.0;
    final altPaint = ui.Paint()..color = const ui.Color(0xFF6AA042);
    final sunnyPaint = ui.Paint()..color = const ui.Color(0xFF7CB253);
    final meadowGlowPaint = ui.Paint()..color = const ui.Color(0x30CBE68F);
    final tuftPaint = ui.Paint()
      ..color = const ui.Color(0xFF538330)
      ..strokeWidth = 1.4
      ..strokeCap = ui.StrokeCap.round;
    final pebblePaint = ui.Paint()..color = const ui.Color(0xFF98BE7C);
    final petalWhitePaint = ui.Paint()..color = const ui.Color(0xFFFDF8E7);
    final petalGoldPaint = ui.Paint()..color = const ui.Color(0xFFFFD54F);
    final petalLavenderPaint = ui.Paint()..color = const ui.Color(0xFFD1B3FF);

    for (double y = 0; y < worldHeight; y += tile) {
      final row = y ~/ tile;
      for (double x = 0; x < worldWidth; x += tile) {
        final col = x ~/ tile;
        final seed = (row * 37 + col * 19) % 23;
        if (seed < 7) {
          canvas.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromLTWH(x + 1, y + 1, tile - 2, tile - 2),
              const ui.Radius.circular(10),
            ),
            altPaint,
          );
        } else if (seed == 11 || seed == 17) {
          canvas.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromLTWH(x + 2, y + 2, tile - 4, tile - 4),
              const ui.Radius.circular(10),
            ),
            sunnyPaint,
          );
        }

        if (seed == 3 || seed == 8 || seed == 14) {
          final bx = x + 8 + (seed % 4) * 4;
          final by = y + 22 - (seed % 3) * 3;
          canvas.drawLine(
            ui.Offset(bx, by),
            ui.Offset(bx - 2, by - 5),
            tuftPaint,
          );
          canvas.drawLine(
            ui.Offset(bx, by),
            ui.Offset(bx + 2, by - 4),
            tuftPaint,
          );
        } else if (seed == 9 || seed == 19) {
          canvas.drawCircle(ui.Offset(x + 16, y + 14), 1.6, pebblePaint);
          canvas.drawCircle(ui.Offset(x + 21, y + 17), 1.1, pebblePaint);
        } else if (seed == 5 || seed == 16) {
          final fx = x + 10 + (seed % 3) * 4;
          final fy = y + 12 + (seed % 2) * 6;
          final p = seed == 5 ? petalWhitePaint : petalGoldPaint;
          canvas.drawCircle(ui.Offset(fx, fy), 2.1, p);
          canvas.drawCircle(ui.Offset(fx + 3, fy + 2), 1.6, petalLavenderPaint);
        }
      }
    }

    canvas.drawOval(
      const ui.Rect.fromLTWH(520, 225, 290, 190),
      meadowGlowPaint,
    );

    paint.style = ui.PaintingStyle.fill;
    paint.color = const ui.Color(0x165D4037);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(44, 466, 282, 194),
        const ui.Radius.circular(10),
      ),
      paint,
    );

    paint.color = const ui.Color(0xFF426B27);
    paint.style = ui.PaintingStyle.stroke;
    paint.strokeWidth = 6.0;
    canvas.drawRect(
      ui.Rect.fromLTWH(3, 3, worldWidth - 6, worldHeight - 6),
      paint,
    );
    paint.color = const ui.Color(0xFF83B959);
    paint.strokeWidth = 1.5;
    canvas.drawRect(
      ui.Rect.fromLTWH(7, 7, worldWidth - 14, worldHeight - 14),
      paint,
    );

    return recorder.endRecording();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final weather = weatherProvider?.call() ?? WeatherType.sunny;
    if (weather == WeatherType.rainy || weather == WeatherType.stormy) {
      _weatherTimer = (_weatherTimer + dt) % 100.0;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    _cachedTerrain ??= _buildTerrainPicture();
    canvas.drawPicture(_cachedTerrain!);

    final weather = weatherProvider?.call() ?? WeatherType.sunny;
    final season = seasonProvider?.call() ?? SeasonType.spring;
    final seasonTint = switch (season) {
      SeasonType.spring => const ui.Color(0x00000000),
      SeasonType.summer => const ui.Color(0x14FFD54F),
      SeasonType.autumn => const ui.Color(0x1ED87A2C),
      SeasonType.winter => const ui.Color(0x22CFE8FF),
    };
    if (seasonTint.a > 0) {
      _tintPaint.color = seasonTint;
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, worldWidth, worldHeight),
        _tintPaint,
      );
    }
    final overlay = _atmosphericTint(timeProvider(), weather);
    if (overlay.a > 0) {
      _tintPaint.color = overlay;
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, worldWidth, worldHeight),
        _tintPaint,
      );
    }

    if (weather == WeatherType.rainy || weather == WeatherType.stormy) {
      final fall = (_weatherTimer * 260) % 96.0;
      final sway = (_weatherTimer * 40) % 96.0;
      final len = weather == WeatherType.stormy ? 11.0 : 8.0;
      for (double baseY = -96; baseY < worldHeight + 96; baseY += 96.0) {
        for (double baseX = -48; baseX < worldWidth + 48; baseX += 110.0) {
          final x = baseX + sway;
          final y = baseY + fall;
          canvas.drawLine(
            ui.Offset(x, y),
            ui.Offset(x - 3.5, y + len),
            _rainPaint,
          );
        }
      }
    }
  }

  ui.Color _atmosphericTint(GameTime time, WeatherType weather) {
    final seconds = time.secondsOfDay;
    const sunriseStart = 4 * 3600;
    const dayStart = 6 * 3600;
    const sunsetStart = 18 * 3600;
    const nightStart = 20 * 3600;

    ui.Color baseTint = const ui.Color(0x00000000);
    if (seconds >= sunsetStart && seconds < nightStart) {
      final t = (seconds - sunsetStart) / (nightStart - sunsetStart);
      baseTint = ui.Color.fromARGB((t * 65).round().clamp(0, 85), 255, 140, 80);
    } else if (seconds >= nightStart || seconds < sunriseStart) {
      baseTint = const ui.Color(0x4E141B33);
    } else if (seconds >= sunriseStart && seconds < dayStart) {
      final t = 1.0 - (seconds - sunriseStart) / (dayStart - sunriseStart);
      baseTint = ui.Color.fromARGB(
        (t * 55).round().clamp(0, 65),
        255,
        179,
        128,
      );
    }

    if (weather == WeatherType.rainy) {
      return baseTint.a > 0 ? baseTint : const ui.Color(0x2837474F);
    }
    if (weather == WeatherType.stormy) {
      return baseTint.a > 0 ? baseTint : const ui.Color(0x40263238);
    }
    return baseTint;
  }
}
