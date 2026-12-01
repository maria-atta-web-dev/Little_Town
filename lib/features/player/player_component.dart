import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'player_model.dart';

/// Procedurally drawn player character component.
///
/// The player is rendered using original pixel-style artwork drawn directly
/// to the canvas. No external image assets are required. The character
/// supports idle and walking animations in four cardinal directions.
class PlayerComponent extends PositionComponent {
  PlayerComponent({required PlayerConfig config}) : _config = config;

  final PlayerConfig _config;

  PlayerAnimationState _state = PlayerAnimationState.idle;
  PlayerDirection _direction = PlayerDirection.down;

  double _animationTimer = 0.0;
  double _toolUseTimer = 0.0;

  /// Current animation state.
  PlayerAnimationState get state => _state;

  /// Current facing direction.
  PlayerDirection get direction => _direction;

  /// Sets the animation state and direction from movement input.
  void updateFromInput(MovementInput input) {
    _direction = _directionFromVector(input.direction);
    _state = input.isMoving
        ? PlayerAnimationState.walking
        : PlayerAnimationState.idle;
  }

  /// Begins the tool-use animation.
  void useTool() {
    _state = PlayerAnimationState.toolUse;
    _toolUseTimer = 0.0;
  }

  PlayerDirection _directionFromVector(Vector2? v) {
    if (v == null || v.length < 0.2) {
      return _direction;
    }
    final absX = v.x.abs();
    final absY = v.y.abs();
    if (absY > absX) {
      return v.y > 0 ? PlayerDirection.down : PlayerDirection.up;
    }
    return v.x > 0 ? PlayerDirection.right : PlayerDirection.left;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_state == PlayerAnimationState.toolUse) {
      _toolUseTimer += dt;
      if (_toolUseTimer >= _config.animationSpeed * 2) {
        _state = PlayerAnimationState.idle;
        _toolUseTimer = 0.0;
      }
    } else if (_state == PlayerAnimationState.walking) {
      _animationTimer += dt;
    } else {
      _animationTimer = 0.0;
      _toolUseTimer = 0.0;
    }
  }

  int get _walkFrame {
    return (_animationTimer / _config.animationSpeed).floor() % 4;
  }

  int get _toolUseFrame {
    return (_toolUseTimer / (_config.animationSpeed * 2)).floor() % 3;
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();
    final size = _config.pixelSize;
    final cx = size * 2;
    final cy = size * 2;

    switch (_state) {
      case PlayerAnimationState.idle:
        _drawIdle(canvas, paint, size, cx, cy);
      case PlayerAnimationState.walking:
        _drawWalking(canvas, paint, size, cx, cy);
      case PlayerAnimationState.toolUse:
        _drawToolUse(canvas, paint, size, cx, cy);
    }
  }

  void _drawIdle(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    _drawHead(canvas, paint, size, cx, cy - size);
    _drawBody(canvas, paint, size, cx, cy);
    _drawArms(canvas, paint, size, cx, cy, idle: true);
    _drawLegs(canvas, paint, size, cx, cy, frame: 0);
  }

  void _drawWalking(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    final frame = _walkFrame;
    final legOffset = frame.isEven ? -size : size;
    final armOffset = frame.isEven ? size : -size;

    _drawHead(canvas, paint, size, cx, cy - size);
    _drawBody(canvas, paint, size, cx, cy);
    _drawArms(canvas, paint, size, cx, cy, offset: armOffset);
    _drawLegs(canvas, paint, size, cx, cy, offset: legOffset, frame: frame);
  }

  void _drawToolUse(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    final frame = _toolUseFrame;
    final swingOffset = frame == 0
        ? 0.0
        : (frame == 1 ? size * 1.5 : size * 0.75);

    _drawHead(canvas, paint, size, cx, cy - size);
    _drawBody(canvas, paint, size, cx, cy);

    paint.color = const ui.Color(0xFFEAC6A6);
    final toolLength = size * 2.5;
    final toolWidth = size * 0.7;

    switch (_direction) {
      case PlayerDirection.down:
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - toolWidth / 2, cy, toolWidth, toolLength),
          paint,
        );
        paint.color = const ui.Color(0xFF7A5C4A);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - toolWidth / 2,
            cy + toolLength - size,
            toolWidth,
            size,
          ),
          paint,
        );
      case PlayerDirection.up:
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - toolWidth / 2,
            cy - toolLength,
            toolWidth,
            toolLength,
          ),
          paint,
        );
        paint.color = const ui.Color(0xFF7A5C4A);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - toolWidth / 2,
            cy - toolLength,
            toolWidth,
            size,
          ),
          paint,
        );
      case PlayerDirection.left:
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - toolLength,
            cy - toolWidth / 2,
            toolLength,
            toolWidth,
          ),
          paint,
        );
        paint.color = const ui.Color(0xFF7A5C4A);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - toolLength,
            cy - toolWidth / 2,
            size,
            toolWidth,
          ),
          paint,
        );
      case PlayerDirection.right:
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx + size,
            cy - toolWidth / 2,
            toolLength,
            toolWidth,
          ),
          paint,
        );
        paint.color = const ui.Color(0xFF7A5C4A);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx + size + toolLength - size,
            cy - toolWidth / 2,
            size,
            toolWidth,
          ),
          paint,
        );
    }

    _drawLegs(canvas, paint, size, cx, cy, frame: frame);
  }

  void _drawHead(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    paint.color = const ui.Color(0xFFEAC6A6);
    final head = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(cx - size, cy - size * 2, size * 2, size * 2),
      const ui.Radius.circular(2.0),
    );
    canvas.drawRRect(head, paint);
  }

  void _drawBody(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    paint.color = const ui.Color(0xFF7A5C4A);
    final body = ui.Rect.fromLTWH(cx - size, cy - size, size * 2, size * 2);
    canvas.drawRect(body, paint);
  }

  void _drawArms(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy, {
    double offset = 0,
    bool idle = false,
  }) {
    paint.color = const ui.Color(0xFFEAC6A6);
    final armHeight = size * 1.5;
    final armWidth = size * 0.8;

    switch (_direction) {
      case PlayerDirection.down:
      case PlayerDirection.up:
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - size * 1.8 - armWidth + offset,
            cy - size,
            armWidth,
            armHeight,
          ),
          paint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx + size * 1.0 - offset,
            cy - size,
            armWidth,
            armHeight,
          ),
          paint,
        );
      case PlayerDirection.left:
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - size * 2,
            cy - armHeight / 2,
            armHeight,
            armWidth,
          ),
          paint,
        );
      case PlayerDirection.right:
        canvas.drawRect(
          ui.Rect.fromLTWH(cx + size, cy - armHeight / 2, armHeight, armWidth),
          paint,
        );
    }
  }

  void _drawLegs(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy, {
    double offset = 0,
    int frame = 0,
  }) {
    paint.color = const ui.Color(0xFF2B3A5A);

    switch (_direction) {
      case PlayerDirection.down:
      case PlayerDirection.up:
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - size + offset, cy, size, size * 1.5),
          paint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx + offset, cy, size, size * 1.5),
          paint,
        );
      case PlayerDirection.left:
      case PlayerDirection.right:
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - size / 2, cy + offset, size * 1.5, size),
          paint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx + size / 2, cy + offset, size * 1.5, size),
          paint,
        );
    }
  }
}
