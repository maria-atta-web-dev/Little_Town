import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'worker_data.dart';

/// Physical 2.5D worker character in the game world that walks cleanly around
/// obstacles to its assigned farm/animal/pond work post and performs tasks.
class WorkerComponent extends PositionComponent {
  WorkerComponent({required this.catalog, required this.worker})
    : super(
        position: Vector2(worker.positionX, worker.positionY),
        size: Vector2(20, 26),
        anchor: Anchor.center,
        priority: worker.positionY.toInt(),
      );

  final WorkerCatalogEntry catalog;
  HiredWorker worker;

  WorkerBehaviorState behaviorState = WorkerBehaviorState.idle;
  Vector2? _target;
  List<ui.Rect> _solids = const <ui.Rect>[];
  ui.Rect? _worldBounds;
  double _animTimer = 0.0;
  double _workBobTimer = 0.0;
  double _detourTimer = 0.0;
  final Vector2 _detourDir = Vector2.zero();
  bool _facingLeft = false;

  static const double _walkSpeed = 42.0;

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x36000000);
  static final ui.Paint _skinPaint = ui.Paint()
    ..color = const ui.Color(0xFFF3C6A5);
  static final ui.Paint _pantsPaint = ui.Paint()
    ..color = const ui.Color(0xFF3E4E5E);
  static final ui.Paint _paint = ui.Paint();
  static final ui.Paint _eyePaint = ui.Paint()
    ..color = const ui.Color(0xFF231F20);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;

  void setNavigationConstraints({
    required List<ui.Rect> solids,
    ui.Rect? worldBounds,
  }) {
    _solids = solids;
    _worldBounds = worldBounds;
  }

  void setTarget(Vector2? target) {
    _target = target?.clone();
    if (_target != null && !worker.isPaused) {
      behaviorState = WorkerBehaviorState.walking;
    }
  }

  void triggerWorkPulse() {
    if (worker.isPaused) return;
    behaviorState = WorkerBehaviorState.working;
    _workBobTimer = 0.9;
  }

  bool _collidesAt(double x, double y) {
    final body = ui.Rect.fromCenter(
      center: ui.Offset(x, y + 4),
      width: 14,
      height: 12,
    );
    for (final s in _solids) {
      if (body.overlaps(s)) return true;
    }
    return false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    priority = position.y.toInt();
    _animTimer += dt;

    if (worker.isPaused) {
      behaviorState = WorkerBehaviorState.paused;
      return;
    }

    if (_workBobTimer > 0) {
      _workBobTimer = (_workBobTimer - dt).clamp(0.0, 2.0);
      if (_workBobTimer == 0 && _target == null) {
        behaviorState = WorkerBehaviorState.idle;
      }
    }

    if (_target == null) return;

    final diff = _target! - position;
    if (diff.length <= 5.0) {
      _target = null;
      behaviorState = _workBobTimer > 0
          ? WorkerBehaviorState.working
          : WorkerBehaviorState.idle;
      return;
    }

    behaviorState = WorkerBehaviorState.walking;
    final dir = diff.clone()..normalize();
    if (dir.x.abs() > 0.1) {
      _facingLeft = dir.x < 0;
    }

    var moveDir = dir;
    if (_detourTimer > 0) {
      _detourTimer -= dt;
      moveDir = _detourDir;
    }

    final step = _walkSpeed * dt;
    final nextX = position.x + moveDir.x * step;
    final nextY = position.y + moveDir.y * step;

    if (!_collidesAt(nextX, nextY)) {
      position.setValues(nextX, nextY);
    } else {
      // Slide along unobstructed axis or pick perpendicular detour.
      if (!_collidesAt(nextX, position.y)) {
        position.x = nextX;
      } else if (!_collidesAt(position.x, nextY)) {
        position.y = nextY;
      } else {
        if (dir.y.abs() >= dir.x.abs()) {
          _detourDir.setValues(dir.x >= 0 ? 1.0 : -1.0, 0.0);
        } else {
          _detourDir.setValues(0.0, dir.y >= 0 ? 1.0 : -1.0);
        }
        _detourTimer = 0.5;
      }
    }

    if (_worldBounds != null) {
      position.x = position.x
          .clamp(_worldBounds!.left + 12, _worldBounds!.right - 12)
          .toDouble();
      position.y = position.y
          .clamp(_worldBounds!.top + 14, _worldBounds!.bottom - 14)
          .toDouble();
    }

    worker = worker.copyWith(positionX: position.x, positionY: position.y);
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    final walkBob = behaviorState == WorkerBehaviorState.walking
        ? sin(_animTimer * 10.0).abs() * 1.8
        : 0.0;
    final workTilt = behaviorState == WorkerBehaviorState.working
        ? sin(_animTimer * 12.0) * 1.4
        : 0.0;

    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(w * 0.5, h * 0.88),
        width: 14,
        height: 6,
      ),
      _shadowPaint,
    );

    canvas.save();
    canvas.translate(w * 0.5, h * 0.5 - walkBob + workTilt * 0.4);
    if (_facingLeft) {
      canvas.scale(-1, 1);
    }

    // Legs
    final stride = behaviorState == WorkerBehaviorState.walking
        ? sin(_animTimer * 10.0) * 2.2
        : 0.0;
    canvas.drawRect(
      ui.Rect.fromLTWH(-4.5, 4 + stride * 0.5, 3.5, 6),
      _pantsPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(1.0, 4 - stride * 0.5, 3.5, 6),
      _pantsPaint,
    );

    // Shirt / torso
    final torso = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-5.5, -3, 11, 8.5),
      const ui.Radius.circular(2.0),
    );
    _paint.color = catalog.shirtColor;
    canvas.drawRRect(torso, _paint);
    canvas.drawRRect(torso, _outlinePaint);

    // Head
    final head = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-4.5, -10.5, 9, 8),
      const ui.Radius.circular(3.0),
    );
    canvas.drawRRect(head, _skinPaint);
    canvas.drawRRect(head, _outlinePaint);

    // Eyes
    canvas.drawCircle(const ui.Offset(-1.6, -6.4), 1.0, _eyePaint);
    canvas.drawCircle(const ui.Offset(1.8, -6.4), 1.0, _eyePaint);

    // Hat
    _paint.color = catalog.hatColor;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(-6.0, -12.8, 12, 3.8),
        const ui.Radius.circular(1.5),
      ),
      _paint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(-4.2, -15.0, 8.4, 3.2),
        const ui.Radius.circular(1.5),
      ),
      _paint,
    );
    canvas.restore();

    if (worker.isPaused) {
      _paint.color = worker.pausedForUnpaidSalary
          ? const ui.Color(0xFFE53935)
          : const ui.Color(0xFFFFB74D);
      canvas.drawCircle(ui.Offset(w * 0.5, -2), 3.2, _paint);
    } else if (behaviorState == WorkerBehaviorState.working) {
      _paint.color = const ui.Color(0xFF8BC34A);
      canvas.drawCircle(ui.Offset(w * 0.5, -2), 2.8, _paint);
    }
  }
}
