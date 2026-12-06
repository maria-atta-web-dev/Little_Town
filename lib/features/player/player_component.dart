import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'package:my_little_town/features/character_customization/character_appearance.dart';

import 'player_model.dart';

/// Procedurally drawn player character component.
///
/// Renders pixel-style layered artwork (skin, body preset, hair style/color,
/// eyes, outfit, and accessory) with idle, walking, and tool-use animations
/// in four cardinal directions, reusing cached [ui.Paint] instances to avoid
/// per-frame allocations.
class PlayerComponent extends PositionComponent {
  PlayerComponent({required this._config, this.characterAppearance})
    : super(size: Vector2(24, 28), anchor: Anchor.center);

  final PlayerConfig _config;

  /// Customized character appearance. When null, default appearance is used.
  CharacterAppearance? characterAppearance;

  PlayerAnimationState _state = PlayerAnimationState.idle;
  PlayerDirection _direction = PlayerDirection.down;

  double _animationTimer = 0.0;
  double _toolUseTimer = 0.0;

  static final ui.Paint _fillPaint = ui.Paint();
  static final ui.Paint _outlinePaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.2;
  static final ui.Paint _charOutlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;
  static final ui.Paint _blushPaint = ui.Paint()
    ..color = const ui.Color(0x4DE57373);
  static final ui.Paint _bootPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x44000000);
  static final ui.Paint _pantsPaint = ui.Paint()
    ..color = const ui.Color(0xFF2B3A5A);
  static final ui.Paint _toolHandlePaint = ui.Paint()
    ..color = const ui.Color(0xFF7A5C4A);
  static final ui.Paint _toolMetalPaint = ui.Paint()
    ..color = const ui.Color(0xFFB0BEC5);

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
    priority = position.y.toInt();

    if (_state == PlayerAnimationState.toolUse) {
      _toolUseTimer += dt;
      if (_toolUseTimer >= _config.animationSpeed * 2.5) {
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

  int get _walkFrame => (_animationTimer / _config.animationSpeed).floor() % 4;

  ui.Color get _skinColor => characterAppearance != null
      ? _skinToneColor(characterAppearance!.skinTone)
      : const ui.Color(0xFFEAC6A6);

  ui.Color get _outfitColor => characterAppearance != null
      ? _outfitColorFor(characterAppearance!.outfit)
      : const ui.Color(0xFF79A05B);

  ui.Color get _hairColor => characterAppearance != null
      ? _hairColorFor(characterAppearance!.hairColor)
      : const ui.Color(0xFF5C3A21);

  ui.Color get _eyeColor => characterAppearance != null
      ? _eyeColorFor(characterAppearance!.eyeColor)
      : const ui.Color(0xFF3E2723);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final unit = _config.pixelSize;
    final cx = size.x / 2;
    final cy = size.y * 0.56;
    final bodyScale = switch (characterAppearance?.bodyPreset) {
      BodyPreset.masculine => 1.1,
      BodyPreset.feminine => 0.9,
      _ => 1.0,
    };

    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, size.y - 2),
        width: unit * 3.8,
        height: unit * 1.4,
      ),
      _shadowPaint,
    );

    final walkOffset = _state == PlayerAnimationState.walking
        ? (_walkFrame.isEven ? -unit * 0.6 : unit * 0.6)
        : 0.0;

    _drawLegs(canvas, unit, cx, cy, walkOffset);
    _drawBody(canvas, unit, cx, cy, bodyScale);
    _drawArms(canvas, unit, cx, cy, bodyScale, -walkOffset);
    _drawHead(canvas, unit, cx, cy - unit * 1.6);
    if (_state == PlayerAnimationState.toolUse) {
      _drawTool(canvas, unit, cx, cy);
    }
  }

  void _drawHead(ui.Canvas canvas, double unit, double cx, double headCy) {
    final headW = unit * 2.6;
    final headH = unit * 2.4;
    final headRect = ui.Rect.fromCenter(
      center: ui.Offset(cx, headCy),
      width: headW,
      height: headH,
    );

    final headRRect = ui.RRect.fromRectAndRadius(
      headRect,
      ui.Radius.circular(
        characterAppearance?.faceShape == FaceShape.square ? 2.0 : 3.6,
      ),
    );
    _fillPaint.color = _skinColor;
    canvas.drawRRect(headRRect, _fillPaint);
    canvas.drawRRect(headRRect, _charOutlinePaint);

    final hairStyle = characterAppearance?.hairStyle ?? HairStyle.short;
    _fillPaint.color = _hairColor;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          headRect.left - 1,
          headRect.top - 2,
          headW + 2,
          hairStyle == HairStyle.pixie ? unit * 0.85 : unit * 1.1,
        ),
        const ui.Radius.circular(2.5),
      ),
      _fillPaint,
    );

    if (hairStyle == HairStyle.long || hairStyle == HairStyle.medium) {
      final sideHeight = hairStyle == HairStyle.long
          ? headH * 1.18
          : headH * 0.72;
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.left - 1.8,
            headRect.top + 1.5,
            2.6,
            sideHeight,
          ),
          const ui.Radius.circular(1.2),
        ),
        _fillPaint,
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.right - 0.8,
            headRect.top + 1.5,
            2.6,
            sideHeight,
          ),
          const ui.Radius.circular(1.2),
        ),
        _fillPaint,
      );
    } else if (hairStyle == HairStyle.bun) {
      canvas.drawCircle(
        ui.Offset(cx, headRect.top - 2.2),
        unit * 0.78,
        _fillPaint,
      );
    } else if (hairStyle == HairStyle.ponytail) {
      canvas.drawCircle(
        ui.Offset(
          cx + (_direction == PlayerDirection.right ? -unit * 0.6 : unit * 0.6),
          headRect.top - 0.5,
        ),
        unit * 0.65,
        _fillPaint,
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.right - 1.0,
            headRect.top + 2.0,
            2.5,
            headH * 0.9,
          ),
          const ui.Radius.circular(1.2),
        ),
        _fillPaint,
      );
    }

    if (_direction != PlayerDirection.up) {
      final eyeY = headCy + unit * 0.08;
      if (_direction == PlayerDirection.down) {
        _fillPaint.color = _eyeColor;
        canvas.drawCircle(ui.Offset(cx - unit * 0.55, eyeY), 1.45, _fillPaint);
        canvas.drawCircle(ui.Offset(cx + unit * 0.55, eyeY), 1.45, _fillPaint);
        _fillPaint.color = const ui.Color(0xFFFFFFFF);
        canvas.drawCircle(
          ui.Offset(cx - unit * 0.55 - 0.35, eyeY - 0.35),
          0.45,
          _fillPaint,
        );
        canvas.drawCircle(
          ui.Offset(cx + unit * 0.55 - 0.35, eyeY - 0.35),
          0.45,
          _fillPaint,
        );
        _fillPaint.color = _hairColor;
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - unit * 0.85, eyeY - 2.3, 2.2, 0.8),
          _fillPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx + unit * 0.25, eyeY - 2.3, 2.2, 0.8),
          _fillPaint,
        );
        canvas.drawCircle(
          ui.Offset(cx - unit * 0.88, eyeY + 1.8),
          1.1,
          _blushPaint,
        );
        canvas.drawCircle(
          ui.Offset(cx + unit * 0.88, eyeY + 1.8),
          1.1,
          _blushPaint,
        );
        _charOutlinePaint.strokeWidth = 0.85;
        canvas.drawArc(
          ui.Rect.fromLTWH(cx - 1.6, eyeY + 1.4, 3.2, 1.8),
          0.15,
          2.84,
          false,
          _charOutlinePaint,
        );
        _charOutlinePaint.strokeWidth = 1.0;
      } else if (_direction == PlayerDirection.left) {
        _fillPaint.color = _eyeColor;
        canvas.drawCircle(ui.Offset(cx - unit * 0.6, eyeY), 1.4, _fillPaint);
        _fillPaint.color = const ui.Color(0xFFFFFFFF);
        canvas.drawCircle(
          ui.Offset(cx - unit * 0.6 - 0.3, eyeY - 0.3),
          0.45,
          _fillPaint,
        );
      } else {
        _fillPaint.color = _eyeColor;
        canvas.drawCircle(ui.Offset(cx + unit * 0.6, eyeY), 1.4, _fillPaint);
        _fillPaint.color = const ui.Color(0xFFFFFFFF);
        canvas.drawCircle(
          ui.Offset(cx + unit * 0.6 - 0.3, eyeY - 0.3),
          0.45,
          _fillPaint,
        );
      }
    }

    final accessory = characterAppearance?.accessory ?? Accessory.none;
    if (accessory == Accessory.cap) {
      _fillPaint.color = const ui.Color(0xFF3F5E34);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            headRect.left - 1,
            headRect.top - 3,
            headW + 2,
            unit * 0.9,
          ),
          const ui.Radius.circular(2.0),
        ),
        _fillPaint,
      );
      _fillPaint.color = const ui.Color(0xFF6F994D);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          headRect.left - 1.5,
          headRect.top - 0.5,
          headW + 3,
          2.0,
        ),
        _fillPaint,
      );
    } else if (accessory == Accessory.headband) {
      _fillPaint.color = const ui.Color(0xFFE53935);
      canvas.drawRect(
        ui.Rect.fromLTWH(headRect.left, headRect.top + 2, headW, 2.2),
        _fillPaint,
      );
    } else if (accessory == Accessory.glasses &&
        _direction != PlayerDirection.up) {
      _outlinePaint.color = const ui.Color(0xFF1A1A1A);
      final eyeY = headCy + unit * 0.1;
      canvas.drawCircle(ui.Offset(cx - unit * 0.55, eyeY), 2.1, _outlinePaint);
      canvas.drawCircle(ui.Offset(cx + unit * 0.55, eyeY), 2.1, _outlinePaint);
    }
  }

  void _drawBody(
    ui.Canvas canvas,
    double unit,
    double cx,
    double cy,
    double bodyScale,
  ) {
    final torsoW = unit * 2.4 * bodyScale;
    final torsoH = unit * 2.2;
    final torsoRRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, cy + unit * 0.2),
        width: torsoW,
        height: torsoH,
      ),
      const ui.Radius.circular(2.5),
    );
    _fillPaint.color = _outfitColor;
    canvas.drawRRect(torsoRRect, _fillPaint);
    canvas.drawRRect(torsoRRect, _charOutlinePaint);

    if (characterAppearance?.outfit == Outfit.overalls) {
      _fillPaint.color = const ui.Color(0xFF3E5A80);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy + unit * 0.55),
          width: torsoW * 0.72,
          height: torsoH * 0.55,
        ),
        _fillPaint,
      );
    } else if (characterAppearance?.outfit == Outfit.dress) {
      _fillPaint.color = _outfitColor;
      final skirtRRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy + unit * 1.15),
          width: torsoW * 1.28,
          height: unit * 1.05,
        ),
        const ui.Radius.circular(2.2),
      );
      canvas.drawRRect(skirtRRect, _fillPaint);
      canvas.drawRRect(skirtRRect, _charOutlinePaint);
    }

    if (characterAppearance?.accessory == Accessory.scarf) {
      _fillPaint.color = const ui.Color(0xFFD84315);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset(cx, cy - unit * 0.5),
            width: torsoW + 2,
            height: unit * 0.65,
          ),
          const ui.Radius.circular(1.5),
        ),
        _fillPaint,
      );
    }
  }

  void _drawArms(
    ui.Canvas canvas,
    double unit,
    double cx,
    double cy,
    double bodyScale,
    double offset,
  ) {
    _fillPaint.color = _skinColor;
    final armW = unit * 0.7;
    final armH = unit * 1.7;
    final halfTorso = unit * 1.2 * bodyScale;

    if (_direction == PlayerDirection.down ||
        _direction == PlayerDirection.up) {
      final leftArm = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          cx - halfTorso - armW,
          cy - unit * 0.7 + offset * 0.4,
          armW,
          armH,
        ),
        const ui.Radius.circular(1.5),
      );
      final rightArm = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          cx + halfTorso,
          cy - unit * 0.7 - offset * 0.4,
          armW,
          armH,
        ),
        const ui.Radius.circular(1.5),
      );
      canvas.drawRRect(leftArm, _fillPaint);
      canvas.drawRRect(leftArm, _charOutlinePaint);
      canvas.drawRRect(rightArm, _fillPaint);
      canvas.drawRRect(rightArm, _charOutlinePaint);
    } else {
      final armX = _direction == PlayerDirection.left
          ? cx - halfTorso - armW * 0.5
          : cx + halfTorso - armW * 0.5;
      final sideArm = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(armX, cy - unit * 0.6 + offset * 0.4, armW, armH),
        const ui.Radius.circular(1.5),
      );
      canvas.drawRRect(sideArm, _fillPaint);
      canvas.drawRRect(sideArm, _charOutlinePaint);
    }
  }

  void _drawLegs(
    ui.Canvas canvas,
    double unit,
    double cx,
    double cy,
    double offset,
  ) {
    final legW = unit * 0.9;
    final legH = unit * 1.6;
    final legTop = cy + unit * 1.1;

    if (characterAppearance?.outfit == Outfit.dress) {
      _fillPaint.color = _outfitColor;
      canvas.drawRect(
        ui.Rect.fromLTWH(cx - legW * 1.1, legTop - 2, legW * 2.2, legH * 0.7),
        _fillPaint,
      );
    }

    final leftTop = legTop + offset * 0.4;
    final rightTop = legTop - offset * 0.4;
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
        leftTop + legH * 0.65,
        legW,
        legH * 0.35,
      ),
      _bootPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(cx + 0.5, rightTop + legH * 0.65, legW, legH * 0.35),
      _bootPaint,
    );
  }

  void _drawTool(ui.Canvas canvas, double unit, double cx, double cy) {
    final len = unit * 2.8;
    final thick = unit * 0.6;
    final progress = (_toolUseTimer / (_config.animationSpeed * 2.5)).clamp(
      0.0,
      1.0,
    );
    final ringRadius = unit * (1.1 + progress * 1.4);
    final ringAlpha = ((1.0 - progress) * 140).round().clamp(0, 140);
    _fillPaint.color = ui.Color.fromARGB(ringAlpha, 255, 248, 231);

    switch (_direction) {
      case PlayerDirection.down:
        canvas.drawCircle(
          ui.Offset(cx, cy + unit + len),
          ringRadius,
          _fillPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - thick / 2, cy + unit, thick, len),
          _toolHandlePaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - unit, cy + unit + len - thick, unit * 2, thick),
          _toolMetalPaint,
        );
      case PlayerDirection.up:
        canvas.drawCircle(
          ui.Offset(cx, cy - unit - len),
          ringRadius,
          _fillPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - thick / 2, cy - unit - len, thick, len),
          _toolHandlePaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - unit, cy - unit - len, unit * 2, thick),
          _toolMetalPaint,
        );
      case PlayerDirection.left:
        canvas.drawCircle(
          ui.Offset(cx - unit - len, cy),
          ringRadius,
          _fillPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - unit - len, cy - thick / 2, len, thick),
          _toolHandlePaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx - unit - len, cy - unit, thick, unit * 2),
          _toolMetalPaint,
        );
      case PlayerDirection.right:
        canvas.drawCircle(
          ui.Offset(cx + unit + len, cy),
          ringRadius,
          _fillPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx + unit, cy - thick / 2, len, thick),
          _toolHandlePaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(cx + unit + len - thick, cy - unit, thick, unit * 2),
          _toolMetalPaint,
        );
    }
  }

  ui.Color _skinToneColor(SkinTone tone) {
    switch (tone) {
      case SkinTone.fair:
        return const ui.Color(0xFFFAE3D0);
      case SkinTone.light:
        return const ui.Color(0xFFE8BEA0);
      case SkinTone.medium:
        return const ui.Color(0xFFD4A373);
      case SkinTone.tan:
        return const ui.Color(0xFFBC875C);
      case SkinTone.deep:
        return const ui.Color(0xFF8D5543);
    }
  }

  ui.Color _hairColorFor(HairColor color) {
    switch (color) {
      case HairColor.black:
        return const ui.Color(0xFF1A1A1A);
      case HairColor.brown:
        return const ui.Color(0xFF5C3A21);
      case HairColor.blonde:
        return const ui.Color(0xFFE8C56A);
      case HairColor.red:
        return const ui.Color(0xFFC04838);
      case HairColor.gray:
        return const ui.Color(0xFFA8A8A8);
      case HairColor.auburn:
        return const ui.Color(0xFF8B4513);
    }
  }

  ui.Color _eyeColorFor(EyeColor color) {
    switch (color) {
      case EyeColor.brown:
        return const ui.Color(0xFF5C3A21);
      case EyeColor.blue:
        return const ui.Color(0xFF4A90D9);
      case EyeColor.green:
        return const ui.Color(0xFF4CAF50);
      case EyeColor.hazel:
        return const ui.Color(0xFF8B6B2E);
      case EyeColor.gray:
        return const ui.Color(0xFF808080);
      case EyeColor.amber:
        return const ui.Color(0xFFFFBF00);
    }
  }

  ui.Color _outfitColorFor(Outfit outfit) {
    switch (outfit) {
      case Outfit.farmerShirt:
        return const ui.Color(0xFF79A05B);
      case Outfit.casualTee:
        return const ui.Color(0xFF5C9EAD);
      case Outfit.dress:
        return const ui.Color(0xFF8E7CC3);
      case Outfit.overalls:
        return const ui.Color(0xFF3E5F8A);
      case Outfit.sweater:
        return const ui.Color(0xFFC04838);
    }
  }
}
