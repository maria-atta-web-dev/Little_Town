import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'animal_data.dart';
import 'enclosure.dart';

/// Lightweight state-based AI states for farm animals and pets.
enum AnimalBehaviorState {
  idle,
  walking,
  eating,
  drinking,
  resting,
  interacting,
  returningToArea,
}

/// Visual animation states driven by [AnimalComponent].
enum AnimalAnimationState {
  idle,
  walking,
  eating,
  drinking,
  turning,
  resting,
  happy,
}

/// Stylized 2.5D procedurally rendered animal component with enclosure-safe AI,
/// species-matched speeds, multi-state animations, and cached paints.
class AnimalComponent extends PositionComponent {
  AnimalComponent({
    required this.animalData,
    required this.state,
    this.enclosure,
    this.wanderTimer = 0.0,
    this.wanderInterval = 3.2,
  }) : super(size: _sizeFor(animalData.type), anchor: Anchor.center) {
    final seed = state.id.hashCode.abs();
    _rng = Random(seed + 17);
    _pauseDuration = 1.4 + (seed % 5) * 0.55;
    _blinkTimer = (seed % 4) * 0.9;
    _facingRight = seed.isEven;
    _animationTimer = (seed % 10) * 0.25;
  }

  static Vector2 _sizeFor(AnimalType type) {
    return switch (type) {
      AnimalType.chicken => Vector2(26, 26),
      AnimalType.rooster => Vector2(28, 28),
      AnimalType.chick => Vector2(20, 20),
      AnimalType.cow => Vector2(42, 34),
      AnimalType.sheep => Vector2(34, 30),
      AnimalType.goat => Vector2(34, 30),
      AnimalType.duck => Vector2(26, 24),
      AnimalType.rabbit => Vector2(24, 24),
      AnimalType.dog => Vector2(30, 28),
      AnimalType.cat => Vector2(26, 26),
    };
  }

  double get _enclosurePadding => switch (animalData.type) {
    AnimalType.chicken ||
    AnimalType.rooster ||
    AnimalType.chick ||
    AnimalType.duck ||
    AnimalType.rabbit => 4.0,
    AnimalType.sheep || AnimalType.goat => 6.0,
    AnimalType.cow => 8.0,
    _ => 3.0,
  };

  final AnimalData animalData;
  AnimalState state;
  AnimalEnclosure? enclosure;

  double wanderTimer;
  final double wanderInterval;

  late final Random _rng;
  Vector2? _wanderTarget;
  final Vector2 _velocity = Vector2.zero();
  Vector2? _followTarget;

  AnimalBehaviorState _behaviorState = AnimalBehaviorState.idle;
  AnimalAnimationState _animationState = AnimalAnimationState.idle;
  double _animationTimer = 0.0;
  double _stateTimer = 0.0;
  double _pauseDuration = 2.5;
  double _turnTimer = 0.0;
  double _happyTimer = 0.0;
  double _eatTimer = 0.0;
  double _blinkTimer = 0.0;
  double _approachCooldown = 0.0;
  bool _facingRight = true;
  bool _playerNearby = false;
  bool _wantsToEatAtTrough = false;
  bool _wantsToDrinkAtTrough = false;
  ui.VoidCallback? _onArrivedAtFood;
  List<ui.Rect> _solidObstacles = const <ui.Rect>[];

