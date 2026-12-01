import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'animal_data.dart';

/// Procedurally drawn animal component.
///
/// Renders farm animals and pets using canvas drawing. Supports idle,
/// walking, and (for pets) following-player behaviors.
class AnimalComponent extends PositionComponent {
  AnimalComponent({
    required this.animalData,
    required this.state,
    this.wanderTimer = 0.0,
    this.wanderInterval = 3.0,
  }) : super(size: Vector2.all(14.0));

  final AnimalData animalData;
  AnimalState state;

  double wanderTimer;
  final double wanderInterval;

  Vector2? _wanderTarget;
  final Vector2 _velocity = Vector2.zero();
  Vector2? _followTarget;

  AnimalAnimationState _animationState = AnimalAnimationState.idle;
  double _animationTimer = 0.0;

  AnimalAnimationState get animationState => _animationState;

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
    _wanderTarget = target;
  }

  void clearWanderTarget() {
    _wanderTarget = null;
  }

  @override
  void update(double dt) {
    super.update(dt);

    _animationTimer += dt;

    // Determine movement target
    Vector2? target;
    if (_followTarget != null && state.isFollowingPlayer) {
      target = _followTarget;
    } else if (_wanderTarget != null) {
      target = _wanderTarget;
    }

    if (target != null) {
      final diff = target - position;
      final distance = diff.length;
      if (distance > 4.0) {
        final dir = diff.clone()..normalize();
        _velocity.setFrom(dir);
        _velocity.scale(animalData.walkSpeed);
        final movement = _velocity.clone()..scale(dt);
        position.add(movement);
        _animationState = AnimalAnimationState.walking;
      } else {
        position.setValues(target.x, target.y);
        _velocity.setZero();
        _animationState = AnimalAnimationState.idle;
        _wanderTarget = null;
      }
    } else {
      _velocity.setZero();
      _animationState = AnimalAnimationState.idle;
    }
  }

  /// Updates wandering behavior. Called periodically to pick a new
  /// wander target within range of the animal's home.
  void updateWander(double dt, Vector2 homePosition) {
    wanderTimer += dt;
    if (wanderTimer >= wanderInterval) {
      wanderTimer = 0.0;
      if (_wanderTarget == null && _followTarget == null) {
        // Pick a random point near home
        final angle = _animationTimer * 2.0;
        final offset = Vector2(
          homePosition.x + sin(angle * 37.0) * animalData.wanderRange * 0.5,
          homePosition.y + cos(angle * 53.0) * animalData.wanderRange * 0.5,
        );
        _wanderTarget = offset;
      }
    }
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();
    final size = 3.0;
    final cx = size * 2;
    final cy = size * 2;

    switch (animalData.type) {
      case AnimalType.chicken:
        _drawChicken(canvas, paint, size, cx, cy);
      case AnimalType.cow:
        _drawCow(canvas, paint, size, cx, cy);
      case AnimalType.sheep:
        _drawSheep(canvas, paint, size, cx, cy);
      case AnimalType.dog:
        _drawDog(canvas, paint, size, cx, cy);
      case AnimalType.cat:
        _drawCat(canvas, paint, size, cx, cy);
    }
  }

  void _drawChicken(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    // Body
    paint.color = const ui.Color(0xFFF5F5F5);
    canvas.drawOval(
      ui.Rect.fromLTWH(
        cx - size * 0.8,
        cy - size * 0.5,
        size * 1.6,
        size * 1.2,
      ),
      paint,
    );
    // Head
    paint.color = const ui.Color(0xFFFFE0B2);
    canvas.drawCircle(ui.Offset(cx + size * 0.8, cy - size), size * 0.5, paint);
    // Comb
    paint.color = const ui.Color(0xFFE53935);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx + size * 0.6,
        cy - size * 1.3,
        size * 0.4,
        size * 0.4,
      ),
      paint,
    );
    // Legs
    paint.color = const ui.Color(0xFFFFA726);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - size * 0.4,
        cy + size * 0.6,
        size * 0.2,
        size * 0.6,
      ),
      paint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx + size * 0.2,
        cy + size * 0.6,
        size * 0.2,
        size * 0.6,
      ),
      paint,
    );
  }

  void _drawCow(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    // Body
    paint.color = const ui.Color(0xFFFFFFFF);
    canvas.drawOval(
      ui.Rect.fromLTWH(
        cx - size * 1.0,
        cy - size * 0.6,
        size * 2.0,
        size * 1.4,
      ),
      paint,
    );
    // Spots
    paint.color = const ui.Color(0xFFE0E0E0);
    canvas.drawCircle(
      ui.Offset(cx - size * 0.4, cy - size * 0.2),
      size * 0.3,
      paint,
    );
    canvas.drawCircle(
      ui.Offset(cx + size * 0.4, cy + size * 0.2),
      size * 0.3,
      paint,
    );
    // Head
    paint.color = const ui.Color(0xFFFFFFFF);
    canvas.drawCircle(
      ui.Offset(cx + size * 1.0, cy - size * 0.2),
      size * 0.6,
      paint,
    );
    // Legs
    paint.color = const ui.Color(0xFFBDBDBD);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - size * 0.6,
        cy + size * 0.7,
        size * 0.2,
        size * 0.8,
      ),
      paint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx + size * 0.4,
        cy + size * 0.7,
        size * 0.2,
        size * 0.8,
      ),
      paint,
    );
  }

  void _drawSheep(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    // Woolly body
    paint.color = const ui.Color(0xFFFFFFFF);
    canvas.drawCircle(ui.Offset(cx, cy), size * 1.0, paint);
    canvas.drawCircle(
      ui.Offset(cx - size * 0.6, cy - size * 0.3),
      size * 0.8,
      paint,
    );
    canvas.drawCircle(
      ui.Offset(cx + size * 0.6, cy - size * 0.3),
      size * 0.8,
      paint,
    );
    // Face
    paint.color = const ui.Color(0xFFE0E0E0);
    canvas.drawCircle(ui.Offset(cx, cy + size * 0.6), size * 0.5, paint);
    // Legs
    paint.color = const ui.Color(0xFFBDBDBD);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - size * 0.6,
        cy + size * 0.8,
        size * 0.2,
        size * 0.6,
      ),
      paint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx + size * 0.4,
        cy + size * 0.8,
        size * 0.2,
        size * 0.6,
      ),
      paint,
    );
  }

  void _drawDog(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    // Body
    paint.color = const ui.Color(0xFFD7CCC8);
    canvas.drawOval(
      ui.Rect.fromLTWH(
        cx - size * 0.9,
        cy - size * 0.5,
        size * 1.8,
        size * 1.0,
      ),
      paint,
    );
    // Head
    paint.color = const ui.Color(0xFFD7CCC8);
    canvas.drawCircle(
      ui.Offset(cx + size * 0.9, cy - size * 0.3),
      size * 0.6,
      paint,
    );
    // Ear
    paint.color = const ui.Color(0xFF8D6E63);
    canvas.drawCircle(
      ui.Offset(cx + size * 0.9, cy - size * 0.9),
      size * 0.4,
      paint,
    );
    // Legs
    paint.color = const ui.Color(0xFF8D6E63);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - size * 0.5,
        cy + size * 0.4,
        size * 0.2,
        size * 0.7,
      ),
      paint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx + size * 0.3,
        cy + size * 0.4,
        size * 0.2,
        size * 0.7,
      ),
      paint,
    );
    // Tail
    paint.color = const ui.Color(0xFFD7CCC8);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - size * 0.9,
        cy - size * 0.2,
        size * 0.4,
        size * 0.3,
      ),
      paint,
    );
  }

  void _drawCat(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    // Body
    paint.color = const ui.Color(0xFF424242);
    canvas.drawOval(
      ui.Rect.fromLTWH(
        cx - size * 0.7,
        cy - size * 0.4,
        size * 1.4,
        size * 0.8,
      ),
      paint,
    );
    // Head
    paint.color = const ui.Color(0xFF424242);
    canvas.drawCircle(
      ui.Offset(cx + size * 0.7, cy - size * 0.2),
      size * 0.5,
      paint,
    );
    // Ears
    paint.color = const ui.Color(0xFF424242);
    canvas.drawCircle(
      ui.Offset(cx + size * 0.5, cy - size * 0.7),
      size * 0.25,
      paint,
    );
    canvas.drawCircle(
      ui.Offset(cx + size * 0.9, cy - size * 0.7),
      size * 0.25,
      paint,
    );
    // Legs
    paint.color = const ui.Color(0xFF616161);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - size * 0.4,
        cy + size * 0.3,
        size * 0.2,
        size * 0.6,
      ),
      paint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx + size * 0.2,
        cy + size * 0.3,
        size * 0.2,
        size * 0.6,
      ),
      paint,
    );
  }
}

/// Animation states for an animal.
enum AnimalAnimationState {
  /// Animal is standing still.
  idle,

  /// Animal is walking.
  walking,
}
