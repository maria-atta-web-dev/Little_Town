import 'dart:ui' as ui;

import 'package:flame/components.dart';

/// Camera controller contract for the game world.
abstract class CameraController {
  /// The underlying Flame camera component, if one has been created.
  CameraComponent? get camera;

  /// Makes the camera follow [target].
  void follow(PositionComponent target);

  /// Sets the world boundary rectangle that clamps the camera.
  void setWorldBounds(ui.Rect bounds);

  /// The current world bounds, if any.
  ui.Rect? get worldBounds;
}

/// Default camera controller backed by Flame's camera component.
///
/// The camera follows the assigned target with linear interpolation for
/// smooth movement and is clamped within world bounds so it never shows
/// empty space outside the playable area.
class DefaultCameraController implements CameraController {
  DefaultCameraController() : _camera = CameraComponent();

  final CameraComponent _camera;
  ui.Rect? _worldBounds;
  PositionComponent? _target;
  final double _followSpeed = 8.0;

  @override
  CameraComponent? get camera => _camera;

  @override
  void follow(PositionComponent target) {
    _target = target;
  }

  @override
  void setWorldBounds(ui.Rect bounds) {
    _worldBounds = bounds;
  }

  @override
  ui.Rect? get worldBounds => _worldBounds;

  /// Updates the camera position each frame, smoothly following the target
  /// and clamping to world bounds.
  void update(double dt) {
    if (_target == null) {
      return;
    }

    final target = _target!;
    final camera = _camera;
    final viewport = camera.viewport;
    final current = viewport.position;
    final targetPosition = Vector2(target.position.x, target.position.y);

    // Smoothly interpolate toward the target
    final lerped = current + (targetPosition - current) * _followSpeed * dt;
    viewport.position = lerped;

    // Clamp to world bounds
    if (_worldBounds != null) {
      final bounds = _worldBounds!;
      final size = viewport.size;
      final halfWidth = size.x / 2;
      final halfHeight = size.y / 2;
      viewport.position = Vector2(
        viewport.position.x.clamp(
          bounds.left + halfWidth,
          bounds.right - halfWidth,
        ),
        viewport.position.y.clamp(
          bounds.top + halfHeight,
          bounds.bottom - halfHeight,
        ),
      );
    }
  }
}