  static final ui.Paint _paint = ui.Paint();
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.05
    ..strokeJoin = ui.StrokeJoin.round;
  static final ui.Paint _eyePaint = ui.Paint()
    ..color = const ui.Color(0xFF1A1614);
  static final ui.Paint _eyeLinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.1
    ..strokeCap = ui.StrokeCap.round;
  static final ui.Paint _highlightPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF);
  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x38000000);
  static final ui.Paint _blushPaint = ui.Paint()
    ..color = const ui.Color(0x55F48FB1);
  static final ui.Paint _badgeBgPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFFBF0);
  static final ui.Paint _badgeBorderPaint = ui.Paint()
    ..color = const ui.Color(0xFFD9A438)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.1;
  static final ui.Paint _heartPaint = ui.Paint()
    ..color = const ui.Color(0xFFEF5350);

  AnimalBehaviorState get behaviorState => _behaviorState;
  AnimalAnimationState get animationState => _animationState;
  bool get facingRight => _facingRight;
  bool get isPlayerNearby => _playerNearby;

  ui.Rect get hitbox {
    final hw = size.x / 2;
    final hh = size.y / 2;
    return ui.Rect.fromLTWH(position.x - hw, position.y - hh, size.x, size.y);
  }

  String get id => state.id;
  AnimalType get type => state.type;
  AnimalCategory get category => animalData.category;
  bool get isPet => animalData.isPet;
  bool get isFollowingPlayer => state.isFollowingPlayer;

  void setFollowTarget(Vector2? target) {
    _followTarget = target;
    state = state.copyWith(isFollowingPlayer: target != null);
  }

  void setWanderTarget(Vector2 target) {
    if (enclosure != null) {
      _wanderTarget = enclosure!.clampToWalkable(
        target,
        padding: _enclosurePadding,
      );
    } else {
      _wanderTarget = target.clone();
    }
    _behaviorState = AnimalBehaviorState.walking;
  }

  void clearWanderTarget() {
    _wanderTarget = null;
  }

  /// Requests the animal to walk to a player-placed food spot and eat.
  void walkToFoodAndEat(Vector2 foodSpot, {ui.VoidCallback? onArrived}) {
    _wantsToEatAtTrough = true;
    _wantsToDrinkAtTrough = false;
    _onArrivedAtFood = onArrived;
    final target = enclosure != null
        ? enclosure!.clampToWalkable(foodSpot, padding: _enclosurePadding)
        : foodSpot.clone();
    _wanderTarget = target;
    _behaviorState = AnimalBehaviorState.walking;
  }

  /// Requests the animal to walk to its enclosure's feeding station and eat.
  void sendToEat() {
    _wantsToEatAtTrough = true;
    _wantsToDrinkAtTrough = false;
    if (enclosure != null) {
      _wanderTarget = enclosure!.clampToWalkable(
        enclosure!.feedingSpot,
        padding: 2.0,
      );
      _behaviorState = AnimalBehaviorState.walking;
    } else {
      triggerEating();
    }
  }

  /// Requests the animal to walk to its enclosure's drinking trough and drink.
  void sendToDrink() {
    _wantsToDrinkAtTrough = true;
    _wantsToEatAtTrough = false;
    if (enclosure != null) {
      _wanderTarget = enclosure!.clampToWalkable(
        enclosure!.drinkingSpot,
        padding: 2.0,
      );
      _behaviorState = AnimalBehaviorState.walking;
    } else {
      triggerDrinking();
    }
  }

  /// Triggers an in-place eating animation.
  void triggerEating({double duration = 3.2}) {
    _wantsToEatAtTrough = false;
    _wantsToDrinkAtTrough = false;
    _wanderTarget = null;
    _velocity.setZero();
    _behaviorState = AnimalBehaviorState.eating;
    _animationState = AnimalAnimationState.eating;
    _eatTimer = duration;
  }

  /// Triggers an in-place drinking animation.
  void triggerDrinking({double duration = 2.6}) {
    _wantsToDrinkAtTrough = false;
    _wantsToEatAtTrough = false;
    _wanderTarget = null;
    _velocity.setZero();
    _behaviorState = AnimalBehaviorState.drinking;
    _animationState = AnimalAnimationState.drinking;
    _eatTimer = duration;
  }

  /// Triggers a friendly happy reaction animation when approached or petted.
  void triggerHappyReaction({double duration = 1.3}) {
    _behaviorState = AnimalBehaviorState.interacting;
    _animationState = AnimalAnimationState.happy;
    _happyTimer = duration;
    _velocity.setZero();
  }

  /// Updates proximity awareness to the player for friendly reactions.
  void updatePlayerProximity(Vector2 playerPosition) {
    final dist = position.distanceTo(playerPosition);
    final near = dist <= 46.0;
    if (near && !_playerNearby && _approachCooldown <= 0.0) {
      _approachCooldown = 8.0;
      _faceTowardX(playerPosition.x);
      if (_behaviorState == AnimalBehaviorState.idle ||
          _behaviorState == AnimalBehaviorState.resting) {
        triggerHappyReaction(duration: 1.0);
      }
    } else if (near && _behaviorState == AnimalBehaviorState.interacting) {
      _faceTowardX(playerPosition.x);
    }
    _playerNearby = near;
  }

  void _faceTowardX(double targetX) {
    final dx = targetX - position.x;
    if (dx.abs() > 2.0) {
      final wantRight = dx > 0;
      if (wantRight != _facingRight) {
        _facingRight = wantRight;
        _turnTimer = 0.18;
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    priority = position.y.toInt();

    _animationTimer += dt;
    _blinkTimer += dt;
    if (_turnTimer > 0) {
      _turnTimer = (_turnTimer - dt).clamp(0.0, 0.25);
    }
    if (_approachCooldown > 0) {
      _approachCooldown = (_approachCooldown - dt).clamp(0.0, 10.0);
    }

    if (enclosure != null &&
        !enclosure!.containsWalkablePoint(
          position,
          padding: _enclosurePadding - 1.0,
        )) {
      final safePos = enclosure!.clampToWalkable(
        position,
        padding: _enclosurePadding,
      );
      if (_wantsToEatAtTrough && _wanderTarget != null) {
        position.setFrom(safePos);
      } else {
        _behaviorState = AnimalBehaviorState.returningToArea;
        if (position.distanceTo(safePos) > 36.0) {
          position.setFrom(safePos);
          _wanderTarget = null;
          _behaviorState = AnimalBehaviorState.idle;
        } else {
          _wanderTarget = safePos;
        }
      }
    }

    if (_behaviorState == AnimalBehaviorState.interacting) {
      _happyTimer -= dt;
      _animationState = AnimalAnimationState.happy;
      if (_happyTimer <= 0) {
        _behaviorState = AnimalBehaviorState.idle;
        _animationState = AnimalAnimationState.idle;
        _stateTimer = 0.0;
        _pauseDuration = 1.5 + _rng.nextDouble() * 2.0;
      }
      return;
    }

    if (_behaviorState == AnimalBehaviorState.eating ||
        _behaviorState == AnimalBehaviorState.drinking) {
      _eatTimer -= dt;
      _animationState = _behaviorState == AnimalBehaviorState.drinking
          ? AnimalAnimationState.drinking
          : AnimalAnimationState.eating;
      if (_eatTimer <= 0) {
        _behaviorState = AnimalBehaviorState.idle;
        _animationState = AnimalAnimationState.idle;
        _stateTimer = 0.0;
        _pauseDuration = 2.0 + _rng.nextDouble() * 2.5;
      }
      return;
    }

    if (_behaviorState == AnimalBehaviorState.resting) {
      _stateTimer += dt;
      _animationState = AnimalAnimationState.resting;
      if (_stateTimer >= _pauseDuration) {
        _behaviorState = AnimalBehaviorState.idle;
        _animationState = AnimalAnimationState.idle;
        _stateTimer = 0.0;
        _pauseDuration = 1.5 + _rng.nextDouble() * 2.0;
      }
      return;
    }

    Vector2? target;
    final eatingWalk = _wantsToEatAtTrough && _wanderTarget != null;
    final following =
        !eatingWalk && _followTarget != null && state.isFollowingPlayer;
    if (eatingWalk) {
      target = _wanderTarget;
    } else if (following) {
      target = _followTarget;
    } else if (_wanderTarget != null) {
      target = _wanderTarget;
    }

    if (target != null) {
      final stopDist = following ? 24.0 : 3.5;
      final diff = target - position;
      final distance = diff.length;
      if (distance > stopDist) {
        final dir = diff..normalize();
        _faceTowardX(target.x);
        _velocity.setFrom(dir);
        _velocity.scale(animalData.walkSpeed);

        final stepX = _velocity.x * dt;
        final stepY = _velocity.y * dt;
        final moved = _moveWithConstraints(stepX, stepY, following: following);
        if (!moved && !following) {
          _wanderTarget = null;
          _velocity.setZero();
          _behaviorState = AnimalBehaviorState.idle;
          _animationState = AnimalAnimationState.idle;
          _stateTimer = 0.0;
          return;
        }
        _animationState = _turnTimer > 0
            ? AnimalAnimationState.turning
            : AnimalAnimationState.walking;
      } else {
        if (!following) {
          final clamped = enclosure != null
              ? enclosure!.clampToWalkable(target, padding: _enclosurePadding)
              : target;
          position.setValues(clamped.x, clamped.y);
          _wanderTarget = null;
          if (_wantsToEatAtTrough) {
            final cb = _onArrivedAtFood;
            _onArrivedAtFood = null;
            cb?.call();
            triggerEating();
            return;
          }
          if (_wantsToDrinkAtTrough) {
            triggerDrinking();
            return;
          }
          if (_rng.nextDouble() < 0.28) {
            _behaviorState = AnimalBehaviorState.resting;
            _animationState = AnimalAnimationState.resting;
            _stateTimer = 0.0;
            _pauseDuration = 2.8 + _rng.nextDouble() * 3.0;
            _velocity.setZero();
            return;
          }
          if (type == AnimalType.chicken && _rng.nextDouble() < 0.35) {
            triggerEating(duration: 1.8);
            return;
          }
          _behaviorState = AnimalBehaviorState.idle;
        }
        _velocity.setZero();
        _animationState = AnimalAnimationState.idle;
      }
    } else {
      _velocity.setZero();
      _animationState = _turnTimer > 0
          ? AnimalAnimationState.turning
          : AnimalAnimationState.idle;
    }
  }

  bool _moveWithConstraints(double dx, double dy, {required bool following}) {
    var moved = false;
    final nextX = Vector2(position.x + dx, position.y);
    if (_canOccupy(nextX, following: following)) {
      position.x = nextX.x;
      moved = true;
    }
    final nextY = Vector2(position.x, position.y + dy);
    if (_canOccupy(nextY, following: following)) {
      position.y = nextY.y;
      moved = true;
    }

    if (enclosure != null) {
      final safe = enclosure!.clampToWalkable(
        position,
        padding: _enclosurePadding - 0.5,
      );
      position.setFrom(safe);
    }
    return moved;
  }

  bool _canOccupy(Vector2 candidate, {required bool following}) {
    if (enclosure != null) {
      return enclosure!.containsWalkablePoint(
        candidate,
        padding: _enclosurePadding - 0.5,
      );
    }
    if (following) {
      return true;
    }
    final rect = ui.Rect.fromCenter(
      center: ui.Offset(candidate.x, candidate.y),
      width: size.x * 0.65,
      height: size.y * 0.55,
    );
    for (final solid in _solidObstacles) {
      if (rect.overlaps(solid)) {
        return false;
      }
    }
    return true;
  }

  /// Updates state-based wandering and enclosure separation AI.
  void updateWander(
    double dt,
    Vector2 homePosition, {
    List<AnimalComponent> peers = const <AnimalComponent>[],
    List<ui.Rect> solidObstacles = const <ui.Rect>[],
  }) {
    _solidObstacles = solidObstacles;
    _applySeparation(dt, peers);

    if (_followTarget != null && state.isFollowingPlayer) {
      return;
    }
    if (_behaviorState == AnimalBehaviorState.eating ||
        _behaviorState == AnimalBehaviorState.drinking ||
        _behaviorState == AnimalBehaviorState.resting ||
        _behaviorState == AnimalBehaviorState.interacting ||
        _behaviorState == AnimalBehaviorState.returningToArea) {
      return;
    }

    if (_wanderTarget != null) {
      return;
    }

    _stateTimer += dt;
    wanderTimer += dt;
    if (_stateTimer < _pauseDuration && wanderTimer < wanderInterval) {
      return;
    }

    _stateTimer = 0.0;
    wanderTimer = 0.0;
    _pauseDuration = 1.8 + _rng.nextDouble() * 3.0;

    if (state.careState == AnimalCareState.hungry &&
        enclosure != null &&
        _rng.nextDouble() < 0.5) {
      sendToEat();
      return;
    }
    if (enclosure != null && _rng.nextDouble() < 0.16) {
      sendToDrink();
      return;
    }

    final candidate = _pickSafeDestination(homePosition, peers);
    if (candidate != null) {
      _wanderTarget = candidate;
      _behaviorState = AnimalBehaviorState.walking;
    }
  }

  void _applySeparation(double dt, List<AnimalComponent> peers) {
    if (peers.isEmpty) return;
    final minDist = (type == AnimalType.cow) ? 24.0 : 18.0;
    for (final other in peers) {
      if (other.id == id) continue;
      final delta = position - other.position;
      final dist = delta.length;
      if (dist > 0.01 && dist < minDist) {
        final push = delta..normalize();
        final strength = (minDist - dist) * 1.4 * dt;
        _moveWithConstraints(
          push.x * strength,
          push.y * strength,
          following: _followTarget != null && state.isFollowingPlayer,
        );
      }
    }
  }

  Vector2? _pickSafeDestination(
    Vector2 homePosition,
    List<AnimalComponent> peers,
  ) {
    if (enclosure != null) {
      final bounds = enclosure!.walkableBounds.deflate(_enclosurePadding);
      for (int attempt = 0; attempt < 8; attempt++) {
        final cx = bounds.left + _rng.nextDouble() * bounds.width;
        final cy = bounds.top + _rng.nextDouble() * bounds.height;
        final candidate = Vector2(cx, cy);
        if (!enclosure!.containsWalkablePoint(
          candidate,
          padding: _enclosurePadding,
        )) {
          continue;
        }
        var crowded = false;
        for (final peer in peers) {
          if (peer.id != id && peer.position.distanceTo(candidate) < 18.0) {
            crowded = true;
            break;
          }
        }
        if (!crowded) return candidate;
      }
      return enclosure!.clampToWalkable(
        homePosition,
        padding: _enclosurePadding,
      );
    }

    final range = animalData.wanderRange;
    for (int attempt = 0; attempt < 6; attempt++) {
      final angle = _rng.nextDouble() * pi * 2;
      final dist = 12.0 + _rng.nextDouble() * range;
      final candidate = Vector2(
        homePosition.x + cos(angle) * dist,
        homePosition.y + sin(angle) * dist,
      );
      if (_canOccupy(candidate, following: false)) {
        return candidate;
      }
    }
    return null;
  }

  bool get _isBlinking => (_blinkTimer % 4.2) > 4.02;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final cx = size.x / 2;
    final cy = size.y / 2;
    final speedFreq = (animalData.walkSpeed / 20.0).clamp(0.7, 1.5) * 9.0;
    final stride = _animationState == AnimalAnimationState.walking
        ? sin(_animationTimer * speedFreq)
        : 0.0;
    final walkBob = _animationState == AnimalAnimationState.walking
        ? -stride.abs() * 1.4
        : 0.0;
    final happyHop = _animationState == AnimalAnimationState.happy
        ? -sin(_animationTimer * 14.0).abs() * 3.0
        : 0.0;
    final breath =
        (_animationState == AnimalAnimationState.idle ||
            _animationState == AnimalAnimationState.resting)
        ? sin(_animationTimer * 2.6) * 0.45
        : 0.0;
    final restDrop = _animationState == AnimalAnimationState.resting
        ? 2.4
        : 0.0;
    final squashX = _animationState == AnimalAnimationState.turning
        ? 0.82
        : 1.0;

    final shadowW = size.x * (restingScale(_animationState));
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, size.y - 2.2),
        width: shadowW,
        height: size.y * 0.24,
      ),
      _shadowPaint,
    );

    canvas.save();
    canvas.translate(cx, cy + walkBob + happyHop + restDrop + breath);
    canvas.scale(_facingRight ? squashX : -squashX, 1.0);

    switch (animalData.type) {
      case AnimalType.chicken:
        _drawChicken(canvas, stride);
      case AnimalType.rooster:
        _drawRooster(canvas, stride);
      case AnimalType.chick:
        _drawChick(canvas, stride);
      case AnimalType.cow:
        _drawCow(canvas, stride);
      case AnimalType.sheep:
        _drawSheep(canvas, stride);
      case AnimalType.goat:
        _drawGoat(canvas, stride);
      case AnimalType.duck:
        _drawDuck(canvas, stride);
      case AnimalType.rabbit:
        _drawRabbit(canvas, stride);
      case AnimalType.dog:
        _drawDog(canvas, stride);
      case AnimalType.cat:
        _drawCat(canvas, stride);
    }

    canvas.restore();

    _drawStatusOverlay(canvas, cx, walkBob + happyHop + restDrop);
  }

  static double restingScale(AnimalAnimationState anim) =>
      anim == AnimalAnimationState.resting ? 0.78 : 0.68;

  void _drawStatusOverlay(ui.Canvas canvas, double cx, double yOffset) {
    if (_animationState == AnimalAnimationState.eating) {
      final munch = sin(_animationTimer * 12.0);
      final dir = _facingRight ? 1.0 : -1.0;
      _paint.color = const ui.Color(0xFFFFE082);
      canvas.drawCircle(
        ui.Offset(
          cx + dir * (size.x * 0.32),
          size.y * 0.62 - munch.abs() * 2.2,
        ),
        1.4,
        _paint,
      );
      canvas.drawCircle(
        ui.Offset(
          cx + dir * (size.x * 0.40),
          size.y * 0.68 - (1.0 - munch.abs()) * 1.8,
        ),
        1.1,
        _paint,
      );
    }
    if (_animationState == AnimalAnimationState.happy) {
      final hy = 1.5 + yOffset - sin(_animationTimer * 8.0) * 1.4;
      canvas.drawCircle(ui.Offset(cx - 1.9, hy), 2.2, _heartPaint);
      canvas.drawCircle(ui.Offset(cx + 1.9, hy), 2.2, _heartPaint);
      final heartTip = ui.Path()
        ..moveTo(cx - 3.9, hy + 0.6)
        ..lineTo(cx, hy + 4.6)
        ..lineTo(cx + 3.9, hy + 0.6)
        ..close();
      canvas.drawPath(heartTip, _heartPaint);
    } else if (state.productionState == AnimalProductionState.productReady) {
      final bob = sin(_animationTimer * 4.5) * 1.3;
      final by = 2.0 + bob;
      canvas.drawCircle(ui.Offset(cx, by), 5.2, _badgeBgPaint);
      canvas.drawCircle(ui.Offset(cx, by), 5.2, _badgeBorderPaint);
      switch (animalData.type) {
        case AnimalType.chicken:
        case AnimalType.duck:
          _paint.color = animalData.type == AnimalType.duck
              ? const ui.Color(0xFFD7EEF5)
              : const ui.Color(0xFFF6DFB0);
          canvas.drawOval(
            ui.Rect.fromCenter(
              center: ui.Offset(cx, by),
              width: 4.4,
              height: 5.6,
            ),
            _paint,
          );
          canvas.drawOval(
            ui.Rect.fromCenter(
              center: ui.Offset(cx, by),
              width: 4.4,
              height: 5.6,
            ),
            _outlinePaint,
          );
        case AnimalType.cow:
        case AnimalType.goat:
          _paint.color = const ui.Color(0xFFFFFFFF);
          canvas.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromCenter(
                center: ui.Offset(cx, by + 0.6),
                width: 4.2,
                height: 5.4,
              ),
              const ui.Radius.circular(1.2),
            ),
            _paint,
          );
          _paint.color = animalData.type == AnimalType.goat
              ? const ui.Color(0xFFD9A438)
              : const ui.Color(0xFF42A5F5);
          canvas.drawRect(
            ui.Rect.fromCenter(
              center: ui.Offset(cx, by - 2.3),
              width: 3.0,
              height: 1.4,
            ),
            _paint,
          );
        case AnimalType.sheep:
        case AnimalType.rabbit:
          _paint.color = animalData.type == AnimalType.rabbit
              ? const ui.Color(0xFFFCE4EC)
              : const ui.Color(0xFFF4EFE4);
          canvas.drawCircle(ui.Offset(cx - 1.5, by + 0.4), 2.0, _paint);
          canvas.drawCircle(ui.Offset(cx + 1.5, by + 0.4), 2.0, _paint);
          canvas.drawCircle(ui.Offset(cx, by - 1.0), 2.2, _paint);
        case AnimalType.rooster:
        case AnimalType.chick:
        case AnimalType.dog:
        case AnimalType.cat:
          break;
      }
    } else if (state.careState == AnimalCareState.hungry && !isPet) {
      final pulse = sin(_animationTimer * 3.5) * 0.6;
      _paint.color = const ui.Color(0xFFFFA726);
      canvas.drawCircle(ui.Offset(cx, 2.2 + pulse), 2.6, _paint);
      canvas.drawCircle(ui.Offset(cx, 2.2 + pulse), 2.6, _outlinePaint);
    }
  }

  void _drawEye(
    ui.Canvas canvas,
    double x,
    double y, {
    double radius = 1.25,
    ui.Color? irisColor,
  }) {
    if (_animationState == AnimalAnimationState.resting || _isBlinking) {
      canvas.drawArc(
        ui.Rect.fromCenter(
          center: ui.Offset(x, y + 0.3),
          width: radius * 2.2,
          height: radius * 1.4,
        ),
        0.15,
        pi - 0.3,
        false,
        _eyeLinePaint,
      );
      return;
    }
    _paint.color = irisColor ?? _eyePaint.color;
    canvas.drawCircle(ui.Offset(x, y), radius, _paint);
    canvas.drawCircle(
      ui.Offset(x - radius * 0.3, y - radius * 0.32),
      radius * 0.38,
      _highlightPaint,
    );
    canvas.drawCircle(
      ui.Offset(x + radius * 0.25, y + radius * 0.25),
      radius * 0.18,
      _highlightPaint,
    );
  }

  void _drawChicken(ui.Canvas canvas, double stride) {
    final isGolden = state.id.hashCode.isOdd;
    final bodyColor = isGolden
        ? const ui.Color(0xFFF7DA9C)
        : const ui.Color(0xFFFFFBF2);
    final bodyTopHighlight = isGolden
        ? const ui.Color(0xFFFFECC0)
        : const ui.Color(0xFFFFFFFF);
    final wingColor = isGolden
        ? const ui.Color(0xFFE7BC72)
        : const ui.Color(0xFFEDE2CF);
    final bellyShadow = isGolden
        ? const ui.Color(0xFFD5A153)
        : const ui.Color(0xFFDAD0BE);
    final resting = _animationState == AnimalAnimationState.resting;
    final peck =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 13.0).abs() * 4.2
        : 0.0;
    final idleHeadBob = _animationState == AnimalAnimationState.idle
        ? sin(_animationTimer * 3.1) * 0.45
        : 0.0;
    final wingFlutter =
        (_animationState == AnimalAnimationState.happy ||
            _animationState == AnimalAnimationState.walking)
        ? sin(_animationTimer * 16.0) * 1.1
        : 0.0;

    if (!resting) {
      _paint
        ..color = const ui.Color(0xFFE8841E)
        ..style = ui.PaintingStyle.stroke
        ..strokeCap = ui.StrokeCap.round;
      for (final i in const [-1, 1]) {
        final legX = i * 2.1 + stride * i * 2.1;
        final footLift = (stride * i).clamp(-1.0, 1.0) * 0.7;
        _paint.strokeWidth = 1.5;
        canvas.drawLine(
          ui.Offset(legX, 4.6),
          ui.Offset(legX, 9.2 - footLift.abs()),
          _paint,
        );
        _paint.strokeWidth = 1.25;
        canvas.drawLine(
          ui.Offset(legX - 1.4, 9.2 - footLift.abs()),
          ui.Offset(legX + 2.0, 9.2 - footLift.abs()),
          _paint,
        );
        canvas.drawLine(
          ui.Offset(legX + 0.2, 9.2 - footLift.abs()),
          ui.Offset(legX + 1.4, 8.2 - footLift.abs()),
          _paint,
        );
      }
      _paint.style = ui.PaintingStyle.fill;
    }

    for (final feather in const [
      (dx: -8.8, dy: -4.2, rx: 3.4, ry: 2.0, angle: -0.48),
      (dx: -9.8, dy: -1.6, rx: 3.6, ry: 2.0, angle: -0.15),
      (dx: -8.8, dy: 0.9, rx: 3.0, ry: 1.8, angle: 0.2),
    ]) {
      canvas.save();
      canvas.translate(feather.dx, feather.dy - peck * 0.15);
      canvas.rotate(feather.angle);
      final fRect = ui.Rect.fromCenter(
        center: ui.Offset.zero,
        width: feather.rx * 2,
        height: feather.ry * 2,
      );
      _paint.color = wingColor;
      canvas.drawOval(fRect, _paint);
      canvas.drawOval(fRect, _outlinePaint);
      canvas.restore();
    }

    final bodyRect = ui.Rect.fromCenter(
      center: const ui.Offset(-0.6, 2.0),
      width: 13.6,
      height: 10.0,
    );
    _paint.color = bodyColor;
    canvas.drawOval(bodyRect, _paint);
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(-0.6, 4.1),
        width: 10.8,
        height: 4.2,
      ),
      _paint..color = bellyShadow,
    );
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(-1.0, -0.4),
        width: 8.6,
        height: 4.0,
      ),
      _paint..color = bodyTopHighlight,
    );
    canvas.drawOval(bodyRect, _outlinePaint);

    canvas.save();
    canvas.translate(-1.2, 1.9 - wingFlutter * 0.4);
    canvas.rotate(-wingFlutter * 0.08);
    final wingRect = ui.Rect.fromCenter(
      center: ui.Offset.zero,
      width: 7.4,
      height: 5.2,
    );
    _paint.color = wingColor;
    canvas.drawOval(wingRect, _paint);
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(0.5, -0.8),
        width: 5.0,
        height: 2.4,
      ),
      _paint..color = bodyColor,
    );
    canvas.drawOval(wingRect, _outlinePaint);
    canvas.restore();

    canvas.save();
    canvas.translate(4.6, -2.5 + peck + idleHeadBob);
    canvas.rotate(peck * 0.15);

    _paint.color = bodyColor;
    canvas.drawCircle(ui.Offset.zero, 4.7, _paint);
    canvas.drawCircle(
      const ui.Offset(-0.6, -1.6),
      2.6,
      _paint..color = bodyTopHighlight,
    );
    canvas.drawCircle(ui.Offset.zero, 4.7, _outlinePaint);

    _paint.color = const ui.Color(0xFFE53935);
    canvas.drawCircle(const ui.Offset(-1.3, -4.7), 1.6, _paint);
    canvas.drawCircle(const ui.Offset(0.5, -5.1), 1.9, _paint);
    canvas.drawCircle(const ui.Offset(2.1, -4.3), 1.4, _paint);
    canvas.drawOval(const ui.Rect.fromLTWH(1.5, 1.4, 2.2, 2.6), _paint);

    final beakOpen = _animationState == AnimalAnimationState.happy ? 0.6 : 0.0;
    final beakUpper = ui.Path()
      ..moveTo(3.9, -1.1)
      ..lineTo(7.4, -0.1 - beakOpen * 0.4)
      ..lineTo(3.9, 0.5)
      ..close();
    final beakLower = ui.Path()
      ..moveTo(3.9, 0.2)
      ..lineTo(6.9, 0.6 + beakOpen)
      ..lineTo(3.9, 1.5 + beakOpen * 0.5)
      ..close();
    _paint.color = const ui.Color(0xFFFFB300);
    canvas.drawPath(beakLower, _paint);
    canvas.drawPath(beakLower, _outlinePaint);
    _paint.color = const ui.Color(0xFFFFCA28);
    canvas.drawPath(beakUpper, _paint);
    canvas.drawPath(beakUpper, _outlinePaint);

    _drawEye(canvas, 1.7, -0.9, radius: 1.3);
    canvas.drawCircle(const ui.Offset(0.8, 0.9), 1.25, _blushPaint);
    canvas.restore();
  }

  void _drawCow(ui.Canvas canvas, double stride) {
    final resting = _animationState == AnimalAnimationState.resting;
    final chew = _animationState == AnimalAnimationState.eating
        ? sin(_animationTimer * 9.0) * 1.6
        : 0.0;
    final tailWag = sin(_animationTimer * 3.8) * 2.0;
    final bellSwing =
        _animationState == AnimalAnimationState.walking ||
            _animationState == AnimalAnimationState.happy
        ? sin(_animationTimer * 12.0) * 0.9
        : 0.0;

    final tailPath = ui.Path()
      ..moveTo(-12.2, -1.8)
      ..quadraticBezierTo(-16.2, 1.4 + tailWag, -14.8, 6.4 + tailWag);
    _paint
      ..color = const ui.Color(0xFF4E3E35)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = ui.StrokeCap.round;
    canvas.drawPath(tailPath, _paint);
    _paint.style = ui.PaintingStyle.fill;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(-14.7, 6.8 + tailWag),
        width: 3.4,
        height: 4.0,
      ),
      _paint,
    );

    if (!resting) {
      for (final leg in [
        (x: -8.2, phase: -stride * 2.4, far: true),
        (x: 5.2, phase: stride * 2.4, far: true),
        (x: -9.8, phase: stride * 2.4, far: false),
        (x: 3.6, phase: -stride * 2.4, far: false),
      ]) {
        final lx = leg.x + leg.phase * 0.65;
        final rect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(lx, 5.2, 3.4, 8.6),
          const ui.Radius.circular(1.4),
        );
        _paint.color = leg.far
            ? const ui.Color(0xFFD9CFC1)
            : const ui.Color(0xFFFFFBF4);
        canvas.drawRRect(rect, _paint);
        canvas.drawRRect(rect, _outlinePaint);
        _paint.color = const ui.Color(0xFF3E3129);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(lx, 11.4, 3.4, 2.5),
            const ui.Radius.circular(1.0),
          ),
          _paint,
        );
      }

      _paint.color = const ui.Color(0xFFF6B9C3);
      canvas.drawOval(const ui.Rect.fromLTWH(-6.4, 5.4, 6.0, 3.4), _paint);
      canvas.drawOval(
        const ui.Rect.fromLTWH(-6.4, 5.4, 6.0, 3.4),
        _outlinePaint,
      );
    }

    final bodyRRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-13.2, -6.4, 23.6, 14.2),
      const ui.Radius.circular(6.6),
    );
    _paint.color = const ui.Color(0xFFFFFBF4);
    canvas.drawRRect(bodyRRect, _paint);
    _paint.color = const ui.Color(0xFFEAE1D3);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(-12.2, 2.2, 21.6, 5.2),
        const ui.Radius.circular(4.0),
      ),
      _paint,
    );
    _paint.color = const ui.Color(0xFF534136);
    canvas.drawOval(const ui.Rect.fromLTWH(-9.8, -5.2, 7.6, 5.6), _paint);
    canvas.drawOval(const ui.Rect.fromLTWH(-0.6, -1.6, 6.2, 5.4), _paint);
    canvas.drawOval(const ui.Rect.fromLTWH(-12.2, 0.2, 4.2, 4.2), _paint);
    canvas.drawRRect(bodyRRect, _outlinePaint);

    _paint.color = const ui.Color(0xFFD85C4B);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(6.2, -2.8, 4.0, 7.4),
        const ui.Radius.circular(1.5),
      ),
      _paint,
    );
    _paint.color = const ui.Color(0xFFFFD54F);
    canvas.drawCircle(ui.Offset(9.0 + bellSwing, 5.2), 2.1, _paint);
    canvas.drawCircle(ui.Offset(9.0 + bellSwing, 5.2), 2.1, _outlinePaint);

    canvas.save();
    canvas.translate(10.8, -2.8 + chew * 0.9);

    _paint.color = const ui.Color(0xFF4B3A30);
    canvas.drawOval(const ui.Rect.fromLTWH(-5.6, -3.6, 4.6, 3.0), _paint);
    canvas.drawOval(const ui.Rect.fromLTWH(2.6, -3.6, 4.6, 3.0), _paint);
    _paint.color = const ui.Color(0xFFF2B6C1);
    canvas.drawOval(const ui.Rect.fromLTWH(3.2, -3.0, 3.0, 1.8), _paint);

    for (final hornX in const [-3.2, 2.2]) {
      final horn = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(hornX, -7.8, 2.5, 4.0),
        const ui.Radius.circular(1.2),
      );
      _paint.color = const ui.Color(0xFFEDE0C8);
      canvas.drawRRect(horn, _paint);
      canvas.drawRRect(horn, _outlinePaint);
    }

    final headRRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-4.2, -5.4, 10.8, 9.4),
      const ui.Radius.circular(4.2),
    );
    _paint.color = const ui.Color(0xFFFFFBF4);
    canvas.drawRRect(headRRect, _paint);
    _paint.color = const ui.Color(0xFF534136);
    canvas.drawOval(const ui.Rect.fromLTWH(-3.5, -5.0, 5.2, 4.2), _paint);
    canvas.drawRRect(headRRect, _outlinePaint);

    final muzzle = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(-2.6, 0.8 + chew * 0.45, 9.6, 4.8),
      const ui.Radius.circular(2.5),
    );
    _paint.color = const ui.Color(0xFFF7B9C4);
    canvas.drawRRect(muzzle, _paint);
    canvas.drawRRect(muzzle, _outlinePaint);
    _paint.color = const ui.Color(0xFF7B4A52);
    canvas.drawCircle(ui.Offset(0.2, 2.8 + chew * 0.45), 0.85, _paint);
    canvas.drawCircle(ui.Offset(4.2, 2.8 + chew * 0.45), 0.85, _paint);

    _drawEye(canvas, 0.0, -1.7, radius: 1.35);
    _drawEye(canvas, 4.2, -1.7, radius: 1.35);
    canvas.drawCircle(const ui.Offset(-1.4, 0.2), 1.2, _blushPaint);
    canvas.drawCircle(const ui.Offset(5.4, 0.2), 1.2, _blushPaint);
    canvas.restore();
  }

  void _drawSheep(ui.Canvas canvas, double stride) {
    final resting = _animationState == AnimalAnimationState.resting;
    final graze = _animationState == AnimalAnimationState.eating
        ? sin(_animationTimer * 10.0).abs() * 2.5
        : 0.0;

    if (!resting) {
      for (final leg in [
        (x: -6.0, phase: -stride * 1.9, far: true),
        (x: 3.6, phase: stride * 1.9, far: true),
        (x: -7.5, phase: stride * 1.9, far: false),
        (x: 2.1, phase: -stride * 1.9, far: false),
      ]) {
        final rect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(leg.x + leg.phase * 0.6, 4.6, 2.7, 6.8),
          const ui.Radius.circular(1.1),
        );
        _paint.color = leg.far
            ? const ui.Color(0xFF4A423C)
            : const ui.Color(0xFF6B5E54);
        canvas.drawRRect(rect, _paint);
        canvas.drawRRect(rect, _outlinePaint);
      }
    }

    const woolPuffs = [
      (x: -8.0, y: -1.4, r: 4.8),
      (x: -2.6, y: -3.9, r: 5.2),
      (x: 3.4, y: -3.0, r: 4.8),
      (x: -5.2, y: 2.4, r: 4.7),
      (x: 1.0, y: 2.7, r: 4.7),
      (x: 4.8, y: 0.8, r: 4.2),
      (x: -1.0, y: -0.2, r: 5.6),
    ];

    _paint.color = const ui.Color(0xFF5A4B40);
    for (final puff in woolPuffs) {
      canvas.drawCircle(ui.Offset(puff.x, puff.y), puff.r + 1.05, _paint);
    }

    _paint.color = const ui.Color(0xFFE7DFCF);
    for (final puff in woolPuffs) {
      canvas.drawCircle(ui.Offset(puff.x, puff.y), puff.r, _paint);
    }

    _paint.color = const ui.Color(0xFFFFFDF7);
    for (final puff in const [
      (x: -7.6, y: -2.0, r: 3.8),
      (x: -2.6, y: -4.4, r: 4.4),
      (x: 3.2, y: -3.5, r: 4.0),
      (x: -4.8, y: 1.2, r: 3.6),
      (x: 1.0, y: 1.4, r: 3.6),
      (x: -1.0, y: -0.9, r: 4.8),
    ]) {
      canvas.drawCircle(ui.Offset(puff.x, puff.y), puff.r, _paint);
    }

    canvas.save();
    canvas.translate(8.4, -0.8 + graze);

    _paint.color = const ui.Color(0xFFCBBBA9);
    canvas.drawOval(const ui.Rect.fromLTWH(-5.4, -1.8, 3.6, 2.7), _paint);
    canvas.drawOval(
      const ui.Rect.fromLTWH(-5.4, -1.8, 3.6, 2.7),
      _outlinePaint,
    );
    canvas.drawOval(const ui.Rect.fromLTWH(2.4, -1.8, 3.6, 2.7), _paint);
    canvas.drawOval(const ui.Rect.fromLTWH(2.4, -1.8, 3.6, 2.7), _outlinePaint);
    _paint.color = const ui.Color(0xFFF3BAC4);
    canvas.drawOval(const ui.Rect.fromLTWH(2.9, -1.2, 2.3, 1.5), _paint);

    final headRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-3.8, -3.6, 8.2, 7.8),
      const ui.Radius.circular(3.8),
    );
    _paint.color = const ui.Color(0xFFE0D1BF);
    canvas.drawRRect(headRect, _paint);
    canvas.drawRRect(headRect, _outlinePaint);

    _paint.color = const ui.Color(0xFF5A4B40);
    canvas.drawCircle(const ui.Offset(-1.1, -3.7), 3.1, _paint);
    canvas.drawCircle(const ui.Offset(1.4, -3.8), 3.1, _paint);
    _paint.color = const ui.Color(0xFFFFFDF7);
    canvas.drawCircle(const ui.Offset(-1.1, -3.7), 2.3, _paint);
    canvas.drawCircle(const ui.Offset(1.4, -3.8), 2.3, _paint);

    _drawEye(canvas, -1.1, -0.2, radius: 1.25);
    _drawEye(canvas, 2.1, -0.2, radius: 1.25);
    canvas.drawCircle(const ui.Offset(-2.1, 1.4), 1.1, _blushPaint);
    canvas.drawCircle(const ui.Offset(2.9, 1.4), 1.1, _blushPaint);

    _paint.color = const ui.Color(0xFF7B675A);
    canvas.drawCircle(const ui.Offset(0.5, 2.1), 0.95, _paint);
    canvas.restore();
  }

  void _drawDog(ui.Canvas canvas, double stride) {
    final resting = _animationState == AnimalAnimationState.resting;
    final chew =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 11.0).abs() * 2.6
        : 0.0;
    final tailWag =
        sin(
          _animationTimer *
              (_animationState == AnimalAnimationState.happy ? 18.0 : 8.0),
        ) *
        2.4;

    final tailPath = ui.Path()
      ..moveTo(-7.8, -1.5)
      ..quadraticBezierTo(-11.5, -5.5 + tailWag, -9.2, -7.0 + tailWag);
    _paint
      ..color = const ui.Color(0xFFC59663)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = ui.StrokeCap.round;
    canvas.drawPath(tailPath, _paint);
    _paint.style = ui.PaintingStyle.fill;

    if (!resting) {
      for (final leg in [
        (x: -5.2, phase: -stride * 2.0, far: true),
        (x: 2.8, phase: stride * 2.0, far: true),
        (x: -6.4, phase: stride * 2.0, far: false),
        (x: 1.6, phase: -stride * 2.0, far: false),
      ]) {
        final rect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(leg.x + leg.phase * 0.6, 3.0, 2.4, 5.8),
          const ui.Radius.circular(1.0),
        );
        _paint.color = leg.far
            ? const ui.Color(0xFFB38252)
            : const ui.Color(0xFFD7A977);
        canvas.drawRRect(rect, _paint);
        canvas.drawRRect(rect, _outlinePaint);
      }
    }

    final bodyRRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-8.5, -3.5, 14.5, 8.2),
      const ui.Radius.circular(4.0),
    );
    _paint.color = const ui.Color(0xFFD7A977);
    canvas.drawRRect(bodyRRect, _paint);
    canvas.drawRRect(bodyRRect, _outlinePaint);

    _paint.color = const ui.Color(0xFFE53935);
    canvas.drawRect(const ui.Rect.fromLTWH(3.4, -2.5, 2.5, 5.6), _paint);

    canvas.save();
    canvas.translate(6.6, -2.8 + chew);
    final headRRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-3.6, -3.8, 7.8, 7.2),
      const ui.Radius.circular(3.2),
    );
    _paint.color = const ui.Color(0xFFD7A977);
    canvas.drawRRect(headRRect, _paint);
    canvas.drawRRect(headRRect, _outlinePaint);

    _paint.color = const ui.Color(0xFF8D5E3C);
    canvas.drawOval(const ui.Rect.fromLTWH(-4.6, -2.2, 2.6, 4.6), _paint);

    _paint.color = const ui.Color(0xFFF3DEC3);
    canvas.drawOval(const ui.Rect.fromLTWH(0.8, -0.4, 4.2, 3.2), _paint);
    _paint.color = const ui.Color(0xFF2B2118);
    canvas.drawCircle(const ui.Offset(4.2, 0.5), 1.0, _paint);

    _drawEye(canvas, 1.4, -1.4, radius: 1.15);
    canvas.restore();
  }

  void _drawCat(ui.Canvas canvas, double stride) {
    final resting = _animationState == AnimalAnimationState.resting;
    final nibble =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 12.0).abs() * 2.4
        : 0.0;
    final tailSwish = sin(_animationTimer * 4.5) * 2.2;

    final tailPath = ui.Path()
      ..moveTo(-6.5, 0.0)
      ..quadraticBezierTo(-10.5, -2.5 + tailSwish, -9.5, -6.5 + tailSwish);
    _paint
      ..color = const ui.Color(0xFF4F545C)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = ui.StrokeCap.round;
    canvas.drawPath(tailPath, _paint);
    _paint.style = ui.PaintingStyle.fill;

    if (!resting) {
      for (final leg in [
        (x: -4.4, phase: -stride * 1.8, far: true),
        (x: 2.0, phase: stride * 1.8, far: true),
        (x: -5.4, phase: stride * 1.8, far: false),
        (x: 1.0, phase: -stride * 1.8, far: false),
      ]) {
        final rect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(leg.x + leg.phase * 0.5, 2.4, 2.0, 5.2),
          const ui.Radius.circular(1.0),
        );
        _paint.color = leg.far
            ? const ui.Color(0xFF3A3E44)
            : const ui.Color(0xFF595F68);
        canvas.drawRRect(rect, _paint);
        canvas.drawRRect(rect, _outlinePaint);
      }
    }

    final bodyRRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-7.0, -3.0, 11.8, 6.8),
      const ui.Radius.circular(3.4),
    );
    _paint.color = const ui.Color(0xFF4F545C);
    canvas.drawRRect(bodyRRect, _paint);
    canvas.drawRRect(bodyRRect, _outlinePaint);

    _paint.color = const ui.Color(0xFF26A69A);
    canvas.drawRect(const ui.Rect.fromLTWH(2.4, -2.0, 2.0, 4.6), _paint);

    canvas.save();
    canvas.translate(5.2, -2.2 + nibble);

    final earLeft = ui.Path()
      ..moveTo(-2.8, -2.2)
      ..lineTo(-1.8, -5.8)
      ..lineTo(0.0, -2.8)
      ..close();
    final earRight = ui.Path()
      ..moveTo(0.4, -2.8)
      ..lineTo(2.4, -5.8)
      ..lineTo(3.2, -2.2)
      ..close();
    _paint.color = const ui.Color(0xFF4F545C);
    canvas.drawPath(earLeft, _paint);
    canvas.drawPath(earRight, _paint);
    canvas.drawPath(earLeft, _outlinePaint);
    canvas.drawPath(earRight, _outlinePaint);

    final headRRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-3.2, -3.4, 6.8, 6.2),
      const ui.Radius.circular(3.0),
    );
    canvas.drawRRect(headRRect, _paint);
    canvas.drawRRect(headRRect, _outlinePaint);

    _paint.color = const ui.Color(0xFFF48FB1);
    canvas.drawCircle(const ui.Offset(1.8, 0.6), 0.7, _paint);
    _drawEye(
      canvas,
      0.8,
      -0.8,
      radius: 1.15,
      irisColor: const ui.Color(0xFFFFD54F),
    );
    canvas.restore();
  }

  void _drawRooster(ui.Canvas canvas, double stride) {
    final resting = _animationState == AnimalAnimationState.resting;
    final peck =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 12.0).abs() * 4.0
        : 0.0;

    if (!resting) {
      _paint
        ..color = const ui.Color(0xFFE8841E)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawLine(
        ui.Offset(-2.0 + stride * 1.4, 4.5),
        ui.Offset(-2.0 + stride * 1.4, 8.8),
        _paint,
      );
      canvas.drawLine(
        ui.Offset(2.0 - stride * 1.4, 4.5),
        ui.Offset(2.0 - stride * 1.4, 8.8),
        _paint,
      );
      _paint.style = ui.PaintingStyle.fill;
    }

    // Iridescent tail plumes
    for (final plume in [
      (color: const ui.Color(0xFF1B5E20), dx: -8.5, dy: -6.5),
      (color: const ui.Color(0xFF00695C), dx: -10.0, dy: -4.2),
      (color: const ui.Color(0xFFD84315), dx: -8.0, dy: -2.0),
    ]) {
      final path = ui.Path()
        ..moveTo(-4.0, 0.5)
        ..quadraticBezierTo(plume.dx, plume.dy - 2.0, plume.dx - 1.5, plume.dy);
      _paint
        ..color = plume.color
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = ui.StrokeCap.round;
      canvas.drawPath(path, _paint);
    }
    _paint.style = ui.PaintingStyle.fill;

    final bodyRect = const ui.Rect.fromLTWH(-6.4, -2.5, 12.6, 8.8);
    _paint.color = const ui.Color(0xFFC85A32);
    canvas.drawOval(bodyRect, _paint);
    _paint.color = const ui.Color(0xFFE9964B);
    canvas.drawOval(const ui.Rect.fromLTWH(-4.0, -1.6, 7.6, 4.6), _paint);
    canvas.drawOval(bodyRect, _outlinePaint);

    canvas.save();
    canvas.translate(5.0, -3.5 + peck);
    _paint.color = const ui.Color(0xFFF5D799);
    canvas.drawCircle(ui.Offset.zero, 3.6, _paint);
    canvas.drawCircle(ui.Offset.zero, 3.6, _outlinePaint);

    // Tall crimson comb & wattle
    _paint.color = const ui.Color(0xFFD32F2F);
    canvas.drawCircle(const ui.Offset(-0.8, -4.0), 1.6, _paint);
    canvas.drawCircle(const ui.Offset(0.8, -4.4), 1.8, _paint);
    canvas.drawCircle(const ui.Offset(2.1, -3.5), 1.3, _paint);
    canvas.drawCircle(const ui.Offset(2.2, 2.4), 1.3, _paint);

    final beak = ui.Path()
      ..moveTo(3.0, -0.6)
      ..lineTo(6.0, 0.5)
      ..lineTo(3.0, 1.5)
      ..close();
    _paint.color = const ui.Color(0xFFF9A825);
    canvas.drawPath(beak, _paint);
    canvas.drawPath(beak, _outlinePaint);
    _drawEye(canvas, 1.2, -1.0, radius: 1.05);
    canvas.restore();
  }

  void _drawChick(ui.Canvas canvas, double stride) {
    final peck =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 14.0).abs() * 2.5
        : 0.0;
    _paint
      ..color = const ui.Color(0xFFEF8C22)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawLine(
      ui.Offset(-1.4 + stride, 3.2),
      ui.Offset(-1.4 + stride, 5.8),
      _paint,
    );
    canvas.drawLine(
      ui.Offset(1.4 - stride, 3.2),
      ui.Offset(1.4 - stride, 5.8),
      _paint,
    );
    _paint.style = ui.PaintingStyle.fill;

    _paint.color = const ui.Color(0xFFFFE066);
    canvas.drawOval(const ui.Rect.fromLTWH(-4.8, -2.0, 8.8, 6.4), _paint);
    canvas.drawOval(
      const ui.Rect.fromLTWH(-4.8, -2.0, 8.8, 6.4),
      _outlinePaint,
    );

    canvas.save();
    canvas.translate(2.6, -2.4 + peck);
    _paint.color = const ui.Color(0xFFFFEA85);
    canvas.drawCircle(ui.Offset.zero, 3.1, _paint);
    canvas.drawCircle(ui.Offset.zero, 3.1, _outlinePaint);
    final beak = ui.Path()
      ..moveTo(2.6, -0.4)
      ..lineTo(4.8, 0.3)
      ..lineTo(2.6, 1.0)
      ..close();
    _paint.color = const ui.Color(0xFFFB8C00);
    canvas.drawPath(beak, _paint);
    _drawEye(canvas, 1.0, -0.6, radius: 0.95);
    canvas.restore();
  }

  void _drawGoat(ui.Canvas canvas, double stride) {
    final resting = _animationState == AnimalAnimationState.resting;
    final dip =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 10.0).abs() * 3.8
        : 0.0;

    // Short perky tail
    final tail = ui.Path()
      ..moveTo(-8.2, -1.5)
      ..lineTo(-10.8, -4.5)
      ..lineTo(-8.0, -3.5)
      ..close();
    _paint.color = const ui.Color(0xFFECE2D0);
    canvas.drawPath(tail, _paint);
    canvas.drawPath(tail, _outlinePaint);

    if (!resting) {
      for (final leg in [
        (x: -6.2, phase: -stride * 2.0, far: true),
        (x: 3.4, phase: stride * 2.0, far: true),
        (x: -7.2, phase: stride * 2.0, far: false),
        (x: 2.4, phase: -stride * 2.0, far: false),
      ]) {
        final rect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(leg.x + leg.phase * 0.6, 3.2, 2.4, 6.8),
          const ui.Radius.circular(1.0),
        );
        _paint.color = leg.far
            ? const ui.Color(0xFF9E8B78)
            : const ui.Color(0xFFC2AE99);
        canvas.drawRRect(rect, _paint);
        canvas.drawRRect(rect, _outlinePaint);
      }
    }

    final bodyRRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-9.2, -4.2, 16.4, 9.4),
      const ui.Radius.circular(4.2),
    );
    _paint.color = const ui.Color(0xFFF3E8D6);
    canvas.drawRRect(bodyRRect, _paint);
    _paint.color = const ui.Color(0xFFBC9E82);
    canvas.drawOval(const ui.Rect.fromLTWH(-4.5, -3.2, 7.0, 5.2), _paint);
    canvas.drawRRect(bodyRRect, _outlinePaint);

    canvas.save();
    canvas.translate(7.2, -3.4 + dip);
    // Curved horns
    _paint
      ..color = const ui.Color(0xFF7D6652)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = ui.StrokeCap.round;
    canvas.drawArc(
      const ui.Rect.fromLTWH(-3.0, -7.2, 5.0, 5.0),
      pi * 0.9,
      pi * 0.9,
      false,
      _paint,
    );
    _paint.style = ui.PaintingStyle.fill;

    // Beard
    final beard = ui.Path()
      ..moveTo(1.5, 2.4)
      ..lineTo(2.4, 5.4)
      ..lineTo(3.6, 2.2)
      ..close();
    _paint.color = const ui.Color(0xFFD7C8B6);
    canvas.drawPath(beard, _paint);

    final head = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-3.6, -3.2, 8.2, 6.2),
      const ui.Radius.circular(2.6),
    );
    _paint.color = const ui.Color(0xFFF3E8D6);
    canvas.drawRRect(head, _paint);
    canvas.drawRRect(head, _outlinePaint);
    _drawEye(canvas, 1.4, -0.8, radius: 1.15);
    canvas.restore();
  }

  void _drawDuck(ui.Canvas canvas, double stride) {
    final resting = _animationState == AnimalAnimationState.resting;
    final dip =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 11.0).abs() * 3.6
        : 0.0;

    if (!resting) {
      _paint
        ..color = const ui.Color(0xFFEF6C00)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawLine(
        ui.Offset(-1.6 + stride * 1.4, 3.6),
        ui.Offset(-1.6 + stride * 1.4, 7.2),
        _paint,
      );
      canvas.drawLine(
        ui.Offset(1.8 - stride * 1.4, 3.6),
        ui.Offset(1.8 - stride * 1.4, 7.2),
        _paint,
      );
      _paint.style = ui.PaintingStyle.fill;
    }

    final bodyRect = const ui.Rect.fromLTWH(-7.2, -2.2, 12.8, 7.2);
    _paint.color = const ui.Color(0xFFFFFFFF);
    canvas.drawOval(bodyRect, _paint);
    _paint.color = const ui.Color(0xFFE0ECEF);
    canvas.drawOval(const ui.Rect.fromLTWH(-4.6, -1.2, 7.2, 4.0), _paint);
    canvas.drawOval(bodyRect, _outlinePaint);

    canvas.save();
    canvas.translate(4.6, -3.6 + dip);
    _paint.color = const ui.Color(0xFF2E7D32);
    canvas.drawCircle(ui.Offset.zero, 3.2, _paint);
    canvas.drawCircle(ui.Offset.zero, 3.2, _outlinePaint);

    // Orange duck bill
    final bill = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(2.2, -0.5, 4.2, 2.2),
      const ui.Radius.circular(1.0),
    );
    _paint.color = const ui.Color(0xFFFF8F00);
    canvas.drawRRect(bill, _paint);
    canvas.drawRRect(bill, _outlinePaint);
    _drawEye(canvas, 1.0, -0.9, radius: 1.0);
    canvas.restore();
  }

  void _drawRabbit(ui.Canvas canvas, double stride) {
    final hop = _animationState == AnimalAnimationState.walking
        ? -stride.abs() * 2.2
        : 0.0;
    final dip =
        (_animationState == AnimalAnimationState.eating ||
            _animationState == AnimalAnimationState.drinking)
        ? sin(_animationTimer * 13.0).abs() * 2.4
        : 0.0;

    canvas.save();
    canvas.translate(0, hop);

    // Cotton puff tail
    _paint.color = const ui.Color(0xFFFFFFFF);
    canvas.drawCircle(const ui.Offset(-6.8, 0.2), 2.3, _paint);
    canvas.drawCircle(const ui.Offset(-6.8, 0.2), 2.3, _outlinePaint);

    final body = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-6.0, -2.2, 10.2, 6.8),
      const ui.Radius.circular(3.4),
    );
    _paint.color = const ui.Color(0xFFEAD7C5);
    canvas.drawRRect(body, _paint);
    canvas.drawRRect(body, _outlinePaint);

    canvas.save();
    canvas.translate(3.8, -2.0 + dip);
    // Tall bunny ears
    for (final earX in <double>[-1.4, 0.8]) {
      final ear = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(earX, -7.8, 2.0, 6.2),
        const ui.Radius.circular(1.0),
      );
      _paint.color = const ui.Color(0xFFEAD7C5);
      canvas.drawRRect(ear, _paint);
      canvas.drawRRect(ear, _outlinePaint);
      _paint.color = const ui.Color(0xFFF48FB1);
      canvas.drawRect(ui.Rect.fromLTWH(earX + 0.5, -6.8, 1.0, 4.0), _paint);
    }

    final head = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-3.0, -2.8, 6.4, 5.6),
      const ui.Radius.circular(2.8),
    );
    _paint.color = const ui.Color(0xFFF3E4D5);
    canvas.drawRRect(head, _paint);
    canvas.drawRRect(head, _outlinePaint);
    _paint.color = const ui.Color(0xFFF06292);
    canvas.drawCircle(const ui.Offset(2.4, 0.4), 0.8, _paint);
    _drawEye(canvas, 1.0, -0.7, radius: 1.05);
    canvas.restore();

    canvas.restore();
  }
}
