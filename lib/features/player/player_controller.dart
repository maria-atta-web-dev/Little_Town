import 'dart:ui' as ui;

import 'package:vector_math/vector_math.dart';

import 'player_model.dart';

/// Handles player movement logic: velocity calculation, diagonal
/// normalization, speed selection, and collision-aware movement requests.
class PlayerMovementController {
  PlayerMovementController({required PlayerConfig config}) : _config = config;

  final PlayerConfig _config;

  /// Current world position of the player.
  final Vector2 position = Vector2.zero();

  /// Current movement velocity (pixels per second).
  final Vector2 velocity = Vector2.zero();

  /// World boundary rectangle; null means unbounded.
  ui.Rect? worldBounds;

  /// Solid collision rectangles in world space.
  final List<ui.Rect> solids = <ui.Rect>[];

  /// Applies [input] movement for [dt] seconds, resolving collisions against
  /// [solids] and clamping to [worldBounds].
  void applyInput(MovementInput input, double dt) {
    final speed = input.isRunning ? _config.runSpeed : _config.walkSpeed;

    if (input.isMoving && input.direction != null) {
      final dir = input.direction!.clone()..normalize();
      velocity.setFrom(dir);
      velocity.scale(speed);
    } else {
      velocity.setZero();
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
