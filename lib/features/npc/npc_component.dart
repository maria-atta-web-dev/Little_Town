import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'npc_data.dart';

/// Procedurally drawn 2.5D NPC character component with collision avoidance,
/// assigned area clamping, conversation facing, and cached paint instances.
class NPCComponent extends PositionComponent {
  NPCComponent({
    required this.npcData,
    this.walkSpeed = 52.0,
    this.pixelSize = 4.0,
  }) : super(size: Vector2(24, 28), anchor: Anchor.center);

  final NPCData npcData;
  final double walkSpeed;
  final double pixelSize;

  NPCAnimationState _state = NPCAnimationState.idle;
  NPCDirection _direction = NPCDirection.down;

  double _animationTimer = 0.0;
  double _blinkTimer = 0.0;
  Vector2? _target;
  final Vector2 _velocity = Vector2.zero();
  final Vector2 _tempDiff = Vector2.zero();
  double _talkTimer = 0.0;
  double _socialTimer = 0.0;
  double _socialCooldown = 0.0;
  bool _inConversation = false;
  double _stuckTimer = 0.0;
  double _detourTimer = 0.0;
  final Vector2 _detourDir = Vector2.zero();
  List<ui.Rect> _solids = const <ui.Rect>[];
  ui.Rect? _worldBounds;
  String _currentActivity = 'idle';

