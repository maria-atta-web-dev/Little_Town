import 'dart:ui' as ui;

import 'package:flame/components.dart';

/// Camera controller contract for the game world.
abstract class CameraController {
  CameraComponent? get camera;
  void follow(PositionComponent target);
  void setWorldBounds(ui.Rect bounds);
  ui.Rect? get worldBounds;
}

/// Default camera controller backed by Flame's mounted [CameraComponent].
///
/// Updates [CameraComponent.viewfinder] position smoothly with exponential
/// interpolation and clamps within world bounds accounting for active zoom.
class DefaultCameraController implements CameraController {
  DefaultCameraController({this._camera});

  CameraComponent? _camera;
  ui.Rect? _worldBounds;
  PositionComponent? _target;
  final double _followSpeed = 8.0;

  @override
  CameraComponent? get camera => _camera;

  /// Attaches the Flame game's active [CameraComponent].
  void attach(CameraComponent camera) {
    _camera = camera;
    _camera!.viewfinder.anchor = Anchor.center;
    updateResponsiveZoom();
    snapToTarget();
  }

  /// Adjusts camera zoom cleanly for mobile screen sizes (e.g. 360x820 dp).
  void updateResponsiveZoom() {
    final cam = _camera;
    if (cam == null) return;
    final viewSize = cam.viewport.size;
    if (viewSize.x <= 0 || viewSize.y <= 0) return;
    final minDim = viewSize.x < viewSize.y ? viewSize.x : viewSize.y;
    cam.viewfinder.zoom = (minDim / 230.0).clamp(1.2, 2.2);
  }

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

  /// Immediately centers the camera on the target without interpolation.
  void snapToTarget() {
    final cam = _camera;
    final target = _target;
    if (cam == null || target == null) return;
    cam.viewfinder.position = _clampPosition(
      target.position.x,
      target.position.y,
      cam,
    );
  }

  /// Returns the currently visible world rectangle (or mobile fallback when headless).
  ui.Rect visibleWorldRect(Vector2 fallbackCenter) {
    final cam = _camera;
    if (cam == null || cam.viewport.size.x <= 0 || cam.viewport.size.y <= 0) {
      return ui.Rect.fromCenter(
        center: ui.Offset(fallbackCenter.x, fallbackCenter.y),
        width: 220,
        height: 420,
      );
    }
    final zoom = cam.viewfinder.zoom > 0 ? cam.viewfinder.zoom : 1.0;
    final halfW = (cam.viewport.size.x / 2) / zoom;
    final halfH = (cam.viewport.size.y / 2) / zoom;
    final c = cam.viewfinder.position;
    return ui.Rect.fromCenter(
      center: ui.Offset(c.x, c.y),
      width: halfW * 2,
      height: halfH * 2,
    );
  }

  /// Updates the camera viewfinder position each frame.
  void update(double dt) {
    final cam = _camera;
    final target = _target;
    if (cam == null || target == null) {
      return;
    }

    final current = cam.viewfinder.position;
    final factor = (_followSpeed * dt).clamp(0.0, 1.0);
    final nextX = current.x + (target.position.x - current.x) * factor;
    final nextY = current.y + (target.position.y - current.y) * factor;
    cam.viewfinder.position = _clampPosition(nextX, nextY, cam);
  }

  Vector2 _clampPosition(double x, double y, CameraComponent cam) {
    if (_worldBounds == null) {
      return Vector2(x, y);
    }
    final bounds = _worldBounds!;
    final viewSize = cam.viewport.size;
    final zoom = cam.viewfinder.zoom > 0 ? cam.viewfinder.zoom : 1.0;
    final halfW = (viewSize.x / 2) / zoom;
    final halfH = (viewSize.y / 2) / zoom;

    final clampedX = bounds.width <= halfW * 2
        ? bounds.center.dx
        : x.clamp(bounds.left + halfW, bounds.right - halfW);
    final clampedY = bounds.height <= halfH * 2
        ? bounds.center.dy
        : y.clamp(bounds.top + halfH, bounds.bottom - halfH);

    return Vector2(clampedX, clampedY);
  }
}
