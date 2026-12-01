import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:vector_math/vector_math.dart';

import 'npc_data.dart';

/// Procedurally drawn NPC character component.
///
/// Renders an original pixel-style villager using canvas drawing. No external
/// image assets are required. Supports idle and walking animations in four
/// cardinal directions, plus a simple talk animation.
class NPCComponent extends PositionComponent {
  NPCComponent({
    required this.npcData,
    this.walkSpeed = 60.0,
    this.pixelSize = 3.0,
  }) : super(size: Vector2.all(16.0));

  /// Data definition for this NPC.
  final NPCData npcData;

  /// Movement speed in logical pixels per second.
  final double walkSpeed;

  /// Size of each pixel block in procedural artwork.
  final double pixelSize;

  NPCAnimationState _state = NPCAnimationState.idle;
  NPCDirection _direction = NPCDirection.down;

  double _animationTimer = 0.0;

  /// Current animation state.
  NPCAnimationState get state => _state;

  /// Current facing direction.
  NPCDirection get direction => _direction;

  /// Unique NPC identifier.
  String get id => npcData.id;

  /// Display name.
  String get name => npcData.name;

  /// World-space hitbox for collision and interaction range checks.
  ui.Rect get hitbox {
    final hw = size.x / 2;
    final hh = size.y / 2;
    return ui.Rect.fromLTWH(position.x - hw, position.y - hh, size.x, size.y);
  }

  /// Sets movement target and starts walking.
  void setTarget(Vector2 target) {
    _target = target;
    _state = NPCAnimationState.walking;
  }

  /// Stops movement and returns to idle.
  void stop() {
    _state = NPCAnimationState.idle;
    _velocity.setZero();
  }

  /// Begins the talk animation briefly.
  void talk() {
    _state = NPCAnimationState.talking;
    _talkTimer = 0.0;
  }

  Vector2? _target;
  final Vector2 _velocity = Vector2.zero();
  double _talkTimer = 0.0;

  @override
  void update(double dt) {
    super.update(dt);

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
      final diff = _target! - position;
      final distance = diff.length;
      if (distance > 4.0) {
        final dir = diff.clone()..normalize();
        _velocity.setFrom(dir);
        _velocity.scale(walkSpeed);
        _direction = _directionFromVector(dir);
        final movement = _velocity.clone()..scale(dt);
        position.add(movement);
        _state = NPCAnimationState.walking;
        _animationTimer += dt;
      } else {
        position.setValues(_target!.x, _target!.y);
        _target = null;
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

  int get _walkFrame {
    return (_animationTimer / 0.15).floor() % 4;
  }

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

    final paint = ui.Paint();
    final size = pixelSize;
    final cx = size * 2;
    final cy = size * 2;

    switch (_state) {
      case NPCAnimationState.idle:
        _drawIdle(canvas, paint, size, cx, cy);
      case NPCAnimationState.walking:
        _drawWalking(canvas, paint, size, cx, cy);
      case NPCAnimationState.talking:
        _drawTalking(canvas, paint, size, cx, cy);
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

  void _drawTalking(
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

    // Speech bubble indicator above head
    paint.color = const ui.Color(0xFFFFFF00);
    final bubbleY = cy - size * 3.5;
    canvas.drawOval(
      ui.Rect.fromLTWH(cx - size * 1.5, bubbleY, size * 3, size * 1.5),
      paint,
    );
    paint.color = const ui.Color(0xFF000000);
    canvas.drawArc(
      ui.Rect.fromLTWH(cx - size, bubbleY + size * 0.5, size * 2, size * 1),
      0,
      3.14159,
      false,
      paint,
    );
  }

  void _drawHead(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    paint.color = _skinColor;
    final head = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(cx - size, cy - size * 2, size * 2, size * 2),
      const ui.Radius.circular(2.0),
    );
    canvas.drawRRect(head, paint);

    // Hair
    paint.color = _hairColor;
    canvas.drawRect(
      ui.Rect.fromLTWH(cx - size, cy - size * 2, size * 2, size * 0.8),
      paint,
    );
  }

  void _drawBody(
    ui.Canvas canvas,
    ui.Paint paint,
    double size,
    double cx,
    double cy,
  ) {
    paint.color = _clothingColor;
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
    paint.color = _skinColor;
    final armHeight = size * 1.5;
    final armWidth = size * 0.8;

    switch (_direction) {
      case NPCDirection.down:
      case NPCDirection.up:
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
      case NPCDirection.left:
        canvas.drawRect(
          ui.Rect.fromLTWH(
            cx - size * 2,
            cy - armHeight / 2,
            armHeight,
            armWidth,
          ),
          paint,
        );
      case NPCDirection.right:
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
      case NPCDirection.down:
      case NPCDirection.up:
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - size + offset, cy, size, size * 1.5),
          paint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx + offset, cy, size, size * 1.5),
          paint,
        );
      case NPCDirection.left:
      case NPCDirection.right:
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

  ui.Color get _skinColor {
    switch (npcData.personality) {
      case NPCPersonality.cheerful:
        return const ui.Color(0xFFEAC6A6);
      case NPCPersonality.gruff:
        return const ui.Color(0xFFD4A373);
      case NPCPersonality.gentle:
        return const ui.Color(0xFFEAC6A6);
      case NPCPersonality.curious:
        return const ui.Color(0xFFD4A373);
      case NPCPersonality.calm:
        return const ui.Color(0xFFEAC6A6);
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
      case NPCRole.resident:
        return const ui.Color(0xFF7B1FA2);
    }
  }
}

/// Animation states for an NPC character.
enum NPCAnimationState {
  /// Character is standing still.
  idle,

  /// Character is walking.
  walking,

  /// Character is talking (speech bubble shown).
  talking,
}

/// Cardinal facing directions for an NPC.
enum NPCDirection { down, up, left, right }