  static final ui.Paint _fillPaint = ui.Paint();
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;
  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x44000000);
  static final ui.Paint _pantsPaint = ui.Paint()
    ..color = const ui.Color(0xFF2B3A5A);
  static final ui.Paint _bootPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _eyePaint = ui.Paint()
    ..color = const ui.Color(0xFF1A1A1A);
  static final ui.Paint _highlightPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF);
  static final ui.Paint _blushPaint = ui.Paint()
    ..color = const ui.Color(0x44E57373);
  static final ui.Paint _bubblePaint = ui.Paint()
    ..color = const ui.Color(0xFFFFF59D);

  NPCAnimationState get state => _state;
  NPCDirection get direction => _direction;
  String get id => npcData.id;
  String get name => npcData.name;
  Vector2? get currentTarget => _target;
  String get currentActivity => _currentActivity;
  bool get isSocializing => _socialTimer > 0;
  bool get canStartSocialChat =>
      !_inConversation &&
      _socialTimer <= 0 &&
      _socialCooldown <= 0 &&
      _currentActivity != 'sleeping' &&
      _currentActivity != 'fishing';

  void setCurrentActivity(String activity) {
    _currentActivity = activity;
  }

  /// Briefly pauses and animates a friendly chat with a passing villager.
  void startSocialChat(Vector2 partnerPosition, {double duration = 2.6}) {
    if (!canStartSocialChat) return;
    faceToward(partnerPosition);
    _socialTimer = duration;
    _socialCooldown = 28.0;
    _state = NPCAnimationState.talking;
    _talkTimer = 0.0;
    _velocity.setZero();
  }

  ui.Rect get hitbox {
    final hw = size.x / 2;
    final hh = size.y / 2;
    return ui.Rect.fromLTWH(position.x - hw, position.y - hh, size.x, size.y);
  }

  /// Updates solid obstacles and world bounds used to steer cleanly around
  /// buildings, fences, water, and crop plots.
  void setNavigationConstraints({
    required List<ui.Rect> solids,
    ui.Rect? worldBounds,
  }) {
    _solids = solids;
    _worldBounds = worldBounds;
  }

  /// Sets movement target and starts walking if not already heading there.
  void setTarget(Vector2 target) {
    final clamped = _clampToAssignedArea(target);
    if (_target != null && (_target! - clamped).length < 1.0) {
      return;
    }
    _target = clamped;
    _stuckTimer = 0.0;
    _detourTimer = 0.0;
    if (!_inConversation && _state != NPCAnimationState.talking) {
      _state = NPCAnimationState.walking;
    }
  }

  /// Stops movement and returns to idle.
  void stop() {
    _target = null;
    _detourTimer = 0.0;
    _state = NPCAnimationState.idle;
    _velocity.setZero();
  }

  /// Begins the talk animation and pauses walking during active dialogue.
  void talk() {
    _inConversation = true;
    _state = NPCAnimationState.talking;
    _talkTimer = 0.0;
    _velocity.setZero();
  }

  /// Ends active conversation mode so the NPC can resume its schedule.
  void endConversation() {
    _inConversation = false;
    if (_state == NPCAnimationState.talking) {
      _state = NPCAnimationState.idle;
    }
  }

  /// Turns the NPC to face [targetPoint] (e.g. the approaching player).
  void faceToward(Vector2 targetPoint) {
    final diff = targetPoint - position;
    if (diff.length2 > 1.0) {
      _direction = _directionFromVector(diff);
    }
  }

  Vector2 _clampToAssignedArea(Vector2 point) {
    var x = point.x;
    var y = point.y;
    final area = npcData.assignedArea;
    if (area != null) {
      x = x.clamp(area.left, area.right).toDouble();
      y = y.clamp(area.top, area.bottom).toDouble();
    }
    if (_worldBounds != null) {
      x = x.clamp(_worldBounds!.left + 12, _worldBounds!.right - 12).toDouble();
      y = y.clamp(_worldBounds!.top + 14, _worldBounds!.bottom - 14).toDouble();
    }
    return Vector2(x, y);
  }

  bool _collidesAt(double x, double y) => _blockingSolidAt(x, y) != null;

  /// Returns whether [point] is unobstructed by solid obstacles.
  bool isWalkablePoint(Vector2 point) {
    final clamped = _clampToAssignedArea(point);
    if ((clamped - point).length > 1.0) {
      return false;
    }
    return !_collidesAt(clamped.x, clamped.y);
  }

  ui.Rect? _blockingSolidAt(double x, double y) {
    final bodyRect = ui.Rect.fromCenter(
      center: ui.Offset(x, y + 3),
      width: 16,
      height: 14,
    );
    for (final solid in _solids) {
      if (bodyRect.overlaps(solid)) {
        return solid;
      }
    }
    return null;
  }

  void _chooseDetour(ui.Rect blocker, Vector2 toTarget) {
    final area = npcData.assignedArea;
    final leftClear = blocker.left - 10.0;
    final rightClear = blocker.right + 10.0;
    final topClear = blocker.top - 10.0;
    final bottomClear = blocker.bottom + 10.0;

    if (toTarget.y.abs() >= toTarget.x.abs() * 0.45) {
      final canLeft = area == null || leftClear >= area.left;
      final canRight = area == null || rightClear <= area.right;
      final leftCost =
          (position.x - leftClear).abs() + (_target!.x - leftClear).abs();
      final rightCost =
          (rightClear - position.x).abs() + (_target!.x - rightClear).abs();
      final goRight = canRight && (!canLeft || rightCost <= leftCost);
      _detourDir.setValues(goRight ? 1.0 : -1.0, 0.0);
    } else {
      final canTop = area == null || topClear >= area.top;
      final canBottom = area == null || bottomClear <= area.bottom;
      final topCost =
          (position.y - topClear).abs() + (_target!.y - topClear).abs();
      final bottomCost =
          (bottomClear - position.y).abs() + (_target!.y - bottomClear).abs();
      final goDown = canBottom && (!canTop || bottomCost <= topCost);
      _detourDir.setValues(0.0, goDown ? 1.0 : -1.0);
    }
    _detourTimer = 0.65;
  }

  @override
  void update(double dt) {
    super.update(dt);
    priority = position.y.toInt();
    _blinkTimer += dt;
    if (_socialCooldown > 0) {
      _socialCooldown = max(0.0, _socialCooldown - dt);
    }

    if (_inConversation) {
      _state = NPCAnimationState.talking;
      _velocity.setZero();
      return;
    }

    if (_socialTimer > 0) {
      _socialTimer = max(0.0, _socialTimer - dt);
      _state = NPCAnimationState.talking;
      _velocity.setZero();
      if (_socialTimer == 0.0) {
        _state = _target != null
            ? NPCAnimationState.walking
            : NPCAnimationState.idle;
      }
      return;
    }

    if (_state == NPCAnimationState.talking) {
      _talkTimer += dt;
      if (_talkTimer >= 0.8) {
        _state = NPCAnimationState.idle;
        _talkTimer = 0.0;
      }
      _animationTimer = 0.0;
      return;
    }

    if (_target != null) {
      _tempDiff
        ..setFrom(_target!)
        ..sub(position);
      final distance = _tempDiff.length;
      if (distance > 4.0) {
        final dir = _tempDiff.clone()..normalize();
        var moved = false;

        if (_detourTimer > 0) {
          _detourTimer = max(0.0, _detourTimer - dt);
          _velocity
            ..setFrom(_detourDir)
            ..scale(walkSpeed);
          _direction = _directionFromVector(_detourDir);
          final nextX = position.x + _velocity.x * dt;
          final nextY = position.y + _velocity.y * dt;
          if (!_collidesAt(nextX, nextY)) {
            position.setValues(nextX, nextY);
            moved = true;
          } else {
            _detourDir.negate();
            final altX = position.x + _detourDir.x * walkSpeed * dt;
            final altY = position.y + _detourDir.y * walkSpeed * dt;
            if (!_collidesAt(altX, altY)) {
              position.setValues(altX, altY);
              moved = true;
            } else {
              _detourTimer = 0.0;
            }
          }
          final probeX = position.x + dir.x * 10.0;
          final probeY = position.y + dir.y * 10.0;
          if (!_collidesAt(probeX, probeY)) {
            _detourTimer = 0.0;
          }
        } else {
          _velocity
            ..setFrom(dir)
            ..scale(walkSpeed);
          _direction = _directionFromVector(dir);

          final dx = _velocity.x * dt;
          final dy = _velocity.y * dt;

          final nextX = position.x + dx;
          final blockX = _blockingSolidAt(nextX, position.y);
          if (blockX == null && dx.abs() > 0.05) {
            position.x = nextX;
            moved = true;
          }
          final nextY = position.y + dy;
          final blockY = _blockingSolidAt(position.x, nextY);
          if (blockY == null && dy.abs() > 0.05) {
            position.y = nextY;
            moved = true;
          }

          final prevDist = distance;
          final newDist = (_target! - position).length;
          final blocker = blockY ?? blockX;
          if (blocker != null && (!moved || prevDist - newDist < 0.08)) {
            _chooseDetour(blocker, _tempDiff);
          }
        }

        final clamped = _clampToAssignedArea(position);
        position.setFrom(clamped);

        if (!moved && _detourTimer <= 0) {
          _stuckTimer += dt;
          if (_stuckTimer > 1.4) {
            stop();
            return;
          }
        } else {
          _stuckTimer = 0.0;
        }

        _state = NPCAnimationState.walking;
        _animationTimer += dt;
      } else {
        if (!_collidesAt(_target!.x, _target!.y)) {
          position.setValues(_target!.x, _target!.y);
        }
        _target = null;
        _detourTimer = 0.0;
        _velocity.setZero();
        _state = NPCAnimationState.idle;
        _animationTimer = 0.0;
      }
    } else {
      _velocity.setZero();
      _state = NPCAnimationState.idle;
      _animationTimer = 0.0;
    }
  }

  int get _walkFrame => (_animationTimer / 0.15).floor() % 4;
  bool get _isBlinking => ((_blinkTimer + id.hashCode % 3) % 4.5) > 4.3;

  NPCDirection _directionFromVector(Vector2 v) {
    final absX = v.x.abs();
    final absY = v.y.abs();
    if (absY > absX) {
      return v.y > 0 ? NPCDirection.down : NPCDirection.up;
    }
    return v.x > 0 ? NPCDirection.right : NPCDirection.left;
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final unit = npcData.isChild ? pixelSize * 0.78 : pixelSize;
    final isSitting =
        _currentActivity.contains('sitting') &&
        _state != NPCAnimationState.walking;
    final isWatering =
        (_currentActivity.contains('watering') ||
            _currentActivity == 'tending_yard') &&
        _state != NPCAnimationState.walking;
    final isWorking =
        (_currentActivity == 'working_bench' ||
            _currentActivity == 'tending_shop') &&
        _state != NPCAnimationState.walking;
    final isShopping =
        (_currentActivity == 'shopping' ||
            _currentActivity == 'visiting_market_stall') &&
        _state != NPCAnimationState.walking;
    final isEating =
        (_currentActivity == 'eating_lunch' ||
            _currentActivity == 'lunch_break') &&
        _state != NPCAnimationState.walking;
    final isFishing =
        _currentActivity == 'fishing' && _state != NPCAnimationState.walking;
    final playBounce = _currentActivity.contains('playing')
        ? sin(_blinkTimer * 5.0 + id.hashCode).abs() * 1.6
        : 0.0;
    final cx = size.x / 2;
    final cy = size.y * (isSitting ? 0.62 : 0.56) - playBounce;

    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, size.y - 2),
        width: unit * 3.8,
        height: unit * 1.25,
      ),
      _shadowPaint,
    );

    final walkOffset = _state == NPCAnimationState.walking
        ? (_walkFrame.isEven ? -unit * 0.5 : unit * 0.5)
        : 0.0;

    final legW = unit * 0.85;
    final legH = isSitting ? unit * 0.85 : unit * 1.5;
    final legTop = cy + unit * 1.0;
    final leftTop = legTop + walkOffset * 0.4;
    final rightTop = legTop - walkOffset * 0.4;
    canvas.drawRect(
      ui.Rect.fromLTWH(cx - legW - 0.5, leftTop, legW, legH),
      _pantsPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(cx + 0.5, rightTop, legW, legH),
      _pantsPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - legW - 0.5,
        leftTop + legH * 0.68,
        legW,
        legH * 0.32,
      ),
      _bootPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(cx + 0.5, rightTop + legH * 0.68, legW, legH * 0.32),
      _bootPaint,
    );

    final torsoRRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, cy + unit * 0.2),
        width: unit * 2.5,
        height: unit * 2.15,
      ),
      const ui.Radius.circular(2.5),
    );
    _fillPaint.color = _clothingColor;
    canvas.drawRRect(torsoRRect, _fillPaint);
    canvas.drawRRect(torsoRRect, _outlinePaint);

    if (npcData.role == NPCRole.shopkeeper) {
      _fillPaint.color = const ui.Color(0xFFFFF8E7);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy + unit * 0.4),
          width: unit * 1.5,
          height: unit * 1.6,
        ),
        _fillPaint,
      );
    } else if (npcData.role == NPCRole.baker) {
      _fillPaint.color = const ui.Color(0xFFFFF3E0);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy + unit * 0.4),
          width: unit * 1.6,
          height: unit * 1.65,
        ),
        _fillPaint,
      );
    } else if (npcData.role == NPCRole.carpenter) {
      _fillPaint.color = const ui.Color(0xFF4E342E);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy + unit * 0.85),
          width: unit * 2.5,
          height: unit * 0.45,
        ),
        _fillPaint,
      );
    } else if (npcData.role == NPCRole.gardener) {
      _fillPaint.color = const ui.Color(0xFF81C784);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy + unit * 0.45),
          width: unit * 1.4,
          height: unit * 1.4,
        ),
        _fillPaint,
      );
    }

    _fillPaint.color = _skinColor;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          cx - unit * 1.9,
          cy - unit * 0.65 - walkOffset * 0.35,
          unit * 0.65,
          unit * 1.6,
        ),
        const ui.Radius.circular(1.5),
      ),
      _fillPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          cx + unit * 1.25,
          cy - unit * 0.65 + walkOffset * 0.35,
          unit * 0.65,
          unit * 1.6,
        ),
        const ui.Radius.circular(1.5),
      ),
      _fillPaint,
    );

    final headRect = ui.Rect.fromCenter(
      center: ui.Offset(cx, cy - unit * 1.6),
      width: unit * 2.55,
      height: unit * 2.35,
    );
    final headRRect = ui.RRect.fromRectAndRadius(
      headRect,
      const ui.Radius.circular(3.0),
    );
    canvas.drawRRect(headRRect, _fillPaint);
    canvas.drawRRect(headRRect, _outlinePaint);

    _fillPaint.color = _hairColor;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          headRect.left - 0.5,
          headRect.top - 1.5,
          headRect.width + 1,
          unit * 1.0,
        ),
        const ui.Radius.circular(2.2),
      ),
      _fillPaint,
    );

    if (npcData.isFemale) {
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.left - 1.5,
            headRect.top + unit * 0.5,
            2.2,
            npcData.isChild ? unit * 1.5 : unit * 2.1,
          ),
          const ui.Radius.circular(1.2),
        ),
        _fillPaint,
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.right - 0.7,
            headRect.top + unit * 0.5,
            2.2,
            npcData.isChild ? unit * 1.5 : unit * 2.1,
          ),
          const ui.Radius.circular(1.2),
        ),
        _fillPaint,
      );
    }

    if (isWatering) {
      _fillPaint.color = const ui.Color(0xFF4FC3F7);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          cx + unit * 1.7,
          cy + unit * 0.3,
          unit * 1.1,
          unit * 0.7,
        ),
        _fillPaint,
      );
      final dropShift = (_blinkTimer * 3.0) % 1.0 * unit;
      _fillPaint.color = const ui.Color(0xFF81D4FA);
      canvas.drawCircle(
        ui.Offset(cx + unit * 2.9, cy + unit * 0.8 + dropShift),
        1.1,
        _fillPaint,
      );
    } else if (isWorking) {
      final swing = sin(_blinkTimer * 6.0) * 1.8;
      _fillPaint.color = const ui.Color(0xFF8D6E63);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          cx + unit * 1.5,
          cy - unit * 0.2 + swing,
          unit * 0.45,
          unit * 1.3,
        ),
        _fillPaint,
      );
      _fillPaint.color = const ui.Color(0xFF90A4AE);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          cx + unit * 1.25,
          cy - unit * 0.45 + swing,
          unit * 0.95,
          unit * 0.45,
        ),
        _fillPaint,
      );
    } else if (isShopping) {
      _fillPaint.color = const ui.Color(0xFFD49B54);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            cx + unit * 1.45,
            cy + unit * 0.3,
            unit * 1.15,
            unit * 0.95,
          ),
          const ui.Radius.circular(1.5),
        ),
        _fillPaint,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(
          cx + unit * 1.6,
          cy + unit * 0.05,
          unit * 0.8,
          unit * 0.3,
        ),
        _outlinePaint,
      );
    } else if (isEating) {
      _fillPaint.color = const ui.Color(0xFFF4C57A);
      canvas.drawCircle(
        ui.Offset(cx + unit * 1.7, cy - unit * 0.2),
        unit * 0.45,
        _fillPaint,
      );
    } else if (isFishing) {
      _fillPaint.color = const ui.Color(0xFF795548);
      canvas.drawLine(
        ui.Offset(cx + unit * 1.4, cy + unit * 0.2),
        ui.Offset(cx + unit * 3.1, cy - unit * 1.1),
        _outlinePaint,
      );
      _fillPaint.color = const ui.Color(0xFFE53935);
      canvas.drawCircle(
        ui.Offset(
          cx + unit * 3.1,
          cy + unit * 0.4 + sin(_blinkTimer * 2.5) * 1.1,
        ),
        1.1,
        _fillPaint,
      );
    } else if (_currentActivity == 'playing_ball' &&
        _state != NPCAnimationState.walking) {
      _fillPaint.color = const ui.Color(0xFFFFCA28);
      canvas.drawCircle(
        ui.Offset(cx + unit * 1.8, cy + unit * 0.7 - playBounce),
        unit * 0.45,
        _fillPaint,
      );
    }

    if (npcData.role == NPCRole.farmer) {
      _fillPaint.color = const ui.Color(0xFFE6C27A);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.left - 2.5,
            headRect.top - 2.5,
            headRect.width + 5,
            unit * 0.75,
          ),
          const ui.Radius.circular(2.0),
        ),
        _fillPaint,
      );
    } else if (npcData.role == NPCRole.fisher) {
      _fillPaint.color = const ui.Color(0xFF1E88E5);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.left - 0.5,
            headRect.top - 2.5,
            headRect.width + 1,
            unit * 0.9,
          ),
          const ui.Radius.circular(2.5),
        ),
        _fillPaint,
      );
    }

    if (_direction != NPCDirection.up) {
      final eyeY = headRect.center.dy + 0.5;
      if (_isBlinking) {
        canvas.drawLine(
          ui.Offset(cx - unit * 0.65, eyeY),
          ui.Offset(cx - unit * 0.35, eyeY),
          _outlinePaint,
        );
        canvas.drawLine(
          ui.Offset(cx + unit * 0.35, eyeY),
          ui.Offset(cx + unit * 0.65, eyeY),
          _outlinePaint,
        );
      } else {
        canvas.drawCircle(ui.Offset(cx - unit * 0.5, eyeY), 1.25, _eyePaint);
        canvas.drawCircle(ui.Offset(cx + unit * 0.5, eyeY), 1.25, _eyePaint);
        canvas.drawCircle(
          ui.Offset(cx - unit * 0.5 - 0.35, eyeY - 0.35),
          0.45,
          _highlightPaint,
        );
        canvas.drawCircle(
          ui.Offset(cx + unit * 0.5 - 0.35, eyeY - 0.35),
          0.45,
          _highlightPaint,
        );
      }
      canvas.drawCircle(
        ui.Offset(cx - unit * 0.8, eyeY + 1.8),
        1.1,
        _blushPaint,
      );
      canvas.drawCircle(
        ui.Offset(cx + unit * 0.8, eyeY + 1.8),
        1.1,
        _blushPaint,
      );
    }

    if (_state == NPCAnimationState.talking) {
      final bubbleRRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, headRect.top - unit * 1.4),
          width: unit * 2.8,
          height: unit * 1.4,
        ),
        const ui.Radius.circular(4.0),
      );
      canvas.drawRRect(bubbleRRect, _bubblePaint);
      canvas.drawRRect(bubbleRRect, _outlinePaint);
      _fillPaint.color = const ui.Color(0xFF5D4037);
      final pulseIdx = (_blinkTimer * 3.0).floor() % 3;
      for (int i = 0; i < 3; i++) {
        canvas.drawCircle(
          ui.Offset(
            cx + (i - 1) * unit * 0.65,
            headRect.top - unit * 1.4 - (i == pulseIdx ? 0.6 : 0.0),
          ),
          0.9,
          _fillPaint,
        );
      }
    }
  }

  ui.Color get _skinColor {
    switch (npcData.personality) {
      case NPCPersonality.gruff:
      case NPCPersonality.curious:
        return const ui.Color(0xFFD4A373);
      case NPCPersonality.cheerful:
      case NPCPersonality.gentle:
      case NPCPersonality.calm:
      case NPCPersonality.energetic:
        return const ui.Color(0xFFEAC6A6);
    }
  }

  ui.Color get _hairColor {
    switch (npcData.id) {
      case 'npc_mayor_mara':
        return const ui.Color(0xFF8D6E63);
      case 'npc_farmer_tom':
        return const ui.Color(0xFF5D4037);
      case 'npc_gardener_elsa':
        return const ui.Color(0xFF2E7D32);
      case 'npc_fisher_leo':
        return const ui.Color(0xFF455A64);
      case 'npc_carpenter_sam':
        return const ui.Color(0xFF3E2723);
      case 'npc_resident_luna':
        return const ui.Color(0xFF7B1FA2);
      case 'npc_baker_nadia':
        return const ui.Color(0xFF4A2C2A);
      case 'npc_resident_ayesha':
        return const ui.Color(0xFF2B1B17);
      case 'npc_child_sara':
        return const ui.Color(0xFF5D3A24);
      case 'npc_child_zayd':
        return const ui.Color(0xFF261C15);
      case 'npc_resident_hassan':
        return const ui.Color(0xFF3A281E);
      default:
        return const ui.Color(0xFF5D4037);
    }
  }

  ui.Color get _clothingColor {
    switch (npcData.role) {
      case NPCRole.shopkeeper:
        return const ui.Color(0xFF4CAF50);
      case NPCRole.farmer:
        return const ui.Color(0xFF795548);
      case NPCRole.gardener:
        return const ui.Color(0xFF2E7D32);
      case NPCRole.fisher:
        return const ui.Color(0xFF455A64);
      case NPCRole.carpenter:
        return const ui.Color(0xFF5D4037);
      case NPCRole.baker:
        return const ui.Color(0xFFD97B48);
      case NPCRole.child:
        return npcData.isFemale
            ? const ui.Color(0xFFEC407A)
            : const ui.Color(0xFF42A5F5);
      case NPCRole.resident:
        return npcData.id == 'npc_resident_hassan'
            ? const ui.Color(0xFF2E7D9B)
            : const ui.Color(0xFF7B1FA2);
    }
  }
}

enum NPCAnimationState { idle, walking, talking }

enum NPCDirection { down, up, left, right }
