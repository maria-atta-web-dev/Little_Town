import 'dart:ui' as ui;

import 'package:vector_math/vector_math.dart';

import 'player_model.dart';

/// Handles player movement logic: velocity calculation, diagonal
/// normalization, speed selection, and collision-aware movement requests.
class PlayerMovementController {
  PlayerMovementController({required this._config});

  final PlayerConfig _config;

  /// Current world position of the player.
  final Vector2 position = Vector2.zero();

  /// Current movement velocity (pixels per second).
  final Vector2 velocity = Vector2.zero();

  /// World boundary rectangle; null means unbounded.
  ui.Rect? worldBounds;

  /// Solid collision rectangles in world space.
  final List<ui.Rect> solids = <ui.Rect>[];

  static const double _accelTimeSeconds = 0.14;
  static const double _decelTimeSeconds = 0.12;

  /// Applies [input] movement for [dt] seconds, resolving collisions against
  /// [solids] and clamping to [worldBounds].
  void applyInput(MovementInput input, double dt) {
    final maxSpeed = input.isRunning ? _config.runSpeed : _config.walkSpeed;

    if (input.isMoving && input.direction != null) {
      final rawLen = input.direction!.length;
      final magnitude = rawLen.clamp(0.0, 1.0);
      final dir = input.direction!.clone()..normalize();
      final targetVelocity = dir..scale(maxSpeed * magnitude);
      final blend = dt <= 0 ? 1.0 : (dt / _accelTimeSeconds).clamp(0.0, 1.0);
      velocity.x += (targetVelocity.x - velocity.x) * blend;
      velocity.y += (targetVelocity.y - velocity.y) * blend;
    } else {
      velocity.setZero();
    }

    final movement = velocity.clone()..scale(dt);
    _attemptMove(movement);
  }

  /// Smoothly decelerates remaining player velocity when joystick is released.
  void decelerate(double dt) {
    if (velocity.length2 <= 1.0) {
      velocity.setZero();
      return;
    }
    final blend = dt <= 0 ? 1.0 : (dt / _decelTimeSeconds).clamp(0.0, 1.0);
    velocity.scale(1.0 - blend);
    if (velocity.length2 <= 4.0) {
      velocity.setZero();
      return;
    }
    final movement = velocity.clone()..scale(dt);
    _attemptMove(movement);
  }

  void _attemptMove(Vector2 movement) {
    final nextX = position.x + movement.x;
    final nextY = position.y + movement.y;

    final halfWidth = size.x / 2;
    final halfHeight = size.y / 2;

    // Try moving in X then Y separately for wall sliding.
    if (!_collidesAt(nextX, position.y, halfWidth, halfHeight)) {
      position.x = nextX;
    }
    if (!_collidesAt(position.x, nextY, halfWidth, halfHeight)) {
      position.y = nextY;
    }

    _clampToBounds(halfWidth, halfHeight);
  }

  bool _collidesAt(double x, double y, double hw, double hh) {
    final playerRect = ui.Rect.fromLTWH(x - hw, y - hh, size.x, size.y);

    for (final solid in solids) {
      if (playerRect.overlaps(solid)) {
        return true;
      }
    }
    return false;
  }

  void _clampToBounds(double hw, double hh) {
    if (worldBounds == null) {
      return;
    }
    final bounds = worldBounds!;
    position.x = position.x.clamp(bounds.left + hw, bounds.right - hw);
    position.y = position.y.clamp(bounds.top + hh, bounds.bottom - hh);
  }

  /// Sets the player's hitbox size.
  void setSize(double width, double height) {
    _size.setValues(width, height);
  }

  Vector2 get size => _size;

  final Vector2 _size = Vector2.all(16.0);

  /// Returns the player's current hitbox in world space.
  ui.Rect get hitbox {
    final hw = size.x / 2;
    final hh = size.y / 2;
    return ui.Rect.fromLTWH(position.x - hw, position.y - hh, size.x, size.y);
  }

  /// Checks whether [point] is within interaction range of the player.
  bool isWithinInteractionRange(Vector2 point) {
    return position.distanceTo(point) <= _config.interactionRange;
  }
}
