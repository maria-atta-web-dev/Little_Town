import 'dart:math';
import 'dart:ui' as ui;

import 'package:my_little_town/features/character_customization/character_appearance.dart';

import 'player_model.dart';

/// High-craft procedural 2.5D character renderer shared by both the live
/// Flame [PlayerComponent] and the character customization preview.
///
/// Uses cached static [ui.Paint] instances to avoid per-frame allocations on
/// mid-range mobile devices.
class StylizedCharacterRenderer {
  StylizedCharacterRenderer._();

  static final ui.Paint _fillPaint = ui.Paint();
  static final ui.Paint _strokePaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeCap = ui.StrokeCap.round
    ..strokeJoin = ui.StrokeJoin.round;
  static final ui.Paint _charOutlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0
    ..strokeCap = ui.StrokeCap.round
    ..strokeJoin = ui.StrokeJoin.round;
  static final ui.Paint _shadowOuterPaint = ui.Paint()
    ..color = const ui.Color(0x28000000);
  static final ui.Paint _shadowInnerPaint = ui.Paint()
    ..color = const ui.Color(0x46000000);
  static final ui.Paint _blushPaint = ui.Paint()
    ..color = const ui.Color(0x52E57373);
  static final ui.Paint _highlightPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF);
  static final ui.Paint _rimLightPaint = ui.Paint()
    ..color = const ui.Color(0x36FFF8E1);

  static ui.Color skinToneColor(SkinTone tone) {
    return switch (tone) {
      SkinTone.fair => const ui.Color(0xFFFCDEC9),
      SkinTone.light => const ui.Color(0xFFEDC1A1),
      SkinTone.medium => const ui.Color(0xFFD6A070),
      SkinTone.tan => const ui.Color(0xFFBA8254),
      SkinTone.deep => const ui.Color(0xFF8C5340),
    };
  }

  static ui.Color hairColorFor(HairColor color) {
    return switch (color) {
      HairColor.black => const ui.Color(0xFF222126),
      HairColor.brown => const ui.Color(0xFF5D3B24),
      HairColor.blonde => const ui.Color(0xFFE7C264),
      HairColor.red => const ui.Color(0xFFC24A38),
      HairColor.gray => const ui.Color(0xFF9EA5AD),
      HairColor.auburn => const ui.Color(0xFF8C4220),
    };
  }

  static ui.Color eyeColorFor(EyeColor color) {
    return switch (color) {
      EyeColor.brown => const ui.Color(0xFF5B3A24),
      EyeColor.blue => const ui.Color(0xFF3E84CC),
      EyeColor.green => const ui.Color(0xFF429E56),
      EyeColor.hazel => const ui.Color(0xFF876A2B),
      EyeColor.gray => const ui.Color(0xFF6B7782),
      EyeColor.amber => const ui.Color(0xFFD99518),
    };
  }

  static ui.Color outfitPrimaryColor(Outfit outfit) {
    return switch (outfit) {
      Outfit.farmerShirt => const ui.Color(0xFF729B56),
      Outfit.casualTee => const ui.Color(0xFF4F94A6),
      Outfit.dress => const ui.Color(0xFF8B74BE),
      Outfit.overalls => const ui.Color(0xFF3A5C87),
      Outfit.sweater => const ui.Color(0xFFC24D3C),
    };
  }

  static ui.Color _tint(ui.Color c, double factor) {
    final a = (c.a * 255).round();
    final r = ((c.r * 255) * factor).round().clamp(0, 255);
    final g = ((c.g * 255) * factor).round().clamp(0, 255);
    final b = ((c.b * 255) * factor).round().clamp(0, 255);
    return ui.Color.fromARGB(a, r, g, b);
  }

  static ui.Color _lift(ui.Color c, double amount) {
    final a = (c.a * 255).round();
    final r = ((c.r * 255) + (255 - c.r * 255) * amount).round().clamp(0, 255);
    final g = ((c.g * 255) + (255 - c.g * 255) * amount).round().clamp(0, 255);
    final b = ((c.b * 255) + (255 - c.b * 255) * amount).round().clamp(0, 255);
    return ui.Color.fromARGB(a, r, g, b);
  }

  /// Renders the stylized 2.5D character centered at ([cx], [baseY]) with
  /// scale unit [unit].
  static void renderCharacter({
    required ui.Canvas canvas,
    required double cx,
    required double baseY,
    required double unit,
    required CharacterAppearance? appearance,
    required PlayerDirection direction,
    required PlayerAnimationState state,
    required double animationTimer,
    double toolProgress = 0.0,
    PlayerActionType actionType = PlayerActionType.hoe,
    bool drawShadow = true,
  }) {
    final skin = appearance != null
        ? skinToneColor(appearance.skinTone)
        : const ui.Color(0xFFEDC1A1);
    final skinShadow = _tint(skin, 0.85);
    final skinHighlight = _lift(skin, 0.22);
    final hair = appearance != null
        ? hairColorFor(appearance.hairColor)
        : const ui.Color(0xFF5D3B24);
    final hairShadow = _tint(hair, 0.72);
    final hairHighlight = _lift(hair, 0.24);
    final eye = appearance != null
        ? eyeColorFor(appearance.eyeColor)
        : const ui.Color(0xFF5B3A24);
    final outfit = appearance?.outfit ?? Outfit.farmerShirt;
    final outfitColor = outfitPrimaryColor(outfit);
    final outfitShadow = _tint(outfitColor, 0.78);
    final outfitHighlight = _lift(outfitColor, 0.22);
    final preset = appearance?.bodyPreset ?? BodyPreset.neutral;
    final bodyScale = switch (preset) {
      BodyPreset.masculine => 1.08,
      BodyPreset.feminine => 0.91,
      BodyPreset.neutral => 1.0,
    };

    final isMoving =
        state == PlayerAnimationState.walking ||
        state == PlayerAnimationState.running;
    final strideFreq = state == PlayerAnimationState.running ? 14.0 : 9.5;
    final stride = isMoving ? sin(animationTimer * strideFreq) : 0.0;
    final bob = isMoving
        ? -stride.abs() * (state == PlayerAnimationState.running ? 1.5 : 0.95)
        : sin(animationTimer * 2.5) * 0.35;
    final leanX = state == PlayerAnimationState.running
        ? (direction == PlayerDirection.right
              ? 0.9
              : (direction == PlayerDirection.left ? -0.9 : 0.0))
        : 0.0;
    final actionDip = state == PlayerAnimationState.toolUse
        ? sin(toolProgress * pi) *
              (actionType == PlayerActionType.plant ||
                      actionType == PlayerActionType.harvest
                  ? 1.8
                  : 0.9)
        : 0.0;
    final hairSway = isMoving
        ? sin(animationTimer * strideFreq) * 1.15
        : sin(animationTimer * 2.1) * 0.35;
    final isBlinking = (animationTimer % 4.4) > 4.24;

    if (drawShadow) {
      final shadowScale = 1.0 - (-bob).clamp(0.0, 2.0) * 0.06;
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, baseY - unit * 0.35),
          width: unit * 4.4 * shadowScale,
          height: unit * 1.6 * shadowScale,
        ),
        _shadowOuterPaint,
      );
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, baseY - unit * 0.4),
          width: unit * 3.1 * shadowScale,
          height: unit * 1.05 * shadowScale,
        ),
        _shadowInnerPaint,
      );
    }

    final bodyCx = cx + leanX;
    final hipY = baseY - unit * 2.15 + bob + actionDip;
    final torsoCy = hipY - unit * 1.25;
    final headCy = torsoCy - unit * 2.45;
    final hairStyle = appearance?.hairStyle ?? HairStyle.short;

    if (direction != PlayerDirection.up &&
        (hairStyle == HairStyle.long || hairStyle == HairStyle.medium)) {
      _drawBackHairLayer(
        canvas: canvas,
        cx: bodyCx,
        headCy: headCy,
        unit: unit,
        hairStyle: hairStyle,
        hairColor: hairShadow,
        sway: hairSway,
      );
    }

    _drawLegs(
      canvas: canvas,
      cx: bodyCx,
      hipY: hipY,
      unit: unit,
      stride: stride,
      direction: direction,
      outfit: outfit,
      outfitColor: outfitColor,
      outfitShadow: outfitShadow,
    );

    if (direction == PlayerDirection.up) {
      _drawActionEffectsIfBehind(
        canvas: canvas,
        cx: bodyCx,
        torsoCy: torsoCy,
        unit: unit,
        direction: direction,
        state: state,
        toolProgress: toolProgress,
        actionType: actionType,
      );
    }

    _drawTorsoAndOutfit(
      canvas: canvas,
      cx: bodyCx,
      torsoCy: torsoCy,
      unit: unit,
      bodyScale: bodyScale,
      preset: preset,
      direction: direction,
      outfit: outfit,
      outfitColor: outfitColor,
      outfitShadow: outfitShadow,
      outfitHighlight: outfitHighlight,
      skin: skin,
      skinShadow: skinShadow,
      accessory: appearance?.accessory ?? Accessory.none,
      sway: hairSway,
    );

    _drawArms(
      canvas: canvas,
      cx: bodyCx,
      torsoCy: torsoCy,
      unit: unit,
      bodyScale: bodyScale,
      stride: stride,
      direction: direction,
      state: state,
      toolProgress: toolProgress,
      actionType: actionType,
      outfit: outfit,
      outfitColor: outfitColor,
      outfitShadow: outfitShadow,
      skin: skin,
      skinShadow: skinShadow,
    );

    _drawHead(
      canvas: canvas,
      cx: bodyCx,
      headCy: headCy,
      unit: unit,
      appearance: appearance,
      direction: direction,
      skin: skin,
      skinShadow: skinShadow,
      skinHighlight: skinHighlight,
      hair: hair,
      hairShadow: hairShadow,
      hairHighlight: hairHighlight,
      eye: eye,
      hairSway: hairSway,
      isBlinking: isBlinking,
      isRunning: state == PlayerAnimationState.running,
    );

    if (state == PlayerAnimationState.toolUse &&
        direction != PlayerDirection.up) {
      _drawActionEffects(
        canvas: canvas,
        cx: bodyCx,
        torsoCy: torsoCy,
        unit: unit,
        direction: direction,
        toolProgress: toolProgress,
        actionType: actionType,
      );
    }
  }

  static void _drawBackHairLayer({
    required ui.Canvas canvas,
    required double cx,
    required double headCy,
    required double unit,
    required HairStyle hairStyle,
    required ui.Color hairColor,
    required double sway,
  }) {
    final backLen = hairStyle == HairStyle.long ? unit * 3.2 : unit * 2.15;
    final backW = unit * 3.15;
    final rect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(
        cx - backW / 2 + sway * 0.25,
        headCy - unit * 0.35,
        backW,
        backLen,
      ),
      ui.Radius.circular(unit * 0.85),
    );
    _fillPaint.color = hairColor;
    canvas.drawRRect(rect, _fillPaint);
    canvas.drawRRect(rect, _charOutlinePaint);
  }

  static void _drawLegs({
    required ui.Canvas canvas,
    required double cx,
    required double hipY,
    required double unit,
    required double stride,
    required PlayerDirection direction,
    required Outfit outfit,
    required ui.Color outfitColor,
    required ui.Color outfitShadow,
  }) {
    final legW = unit * 0.88;
    final legH = unit * 1.75;
    final pantsColor = outfit == Outfit.overalls
        ? const ui.Color(0xFF34527A)
        : (outfit == Outfit.dress
              ? const ui.Color(0xFF47495E)
              : const ui.Color(0xFF334462));
    final pantsShadow = _tint(pantsColor, 0.8);

    if (direction == PlayerDirection.down || direction == PlayerDirection.up) {
      final leftOffset = stride * unit * 0.34;
      final rightOffset = -stride * unit * 0.34;
      for (final side in [
        (x: cx - legW - 0.35, off: leftOffset, back: leftOffset < 0),
        (x: cx + 0.35, off: rightOffset, back: rightOffset < 0),
      ]) {
        final top = hipY - unit * 0.1 + side.off * 0.38;
        final legRect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(side.x, top, legW, legH),
          ui.Radius.circular(unit * 0.22),
        );
        _fillPaint.color = side.back ? pantsShadow : pantsColor;
        canvas.drawRRect(legRect, _fillPaint);
        canvas.drawRRect(legRect, _charOutlinePaint);

        final shoeRect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            side.x - 0.15,
            top + legH * 0.58,
            legW + 0.3,
            legH * 0.44,
          ),
          ui.Radius.circular(unit * 0.25),
        );
        _fillPaint.color = const ui.Color(0xFF5A3B2E);
        canvas.drawRRect(shoeRect, _fillPaint);
        _fillPaint.color = const ui.Color(0xFF3A241B);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            side.x - 0.1,
            top + legH * 0.88,
            legW + 0.2,
            legH * 0.14,
          ),
          _fillPaint,
        );
        canvas.drawRRect(shoeRect, _charOutlinePaint);
      }
    } else {
      final step = stride * unit * 0.55;
      for (final leg in [(dx: -step, far: true), (dx: step, far: false)]) {
        final lx = cx - legW * 0.5 + leg.dx;
        final ly = hipY - unit * 0.1 + (leg.far ? -0.2 : 0.2);
        final legRect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(lx, ly, legW, legH),
          ui.Radius.circular(unit * 0.25),
        );
        _fillPaint.color = leg.far ? pantsShadow : pantsColor;
        canvas.drawRRect(legRect, _fillPaint);
        canvas.drawRRect(legRect, _charOutlinePaint);

        final toeShift = direction == PlayerDirection.right ? 0.35 : -0.35;
        final shoeRect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            lx + toeShift,
            ly + legH * 0.6,
            legW + 0.35,
            legH * 0.42,
          ),
          ui.Radius.circular(unit * 0.25),
        );
        _fillPaint.color = leg.far
            ? const ui.Color(0xFF432A20)
            : const ui.Color(0xFF5A3B2E);
        canvas.drawRRect(shoeRect, _fillPaint);
        canvas.drawRRect(shoeRect, _charOutlinePaint);
      }
    }

    if (outfit == Outfit.dress) {
      final skirtTop = hipY - unit * 0.45;
      final skirtRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, skirtTop + unit * 0.42),
          width:
              direction == PlayerDirection.down ||
                  direction == PlayerDirection.up
              ? unit * 3.05
              : unit * 2.3,
          height: unit * 1.15,
        ),
        ui.Radius.circular(unit * 0.45),
      );
      _fillPaint.color = outfitColor;
      canvas.drawRRect(skirtRect, _fillPaint);
      _fillPaint.color = outfitShadow;
      canvas.drawRect(
        ui.Rect.fromLTWH(
          skirtRect.left + 1.0,
          skirtRect.bottom - unit * 0.28,
          skirtRect.width - 2.0,
          unit * 0.22,
        ),
        _fillPaint,
      );
      canvas.drawRRect(skirtRect, _charOutlinePaint);
    }
  }

  static void _drawTorsoAndOutfit({
    required ui.Canvas canvas,
    required double cx,
    required double torsoCy,
    required double unit,
    required double bodyScale,
    required BodyPreset preset,
    required PlayerDirection direction,
    required Outfit outfit,
    required ui.Color outfitColor,
    required ui.Color outfitShadow,
    required ui.Color outfitHighlight,
    required ui.Color skin,
    required ui.Color skinShadow,
    required Accessory accessory,
    required double sway,
  }) {
    final isSide =
        direction == PlayerDirection.left || direction == PlayerDirection.right;
    final torsoW = (isSide ? unit * 1.85 : unit * 2.45) * bodyScale;
    final torsoH = unit * 2.35;

    final neckRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, torsoCy - torsoH * 0.56),
        width: unit * 0.95,
        height: unit * 0.65,
      ),
      ui.Radius.circular(unit * 0.25),
    );
    _fillPaint.color = skinShadow;
    canvas.drawRRect(neckRect, _fillPaint);

    final baseShirtColor = outfit == Outfit.overalls
        ? const ui.Color(0xFFF3E7D3)
        : outfitColor;
    final torsoRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, torsoCy),
        width: torsoW,
        height: torsoH,
      ),
      ui.Radius.circular(unit * 0.55),
    );
    _fillPaint.color = baseShirtColor;
    canvas.drawRRect(torsoRect, _fillPaint);

    _fillPaint.color = outfit == Outfit.overalls
        ? const ui.Color(0xFFDDCBB2)
        : outfitShadow;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          torsoRect.left + 0.5,
          torsoRect.bottom - torsoH * 0.34,
          torsoW - 1.0,
          torsoH * 0.32,
        ),
        ui.Radius.circular(unit * 0.35),
      ),
      _fillPaint,
    );

    if (outfit == Outfit.overalls) {
      _fillPaint.color = outfitColor;
      final bib = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, torsoCy + unit * 0.3),
          width: torsoW * 0.78,
          height: torsoH * 0.68,
        ),
        ui.Radius.circular(unit * 0.25),
      );
      canvas.drawRRect(bib, _fillPaint);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          cx - torsoW * 0.3,
          torsoCy - torsoH * 0.44,
          unit * 0.4,
          torsoH * 0.5,
        ),
        _fillPaint,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(
          cx + torsoW * 0.3 - unit * 0.4,
          torsoCy - torsoH * 0.44,
          unit * 0.4,
          torsoH * 0.5,
        ),
        _fillPaint,
      );
      if (direction == PlayerDirection.down) {
        _fillPaint.color = const ui.Color(0xFFFFD54F);
        canvas.drawCircle(
          ui.Offset(cx - torsoW * 0.2, torsoCy - unit * 0.06),
          unit * 0.14,
          _fillPaint,
        );
        canvas.drawCircle(
          ui.Offset(cx + torsoW * 0.2, torsoCy - unit * 0.06),
          unit * 0.14,
          _fillPaint,
        );
      }
    } else if (outfit == Outfit.farmerShirt &&
        direction == PlayerDirection.down) {
      _fillPaint.color = const ui.Color(0xFFEBDDC5);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, torsoCy - torsoH * 0.38),
          width: torsoW * 0.52,
          height: unit * 0.35,
        ),
        _fillPaint,
      );
      _fillPaint.color = const ui.Color(0xFF5D4037);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          torsoRect.left + 0.6,
          torsoRect.bottom - unit * 0.45,
          torsoW - 1.2,
          unit * 0.34,
        ),
        _fillPaint,
      );
      _fillPaint.color = const ui.Color(0xFFFFD54F);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, torsoRect.bottom - unit * 0.28),
          width: unit * 0.46,
          height: unit * 0.34,
        ),
        _fillPaint,
      );
    } else if (outfit == Outfit.casualTee &&
        direction == PlayerDirection.down) {
      _fillPaint.color = const ui.Color(0xFFFFF8E1);
      canvas.drawArc(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, torsoRect.top + unit * 0.05),
          width: torsoW * 0.55,
          height: unit * 0.62,
        ),
        0,
        pi,
        false,
        _strokePaint
          ..color = const ui.Color(0xFFFFF8E1)
          ..strokeWidth = unit * 0.22,
      );
    } else if (outfit == Outfit.dress) {
      _fillPaint.color = const ui.Color(0xFFF6ECF9);
      if (direction == PlayerDirection.down) {
        canvas.drawOval(
          ui.Rect.fromCenter(
            center: ui.Offset(cx - unit * 0.35, torsoRect.top + unit * 0.25),
            width: unit * 0.65,
            height: unit * 0.35,
          ),
          _fillPaint,
        );
        canvas.drawOval(
          ui.Rect.fromCenter(
            center: ui.Offset(cx + unit * 0.35, torsoRect.top + unit * 0.25),
            width: unit * 0.65,
            height: unit * 0.35,
          ),
          _fillPaint,
        );
      }
      _fillPaint.color = const ui.Color(0xFFF3A7B8);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          torsoRect.left + 0.5,
          torsoRect.bottom - unit * 0.42,
          torsoW - 1.0,
          unit * 0.34,
        ),
        _fillPaint,
      );
    } else if (outfit == Outfit.sweater) {
      _fillPaint.color = outfitHighlight;
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset(cx, torsoRect.top + unit * 0.22),
            width: torsoW * 0.68,
            height: unit * 0.45,
          ),
          ui.Radius.circular(unit * 0.2),
        ),
        _fillPaint,
      );
      _fillPaint.color = outfitShadow;
      canvas.drawRect(
        ui.Rect.fromLTWH(
          torsoRect.left + 0.5,
          torsoRect.bottom - unit * 0.4,
          torsoW - 1.0,
          unit * 0.35,
        ),
        _fillPaint,
      );
    }

    canvas.drawRRect(torsoRect, _charOutlinePaint);

    if (preset == BodyPreset.feminine && outfit != Outfit.dress) {
      _fillPaint.color = _rimLightPaint.color;
      canvas.drawRect(
        ui.Rect.fromLTWH(
          torsoRect.left + 1.2,
          torsoRect.top + 1.0,
          torsoW - 2.4,
          unit * 0.24,
        ),
        _fillPaint,
      );
    }

    if (accessory == Accessory.scarf) {
      _fillPaint.color = const ui.Color(0xFFD84315);
      final collar = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, torsoRect.top + unit * 0.14),
          width: torsoW + unit * 0.45,
          height: unit * 0.72,
        ),
        ui.Radius.circular(unit * 0.32),
      );
      canvas.drawRRect(collar, _fillPaint);
      canvas.drawRRect(collar, _charOutlinePaint);

      final tailX = direction == PlayerDirection.left
          ? cx - torsoW * 0.25
          : cx + torsoW * 0.15;
      final tail = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          tailX + sway * 0.2,
          torsoRect.top + unit * 0.35,
          unit * 0.62,
          unit * 1.15,
        ),
        ui.Radius.circular(unit * 0.2),
      );
      _fillPaint.color = const ui.Color(0xFFBF360C);
      canvas.drawRRect(tail, _fillPaint);
      canvas.drawRRect(tail, _charOutlinePaint);
    }
  }

  static void _drawArms({
    required ui.Canvas canvas,
    required double cx,
    required double torsoCy,
    required double unit,
    required double bodyScale,
    required double stride,
    required PlayerDirection direction,
    required PlayerAnimationState state,
    required double toolProgress,
    required PlayerActionType actionType,
    required Outfit outfit,
    required ui.Color outfitColor,
    required ui.Color outfitShadow,
    required ui.Color skin,
    required ui.Color skinShadow,
  }) {
    final armW = unit * 0.68;
    final armH = unit * 1.8;
    final sleeveColor = outfit == Outfit.overalls
        ? const ui.Color(0xFFF3E7D3)
        : outfitColor;
    final halfTorso = unit * 1.22 * bodyScale;
    final swing = stride * unit * 0.42;
    final actionSwing = state == PlayerAnimationState.toolUse
        ? -sin(toolProgress * pi) * unit * 0.85
        : 0.0;

    if (direction == PlayerDirection.down || direction == PlayerDirection.up) {
      for (final arm in [
        (x: cx - halfTorso - armW * 0.88, dy: swing, isRight: false),
        (
          x: cx + halfTorso - armW * 0.12,
          dy: -swing + actionSwing,
          isRight: true,
        ),
      ]) {
        final top = torsoCy - unit * 0.92 + arm.dy * 0.5;
        final sleeveRect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(arm.x, top, armW, armH * 0.54),
          ui.Radius.circular(unit * 0.28),
        );
        _fillPaint.color = sleeveColor;
        canvas.drawRRect(sleeveRect, _fillPaint);
        canvas.drawRRect(sleeveRect, _charOutlinePaint);

        final forearmRect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            arm.x + 0.15,
            top + armH * 0.44,
            armW - 0.3,
            armH * 0.54,
          ),
          ui.Radius.circular(unit * 0.28),
        );
        _fillPaint.color = skin;
        canvas.drawRRect(forearmRect, _fillPaint);
        canvas.drawRRect(forearmRect, _charOutlinePaint);
      }
    } else {
      final facingDir = direction == PlayerDirection.right ? 1.0 : -1.0;
      final armX = cx - armW * 0.5 + facingDir * unit * 0.25;
      final armTop =
          torsoCy -
          unit * 0.85 +
          (actionSwing != 0 ? actionSwing * 0.6 : swing * 0.45);
      final sleeveRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(armX, armTop, armW, armH * 0.52),
        ui.Radius.circular(unit * 0.28),
      );
      _fillPaint.color = sleeveColor;
      canvas.drawRRect(sleeveRect, _fillPaint);
      canvas.drawRRect(sleeveRect, _charOutlinePaint);

      final handRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          armX + 0.15,
          armTop + armH * 0.42,
          armW - 0.3,
          armH * 0.52,
        ),
        ui.Radius.circular(unit * 0.28),
      );
      _fillPaint.color = skin;
      canvas.drawRRect(handRect, _fillPaint);
      canvas.drawRRect(handRect, _charOutlinePaint);
    }
  }

  static void _drawHead({
    required ui.Canvas canvas,
    required double cx,
    required double headCy,
    required double unit,
    required CharacterAppearance? appearance,
    required PlayerDirection direction,
    required ui.Color skin,
    required ui.Color skinShadow,
    required ui.Color skinHighlight,
    required ui.Color hair,
    required ui.Color hairShadow,
    required ui.Color hairHighlight,
    required ui.Color eye,
    required double hairSway,
    required bool isBlinking,
    required bool isRunning,
  }) {
    final faceShape = appearance?.faceShape ?? FaceShape.oval;
    final headW = switch (faceShape) {
      FaceShape.round => unit * 2.9,
      FaceShape.square => unit * 2.85,
      FaceShape.heart || FaceShape.diamond => unit * 2.75,
      FaceShape.oval => unit * 2.78,
    };
    final headH = switch (faceShape) {
      FaceShape.round => unit * 2.6,
      FaceShape.oval => unit * 2.72,
      FaceShape.square => unit * 2.65,
      FaceShape.heart => unit * 2.68,
      FaceShape.diamond => unit * 2.74,
    };
    final cornerR = switch (faceShape) {
      FaceShape.square => unit * 0.65,
      FaceShape.round => unit * 1.25,
      _ => unit * 1.05,
    };

    final headRect = ui.Rect.fromCenter(
      center: ui.Offset(cx, headCy),
      width: headW,
      height: headH,
    );
    final headRRect = ui.RRect.fromRectAndRadius(
      headRect,
      ui.Radius.circular(cornerR),
    );

    if (direction == PlayerDirection.down || direction == PlayerDirection.up) {
      for (final earX in [
        headRect.left - unit * 0.12,
        headRect.right + unit * 0.12,
      ]) {
        _fillPaint.color = skinShadow;
        canvas.drawOval(
          ui.Rect.fromCenter(
            center: ui.Offset(earX, headCy + unit * 0.18),
            width: unit * 0.45,
            height: unit * 0.68,
          ),
          _fillPaint,
        );
        canvas.drawOval(
          ui.Rect.fromCenter(
            center: ui.Offset(earX, headCy + unit * 0.18),
            width: unit * 0.45,
            height: unit * 0.68,
          ),
          _charOutlinePaint,
        );
      }
    }

    _fillPaint.color = skin;
    canvas.drawRRect(headRRect, _fillPaint);

    _fillPaint.color = skinShadow;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          headRect.left + 1.0,
          headRect.bottom - unit * 0.6,
          headW - 2.0,
          unit * 0.52,
        ),
        ui.Radius.circular(unit * 0.35),
      ),
      _fillPaint,
    );

    _fillPaint.color = skinHighlight;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx - headW * 0.12, headRect.top + unit * 0.72),
        width: headW * 0.46,
        height: unit * 0.42,
      ),
      _fillPaint,
    );
    canvas.drawRRect(headRRect, _charOutlinePaint);

    if (direction != PlayerDirection.up) {
      _drawFaceFeatures(
        canvas: canvas,
        cx: cx,
        headCy: headCy,
        headW: headW,
        unit: unit,
        appearance: appearance,
        direction: direction,
        eyeColor: eye,
        browColor: hairShadow,
        skinShadow: skinShadow,
        isBlinking: isBlinking,
        isRunning: isRunning,
      );
    }

    _drawHairCrownAndStyle(
      canvas: canvas,
      cx: cx,
      headCy: headCy,
      headRect: headRect,
      headW: headW,
      headH: headH,
      unit: unit,
      hairStyle: appearance?.hairStyle ?? HairStyle.short,
      direction: direction,
      hair: hair,
      hairShadow: hairShadow,
      hairHighlight: hairHighlight,
      sway: hairSway,
    );

    _drawHeadAccessory(
      canvas: canvas,
      cx: cx,
      headCy: headCy,
      headRect: headRect,
      headW: headW,
      unit: unit,
      accessory: appearance?.accessory ?? Accessory.none,
      direction: direction,
    );
  }

  static void _drawFaceFeatures({
    required ui.Canvas canvas,
    required double cx,
    required double headCy,
    required double headW,
    required double unit,
    required CharacterAppearance? appearance,
    required PlayerDirection direction,
    required ui.Color eyeColor,
    required ui.Color browColor,
    required ui.Color skinShadow,
    required bool isBlinking,
    required bool isRunning,
  }) {
    final eyeStyle = appearance?.eyeStyle ?? EyeStyle.soft;
    final browStyle = appearance?.eyebrowStyle ?? EyebrowStyle.natural;
    final eyeY = headCy + unit * 0.1;

    if (direction == PlayerDirection.down) {
      final eyeDx = headW * 0.23;
      for (final sign in const [-1.0, 1.0]) {
        final ex = cx + sign * eyeDx;
        _drawSingleEye(
          canvas: canvas,
          ex: ex,
          ey: eyeY,
          unit: unit,
          eyeColor: eyeColor,
          eyeStyle: eyeStyle,
          isBlinking: isBlinking,
        );
        _drawEyebrow(
          canvas: canvas,
          ex: ex,
          ey: eyeY - unit * 0.56,
          unit: unit,
          browColor: browColor,
          browStyle: browStyle,
          isRight: sign > 0,
        );
      }

      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx - headW * 0.31, eyeY + unit * 0.44),
          width: unit * 0.62,
          height: unit * 0.36,
        ),
        _blushPaint,
      );
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx + headW * 0.31, eyeY + unit * 0.44),
          width: unit * 0.62,
          height: unit * 0.36,
        ),
        _blushPaint,
      );

      _fillPaint.color = skinShadow;
      canvas.drawCircle(
        ui.Offset(cx, eyeY + unit * 0.34),
        unit * 0.11,
        _fillPaint,
      );

      _strokePaint
        ..color = const ui.Color(0xFF5D3A2A)
        ..strokeWidth = (unit * 0.22).clamp(0.8, 1.8);
      if (isRunning) {
        canvas.drawArc(
          ui.Rect.fromCenter(
            center: ui.Offset(cx, eyeY + unit * 0.66),
            width: unit * 0.66,
            height: unit * 0.46,
          ),
          0.1,
          pi - 0.2,
          false,
          _strokePaint,
        );
      } else {
        canvas.drawArc(
          ui.Rect.fromCenter(
            center: ui.Offset(cx, eyeY + unit * 0.62),
            width: unit * 0.85,
            height: unit * 0.42,
          ),
          0.18,
          pi - 0.36,
          false,
          _strokePaint,
        );
      }
    } else {
      final dirSign = direction == PlayerDirection.right ? 1.0 : -1.0;
      final ex = cx + dirSign * headW * 0.22;
      _drawSingleEye(
        canvas: canvas,
        ex: ex,
        ey: eyeY,
        unit: unit,
        eyeColor: eyeColor,
        eyeStyle: eyeStyle,
        isBlinking: isBlinking,
      );
      _drawEyebrow(
        canvas: canvas,
        ex: ex,
        ey: eyeY - unit * 0.56,
        unit: unit,
        browColor: browColor,
        browStyle: browStyle,
        isRight: dirSign > 0,
      );
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(ex - dirSign * unit * 0.18, eyeY + unit * 0.44),
          width: unit * 0.52,
          height: unit * 0.32,
        ),
        _blushPaint,
      );
      _strokePaint
        ..color = const ui.Color(0xFF5D3A2A)
        ..strokeWidth = (unit * 0.2).clamp(0.75, 1.5);
      canvas.drawArc(
        ui.Rect.fromCenter(
          center: ui.Offset(cx + dirSign * headW * 0.2, eyeY + unit * 0.64),
          width: unit * 0.55,
          height: unit * 0.32,
        ),
        0.2,
        pi - 0.4,
        false,
        _strokePaint,
      );
    }
  }

  static void _drawSingleEye({
    required ui.Canvas canvas,
    required double ex,
    required double ey,
    required double unit,
    required ui.Color eyeColor,
    required EyeStyle eyeStyle,
    required bool isBlinking,
  }) {
    if (isBlinking) {
      _strokePaint
        ..color = const ui.Color(0xFF2B2118)
        ..strokeWidth = (unit * 0.22).clamp(0.8, 1.8);
      canvas.drawArc(
        ui.Rect.fromCenter(
          center: ui.Offset(ex, ey + unit * 0.06),
          width: unit * 0.68,
          height: unit * 0.34,
        ),
        0.15,
        pi - 0.3,
        false,
        _strokePaint,
      );
      return;
    }

    final eyeW = unit * 0.68;
    final eyeH = switch (eyeStyle) {
      EyeStyle.bright || EyeStyle.gentle => unit * 0.78,
      EyeStyle.calm => unit * 0.58,
      EyeStyle.sharp => unit * 0.62,
      EyeStyle.soft => unit * 0.7,
    };

    _fillPaint.color = const ui.Color(0xFFFFFDF9);
    canvas.drawOval(
      ui.Rect.fromCenter(center: ui.Offset(ex, ey), width: eyeW, height: eyeH),
      _fillPaint,
    );

    _fillPaint.color = eyeColor;
    canvas.drawCircle(ui.Offset(ex, ey + unit * 0.02), unit * 0.27, _fillPaint);

    _fillPaint.color = const ui.Color(0xFF1D1715);
    canvas.drawCircle(ui.Offset(ex, ey + unit * 0.03), unit * 0.15, _fillPaint);

    canvas.drawCircle(
      ui.Offset(ex - unit * 0.1, ey - unit * 0.08),
      unit * 0.11,
      _highlightPaint,
    );

    _strokePaint
      ..color = const ui.Color(0xFF2B2118)
      ..strokeWidth = (unit * 0.2).clamp(0.8, 1.7);
    canvas.drawArc(
      ui.Rect.fromCenter(
        center: ui.Offset(ex, ey),
        width: eyeW + unit * 0.08,
        height: eyeH + unit * 0.04,
      ),
      pi + 0.15,
      pi - 0.3,
      false,
      _strokePaint,
    );
  }

  static void _drawEyebrow({
    required ui.Canvas canvas,
    required double ex,
    required double ey,
    required double unit,
    required ui.Color browColor,
    required EyebrowStyle browStyle,
    required bool isRight,
  }) {
    _strokePaint
      ..color = browColor
      ..strokeWidth = switch (browStyle) {
        EyebrowStyle.bold => (unit * 0.28).clamp(1.0, 2.4),
        EyebrowStyle.thin => (unit * 0.14).clamp(0.6, 1.3),
        _ => (unit * 0.2).clamp(0.8, 1.8),
      };
    final halfW = unit * 0.32;
    if (browStyle == EyebrowStyle.arched) {
      final path = ui.Path()
        ..moveTo(ex - halfW, ey + unit * 0.06)
        ..quadraticBezierTo(
          ex + (isRight ? -unit * 0.04 : unit * 0.04),
          ey - unit * 0.16,
          ex + halfW,
          ey + unit * 0.08,
        );
      canvas.drawPath(path, _strokePaint);
    } else {
      canvas.drawLine(
        ui.Offset(ex - halfW, ey),
        ui.Offset(ex + halfW, ey),
        _strokePaint,
      );
    }
  }

  static void _drawHairCrownAndStyle({
    required ui.Canvas canvas,
    required double cx,
    required double headCy,
    required ui.Rect headRect,
    required double headW,
    required double headH,
    required double unit,
    required HairStyle hairStyle,
    required PlayerDirection direction,
    required ui.Color hair,
    required ui.Color hairShadow,
    required ui.Color hairHighlight,
    required double sway,
  }) {
    final crownTop = headRect.top - unit * 0.55;
    final crownH = direction == PlayerDirection.up
        ? headH + unit * 0.6
        : (hairStyle == HairStyle.pixie ? unit * 1.12 : unit * 1.28);
    final crownRRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(
        headRect.left - unit * 0.22,
        crownTop,
        headW + unit * 0.44,
        crownH,
      ),
      ui.Radius.circular(unit * 0.9),
    );
    _fillPaint.color = hair;
    canvas.drawRRect(crownRRect, _fillPaint);

    _fillPaint.color = hairHighlight;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          headRect.left + unit * 0.32,
          crownTop + unit * 0.2,
          headW - unit * 0.64,
          unit * 0.32,
        ),
        ui.Radius.circular(unit * 0.18),
      ),
      _fillPaint,
    );
    canvas.drawRRect(crownRRect, _charOutlinePaint);

    if (direction != PlayerDirection.up) {
      _fillPaint.color = hair;
      final bangsPath = ui.Path()
        ..moveTo(headRect.left - unit * 0.1, headRect.top + unit * 0.4)
        ..quadraticBezierTo(
          cx - unit * 0.55,
          headRect.top + unit * 0.92,
          cx - unit * 0.05,
          headRect.top + unit * 0.56,
        )
        ..quadraticBezierTo(
          cx + unit * 0.55,
          headRect.top + unit * 0.96,
          headRect.right + unit * 0.1,
          headRect.top + unit * 0.4,
        )
        ..lineTo(headRect.right + unit * 0.1, headRect.top - unit * 0.1)
        ..lineTo(headRect.left - unit * 0.1, headRect.top - unit * 0.1)
        ..close();
      canvas.drawPath(bangsPath, _fillPaint);
      canvas.drawPath(bangsPath, _charOutlinePaint);
    }

    if (hairStyle == HairStyle.long || hairStyle == HairStyle.medium) {
      final sideH = hairStyle == HairStyle.long ? headH * 1.25 : headH * 0.85;
      for (final sideX in [
        headRect.left - unit * 0.35 + sway * 0.15,
        headRect.right - unit * 0.32 + sway * 0.15,
      ]) {
        final lock = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            sideX,
            headRect.top + unit * 0.45,
            unit * 0.68,
            sideH,
          ),
          ui.Radius.circular(unit * 0.32),
        );
        _fillPaint.color = hair;
        canvas.drawRRect(lock, _fillPaint);
        canvas.drawRRect(lock, _charOutlinePaint);
      }
    } else if (hairStyle == HairStyle.bun) {
      final bunCenter = ui.Offset(cx, crownTop - unit * 0.38);
      _fillPaint.color = hair;
      canvas.drawCircle(bunCenter, unit * 0.78, _fillPaint);
      _fillPaint.color = hairHighlight;
      canvas.drawCircle(
        ui.Offset(bunCenter.dx - unit * 0.18, bunCenter.dy - unit * 0.18),
        unit * 0.25,
        _fillPaint,
      );
      canvas.drawCircle(bunCenter, unit * 0.78, _charOutlinePaint);
    } else if (hairStyle == HairStyle.ponytail) {
      final tailSide = direction == PlayerDirection.right ? -1.0 : 1.0;
      final tiePos = ui.Offset(
        cx + tailSide * unit * 0.95,
        headRect.top + unit * 0.15,
      );
      _fillPaint.color = const ui.Color(0xFFE57373);
      canvas.drawCircle(tiePos, unit * 0.24, _fillPaint);

      final tailRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          tiePos.dx - unit * 0.32 + sway * 0.35,
          tiePos.dy,
          unit * 0.74,
          headH * 0.95,
        ),
        ui.Radius.circular(unit * 0.35),
      );
      _fillPaint.color = hairShadow;
      canvas.drawRRect(tailRect, _fillPaint);
      canvas.drawRRect(tailRect, _charOutlinePaint);
    }
  }

  static void _drawHeadAccessory({
    required ui.Canvas canvas,
    required double cx,
    required double headCy,
    required ui.Rect headRect,
    required double headW,
    required double unit,
    required Accessory accessory,
    required PlayerDirection direction,
  }) {
    if (accessory == Accessory.cap) {
      final crownRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          headRect.left - unit * 0.26,
          headRect.top - unit * 0.72,
          headW + unit * 0.52,
          unit * 1.05,
        ),
        ui.Radius.circular(unit * 0.48),
      );
      _fillPaint.color = const ui.Color(0xFF476C3B);
      canvas.drawRRect(crownRect, _fillPaint);
      canvas.drawRRect(crownRect, _charOutlinePaint);

      final brimShift = direction == PlayerDirection.right
          ? unit * 0.45
          : (direction == PlayerDirection.left ? -unit * 0.45 : 0.0);
      final brimRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          headRect.left - unit * 0.38 + brimShift,
          headRect.top + unit * 0.08,
          headW + unit * 0.76,
          unit * 0.42,
        ),
        ui.Radius.circular(unit * 0.2),
      );
      _fillPaint.color = const ui.Color(0xFF6F994D);
      canvas.drawRRect(brimRect, _fillPaint);
      canvas.drawRRect(brimRect, _charOutlinePaint);
    } else if (accessory == Accessory.headband) {
      final bandRect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(
          headRect.left - unit * 0.14,
          headRect.top + unit * 0.16,
          headW + unit * 0.28,
          unit * 0.42,
        ),
        ui.Radius.circular(unit * 0.18),
      );
      _fillPaint.color = const ui.Color(0xFFE04848);
      canvas.drawRRect(bandRect, _fillPaint);
      canvas.drawRRect(bandRect, _charOutlinePaint);
      _fillPaint.color = const ui.Color(0xFFFF8A80);
      canvas.drawCircle(
        ui.Offset(headRect.right - unit * 0.2, headRect.top + unit * 0.34),
        unit * 0.24,
        _fillPaint,
      );
    } else if (accessory == Accessory.glasses &&
        direction != PlayerDirection.up) {
      final eyeY = headCy + unit * 0.1;
      _strokePaint
        ..color = const ui.Color(0xFF3E2723)
        ..strokeWidth = (unit * 0.22).clamp(0.85, 1.8);
      if (direction == PlayerDirection.down) {
        final eyeDx = headW * 0.23;
        canvas.drawCircle(
          ui.Offset(cx - eyeDx, eyeY),
          unit * 0.52,
          _strokePaint,
        );
        canvas.drawCircle(
          ui.Offset(cx + eyeDx, eyeY),
          unit * 0.52,
          _strokePaint,
        );
        canvas.drawLine(
          ui.Offset(cx - eyeDx + unit * 0.52, eyeY),
          ui.Offset(cx + eyeDx - unit * 0.52, eyeY),
          _strokePaint,
        );
      } else {
        final dirSign = direction == PlayerDirection.right ? 1.0 : -1.0;
        final ex = cx + dirSign * headW * 0.22;
        canvas.drawCircle(ui.Offset(ex, eyeY), unit * 0.52, _strokePaint);
      }
    }
  }

  static void _drawActionEffectsIfBehind({
    required ui.Canvas canvas,
    required double cx,
    required double torsoCy,
    required double unit,
    required PlayerDirection direction,
    required PlayerAnimationState state,
    required double toolProgress,
    required PlayerActionType actionType,
  }) {
    if (state == PlayerAnimationState.toolUse) {
      _drawActionEffects(
        canvas: canvas,
        cx: cx,
        torsoCy: torsoCy,
        unit: unit,
        direction: direction,
        toolProgress: toolProgress,
        actionType: actionType,
      );
    }
  }

  static void _drawActionEffects({
    required ui.Canvas canvas,
    required double cx,
    required double torsoCy,
    required double unit,
    required PlayerDirection direction,
    required double toolProgress,
    required PlayerActionType actionType,
  }) {
    final dx = switch (direction) {
      PlayerDirection.left => -1.0,
      PlayerDirection.right => 1.0,
      _ => 0.0,
    };
    final dy = switch (direction) {
      PlayerDirection.up => -1.0,
      PlayerDirection.down => 1.0,
      _ => 0.0,
    };
    final targetX = cx + dx * unit * 3.1;
    final targetY = torsoCy + dy * unit * 3.1;

    final ringRadius = unit * (0.9 + toolProgress * 1.4);
    final ringAlpha = ((1.0 - toolProgress) * 145).round().clamp(0, 145);
    _fillPaint.color = switch (actionType) {
      PlayerActionType.water ||
      PlayerActionType.wash ||
      PlayerActionType.fish => ui.Color.fromARGB(ringAlpha, 129, 212, 250),
      PlayerActionType.plant ||
      PlayerActionType.harvest => ui.Color.fromARGB(ringAlpha, 174, 213, 129),
      PlayerActionType.feed ||
      PlayerActionType.eat ||
      PlayerActionType.cook ||
      PlayerActionType.collect => ui.Color.fromARGB(ringAlpha, 255, 224, 130),
      _ => ui.Color.fromARGB(ringAlpha, 255, 248, 231),
    };
    canvas.drawCircle(ui.Offset(targetX, targetY), ringRadius, _fillPaint);

    if (actionType == PlayerActionType.hoe ||
        actionType == PlayerActionType.harvest) {
      _strokePaint
        ..color = const ui.Color(0xFF7A5C4A)
        ..strokeWidth = unit * 0.42;
      final start = ui.Offset(cx + dx * unit * 0.8, torsoCy + dy * unit * 0.8);
      final end = ui.Offset(targetX, targetY);
      canvas.drawLine(start, end, _strokePaint);
      _fillPaint.color = actionType == PlayerActionType.hoe
          ? const ui.Color(0xFFB0BEC5)
          : const ui.Color(0xFFFFD54F);
      canvas.drawCircle(end, unit * 0.48, _fillPaint);
    } else if (actionType == PlayerActionType.water) {
      _fillPaint.color = const ui.Color(0xFF29B6F6);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset(cx + dx * unit * 1.8, torsoCy + dy * unit * 1.8),
            width: unit * 1.25,
            height: unit * 0.95,
          ),
          ui.Radius.circular(unit * 0.25),
        ),
        _fillPaint,
      );
      _fillPaint.color = const ui.Color(0xFF81D4FA);
      for (int i = 0; i < 3; i++) {
        canvas.drawCircle(
          ui.Offset(
            targetX + (i - 1) * unit * 0.55,
            targetY + sin(toolProgress * pi + i) * unit * 0.4,
          ),
          unit * 0.22,
          _fillPaint,
        );
      }
    } else if (actionType == PlayerActionType.fish) {
      _strokePaint
        ..color = const ui.Color(0xFF8D6E63)
        ..strokeWidth = unit * 0.26;
      canvas.drawLine(
        ui.Offset(cx + dx * unit * 0.7, torsoCy),
        ui.Offset(targetX + dx * unit * 0.6, targetY - unit * 0.6),
        _strokePaint,
      );
      _strokePaint
        ..color = const ui.Color(0xFFE0F7FA)
        ..strokeWidth = unit * 0.14;
      canvas.drawLine(
        ui.Offset(targetX + dx * unit * 0.6, targetY - unit * 0.6),
        ui.Offset(targetX + dx * unit * 0.6, targetY + unit * 0.6),
        _strokePaint,
      );
      _fillPaint.color = const ui.Color(0xFFE53935);
      canvas.drawCircle(
        ui.Offset(targetX + dx * unit * 0.6, targetY + unit * 0.6),
        unit * 0.26,
        _fillPaint,
      );
    } else if (actionType == PlayerActionType.wash) {
      _fillPaint.color = const ui.Color(0xFFB3E5FC);
      for (int i = 0; i < 4; i++) {
        final angle = i * pi * 0.5 + toolProgress * pi;
        canvas.drawCircle(
          ui.Offset(
            targetX + cos(angle) * unit * 0.85,
            targetY + sin(angle) * unit * 0.65,
          ),
          unit * 0.25,
          _fillPaint,
        );
      }
    } else if (actionType == PlayerActionType.eat ||
        actionType == PlayerActionType.cook) {
      _fillPaint.color = actionType == PlayerActionType.eat
          ? const ui.Color(0xFFFFCA28)
          : const ui.Color(0xFFFF8A65);
      for (int i = 0; i < 3; i++) {
        canvas.drawCircle(
          ui.Offset(
            cx + (i - 1) * unit * 0.65,
            torsoCy - unit * (1.2 + toolProgress * 1.1) - i * unit * 0.2,
          ),
          unit * 0.24,
          _fillPaint,
        );
      }
    } else if (actionType == PlayerActionType.plant ||
        actionType == PlayerActionType.feed) {
      _fillPaint.color = actionType == PlayerActionType.plant
          ? const ui.Color(0xFF9CCC65)
          : const ui.Color(0xFFFFCA28);
      for (int i = 0; i < 3; i++) {
        canvas.drawCircle(
          ui.Offset(
            targetX + (i - 1) * unit * 0.5,
            targetY - toolProgress * unit * 0.4 + (i.isEven ? 0.0 : unit * 0.3),
          ),
          unit * 0.24,
          _fillPaint,
        );
      }
    }
  }
}
