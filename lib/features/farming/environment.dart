import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:vector_math/vector_math.dart' as vector_math;

/// A single world object with optional solid collision bounds that can differ
/// from its full visual bounds for 2.5D depth occlusion (e.g. roofs/canopies).
class WorldObject extends PositionComponent {
  WorldObject({
    required this.id,
    required ui.Rect hitbox,
    ui.Rect? solidHitbox,
    this.isSolid = true,
    this.interactionLabel,
    int? priority,
  }) : solidHitboxOverride = solidHitbox,
       super(
         position: vector_math.Vector2(hitbox.left, hitbox.top),
         size: vector_math.Vector2(hitbox.width, hitbox.height),
         priority: priority ?? (hitbox.bottom).toInt(),
       );

  final String id;
  final bool isSolid;
  final String? interactionLabel;
  final ui.Rect? solidHitboxOverride;

  ui.Rect get hitbox =>
      ui.Rect.fromLTWH(position.x, position.y, size.x, size.y);

  /// Solid collision rectangle(s) in world space.
  List<ui.Rect> get solidHitboxes =>
      isSolid ? <ui.Rect>[solidHitboxOverride ?? hitbox] : const <ui.Rect>[];
}

/// Renders a stylized 2.5D farmhouse with warm stone plinth, porch steps,
/// flower boxes, shingled roof, personalized wooden signboard, and lit windows.
class FarmhouseComponent extends WorldObject {
  FarmhouseComponent({
    required super.hitbox,
    this.isNightProvider,
    String ownerName = 'Farmer',
  }) : _ownerName = ownerName.trim().isEmpty ? 'Farmer' : ownerName.trim(),
       super(
         id: 'farmhouse',
         interactionLabel: 'Farmhouse',
         solidHitbox: ui.Rect.fromLTWH(
           hitbox.left + 4,
           hitbox.top + hitbox.height * 0.38,
           hitbox.width - 8,
           hitbox.height * 0.62,
         ),
       );

  final bool Function()? isNightProvider;
  String _ownerName;
  ui.Paragraph? _signParagraph;
  String? _cachedSignText;

  String get ownerName => _ownerName;
  set ownerName(String value) {
    final trimmed = value.trim();
    final next = trimmed.isEmpty ? 'Farmer' : trimmed;
    if (next == _ownerName) return;
    _ownerName = next;
    _signParagraph = null;
  }

  String get signboardTitle => "$_ownerName's\nFarmhouse";

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x38000000);
  static final ui.Paint _wallPaint = ui.Paint()
    ..color = const ui.Color(0xFFF2E6D6);
  static final ui.Paint _wallShadePaint = ui.Paint()
    ..color = const ui.Color(0xFFE0CEB8);
  static final ui.Paint _plinthPaint = ui.Paint()
    ..color = const ui.Color(0xFF968574);
  static final ui.Paint _trimPaint = ui.Paint()
    ..color = const ui.Color(0xFF6D4C3D);
  static final ui.Paint _roofPaint = ui.Paint()
    ..color = const ui.Color(0xFF9E3B2B);
  static final ui.Paint _roofLightPaint = ui.Paint()
    ..color = const ui.Color(0xFFBC513E);
  static final ui.Paint _chimneyPaint = ui.Paint()
    ..color = const ui.Color(0xFF7B4338);
  static final ui.Paint _doorPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D3A29);
  static final ui.Paint _knobPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFD54F);
  static final ui.Paint _winPaint = ui.Paint()
    ..color = const ui.Color(0xFF90D5F5);
  static final ui.Paint _winLitPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFE082);
  static final ui.Paint _flowerBoxPaint = ui.Paint()
    ..color = const ui.Color(0xFF4CAF50);
  static final ui.Paint _blossomPaint = ui.Paint()
    ..color = const ui.Color(0xFFFF7043);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.1;
  ui.Path? _roofPath;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final w = size.x;
    final h = size.y;
    final isNight = isNightProvider?.call() ?? false;

    canvas.drawOval(
      ui.Rect.fromLTWH(2, h * 0.87, w - 4, h * 0.17),
      _shadowPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.72, h * 0.04, w * 0.11, h * 0.24),
      _chimneyPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.70, h * 0.02, w * 0.15, 4),
      _trimPaint,
    );

    final wallRect = ui.Rect.fromLTWH(4, h * 0.40, w - 8, h * 0.60);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(wallRect, const ui.Radius.circular(2.5)),
      _wallPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(4, h * 0.40, w - 8, 7), _wallShadePaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(4, h * 0.90, w - 8, h * 0.10),
      _plinthPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(4, h * 0.40, w - 8, 4.5), _trimPaint);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(wallRect, const ui.Radius.circular(2.5)),
      _outlinePaint,
    );

    _roofPath ??= ui.Path()
      ..moveTo(-3, h * 0.44)
      ..lineTo(w * 0.5, 0)
      ..lineTo(w + 3, h * 0.44)
      ..close();
    canvas.drawPath(_roofPath!, _roofPaint);
    canvas.drawLine(
      ui.Offset(w * 0.5, 2),
      ui.Offset(w - 1, h * 0.42),
      _roofLightPaint..strokeWidth = 2.0,
    );
    canvas.drawLine(
      ui.Offset(w * 0.24, h * 0.23),
      ui.Offset(w * 0.76, h * 0.23),
      _roofLightPaint..strokeWidth = 1.2,
    );
    canvas.drawLine(
      ui.Offset(w * 0.12, h * 0.34),
      ui.Offset(w * 0.88, h * 0.34),
      _roofLightPaint..strokeWidth = 1.2,
    );
    canvas.drawPath(_roofPath!, _outlinePaint);

    final doorW = w * 0.22;
    final doorH = h * 0.34;
    final doorRect = ui.Rect.fromLTWH((w - doorW) / 2, h * 0.66, doorW, doorH);
    canvas.drawRect(
      ui.Rect.fromLTWH(doorRect.left - 5, h * 0.96, doorW + 10, 6),
      _plinthPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        doorRect.inflate(1.5),
        const ui.Radius.circular(2),
      ),
      _trimPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(doorRect, const ui.Radius.circular(2)),
      _doorPaint,
    );
    canvas.drawCircle(
      ui.Offset(doorRect.right - 4, doorRect.center.dy),
      1.7,
      _knobPaint,
    );
    if (isNight) {
      canvas.drawCircle(
        ui.Offset(doorRect.left - 5, h * 0.68),
        9.0,
        _winLitPaint..color = const ui.Color(0x38FFE082),
      );
      _winLitPaint.color = const ui.Color(0xFFFFE082);
    }
    canvas.drawCircle(ui.Offset(doorRect.left - 5, h * 0.68), 2.4, _knobPaint);

    final winW = w * 0.16;
    final winH = h * 0.15;
    for (final wx in <double>[w * 0.14, w * 0.70]) {
      final winRect = ui.Rect.fromLTWH(wx, h * 0.52, winW, winH);
      canvas.drawRect(winRect.inflate(1.5), _trimPaint);
      canvas.drawRect(winRect, isNight ? _winLitPaint : _winPaint);
      canvas.drawLine(
        ui.Offset(winRect.center.dx, winRect.top),
        ui.Offset(winRect.center.dx, winRect.bottom),
        _trimPaint..strokeWidth = 1.0,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(wx - 1.5, winRect.bottom + 1, winW + 3, 3.5),
        _flowerBoxPaint,
      );
      canvas.drawCircle(
        ui.Offset(wx + 4, winRect.bottom + 1),
        1.4,
        _blossomPaint,
      );
      canvas.drawCircle(
        ui.Offset(wx + winW - 4, winRect.bottom + 1),
        1.4,
        _blossomPaint,
      );
    }

    _drawSignboard(canvas, w, h);
  }

  void _drawSignboard(ui.Canvas canvas, double w, double h) {
    final signText = signboardTitle;
    if (_signParagraph == null || _cachedSignText != signText) {
      _cachedSignText = signText;
      final builder =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(
                textAlign: ui.TextAlign.center,
                fontSize: 6.2,
                fontWeight: ui.FontWeight.w700,
                height: 1.05,
              ),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF3E2723)))
            ..addText(signText);
      _signParagraph = builder.build()
        ..layout(const ui.ParagraphConstraints(width: 44));
    }

    final boardRect = ui.Rect.fromLTWH(w * 0.68, h * 0.80, 46, 17);
    canvas.drawRect(
      ui.Rect.fromLTWH(boardRect.center.dx - 2.2, boardRect.bottom - 1, 4.4, 9),
      _trimPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(boardRect, const ui.Radius.circular(2.5)),
      _trimPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        boardRect.deflate(1.5),
        const ui.Radius.circular(1.8),
      ),
      _wallPaint,
    );
    canvas.drawParagraph(
      _signParagraph!,
      ui.Offset(boardRect.left + 1, boardRect.top + 1.5),
    );
  }
}

/// Renders a 2.5D rustic red barn beside the animal pastures.
class BarnComponent extends WorldObject {
  BarnComponent({required super.hitbox})
    : super(
        id: 'barn',
        interactionLabel: 'Barn',
        solidHitbox: ui.Rect.fromLTWH(
          hitbox.left + 4,
          hitbox.top + hitbox.height * 0.36,
          hitbox.width - 8,
          hitbox.height * 0.64,
        ),
      );

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x36000000);
  static final ui.Paint _wallPaint = ui.Paint()
    ..color = const ui.Color(0xFFB33E30);
  static final ui.Paint _plankPaint = ui.Paint()
    ..color = const ui.Color(0xFF912C21)
    ..strokeWidth = 1.0;
  static final ui.Paint _roofPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _roofLightPaint = ui.Paint()
    ..color = const ui.Color(0xFF795548);
  static final ui.Paint _trimPaint = ui.Paint()
    ..color = const ui.Color(0xFFF5EFE6);
  static final ui.Paint _doorPaint = ui.Paint()
    ..color = const ui.Color(0xFF795548);
  static final ui.Paint _winPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFF59D);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;
  ui.Path? _roofPath;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final w = size.x;
    final h = size.y;

    canvas.drawOval(
      ui.Rect.fromLTWH(2, h * 0.86, w - 4, h * 0.18),
      _shadowPaint,
    );
    final wall = ui.Rect.fromLTWH(4, h * 0.35, w - 8, h * 0.65);
    canvas.drawRect(wall, _wallPaint);
    for (double px = 12; px < w - 8; px += 8) {
      canvas.drawLine(
        ui.Offset(px, h * 0.38),
        ui.Offset(px, h * 0.98),
        _plankPaint,
      );
    }
    canvas.drawRect(wall, _outlinePaint);

    _roofPath ??= ui.Path()
      ..moveTo(-2, h * 0.39)
      ..lineTo(w * 0.2, h * 0.14)
      ..lineTo(w * 0.5, h * 0.02)
      ..lineTo(w * 0.8, h * 0.14)
      ..lineTo(w + 2, h * 0.39)
      ..close();
    canvas.drawPath(_roofPath!, _roofPaint);
    canvas.drawLine(
      ui.Offset(w * 0.5, h * 0.03),
      ui.Offset(w * 0.8, h * 0.15),
      _roofLightPaint..strokeWidth = 2.0,
    );
    canvas.drawPath(_roofPath!, _outlinePaint);

    final doorRect = ui.Rect.fromLTWH(w * 0.28, h * 0.62, w * 0.44, h * 0.38);
    canvas.drawRect(doorRect.inflate(1.5), _trimPaint);
    canvas.drawRect(doorRect, _doorPaint);
    canvas.drawLine(
      doorRect.topLeft,
      doorRect.bottomRight,
      _trimPaint..strokeWidth = 1.4,
    );
    canvas.drawLine(
      doorRect.topRight,
      doorRect.bottomLeft,
      _trimPaint..strokeWidth = 1.4,
    );

    final loftRect = ui.Rect.fromLTWH(w * 0.41, h * 0.19, w * 0.18, h * 0.13);
    canvas.drawRect(loftRect.inflate(1.2), _trimPaint);
    canvas.drawRect(loftRect, _winPaint);
    canvas.drawLine(
      ui.Offset(loftRect.center.dx, loftRect.top),
      ui.Offset(loftRect.center.dx, loftRect.bottom),
      _trimPaint..strokeWidth = 1.2,
    );
  }
}

/// Tree trunk + ground shadow component. Only the trunk base has solid
/// collision so players can walk behind the foliage canopy rendered separately
/// by [TreeCanopyComponent] for true 2.5D depth sorting.
class TreeComponent extends WorldObject {
  TreeComponent({required super.hitbox})
    : super(
        id: 'tree',
        isSolid: true,
        priority: (hitbox.bottom - 4).toInt(),
        solidHitbox: ui.Rect.fromLTWH(
          hitbox.left + hitbox.width * 0.36,
          hitbox.top + hitbox.height * 0.74,
          hitbox.width * 0.28,
          hitbox.height * 0.22,
        ),
      );

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x3B000000);
  static final ui.Paint _trunkPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _barkHighlightPaint = ui.Paint()
    ..color = const ui.Color(0xFF7D5A4A);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.9;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final w = size.x;
    final h = size.y;

    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(w / 2, h - 3),
        width: w * 0.82,
        height: h * 0.22,
      ),
      _shadowPaint,
    );
    final trunkRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(w * 0.38, h * 0.48, w * 0.24, h * 0.49),
      const ui.Radius.circular(2.5),
    );
    canvas.drawRRect(trunkRect, _trunkPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.41, h * 0.50, w * 0.07, h * 0.43),
      _barkHighlightPaint,
    );
    canvas.drawRRect(trunkRect, _outlinePaint);
  }
}

/// Tree foliage canopy rendered with breeze sway and depth-sorted above the
/// player when behind the trunk.
class TreeCanopyComponent extends PositionComponent {
  TreeCanopyComponent({required ui.Rect treeRect})
    : super(
        position: vector_math.Vector2(treeRect.left, treeRect.top),
        size: vector_math.Vector2(treeRect.width, treeRect.height),
        priority: (treeRect.bottom - 2).toInt(),
      );

  double _swayTime = 0.0;

  static final ui.Paint _canopyDarkPaint = ui.Paint()
    ..color = const ui.Color(0xFF1E5E24);
  static final ui.Paint _canopyPaint = ui.Paint()
    ..color = const ui.Color(0xFF2E7D32);
  static final ui.Paint _canopyMidPaint = ui.Paint()
    ..color = const ui.Color(0xFF43A047);
  static final ui.Paint _canopyLightPaint = ui.Paint()
    ..color = const ui.Color(0xFF66BB6A);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF1A3E1D)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.9;

  void advanceSway(double dt) {
    _swayTime = (_swayTime + dt) % 100.0;
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    final sway = sin(_swayTime * 1.6 + position.x * 0.05) * 1.1;

    canvas.save();
    canvas.translate(sway, 0);
    canvas.drawCircle(ui.Offset(w * 0.5, h * 0.37), w * 0.45, _canopyDarkPaint);
    canvas.drawCircle(ui.Offset(w * 0.5, h * 0.37), w * 0.45, _outlinePaint);
    canvas.drawCircle(ui.Offset(w * 0.32, h * 0.35), w * 0.27, _canopyPaint);
    canvas.drawCircle(ui.Offset(w * 0.68, h * 0.35), w * 0.26, _canopyPaint);
    canvas.drawCircle(ui.Offset(w * 0.5, h * 0.27), w * 0.37, _canopyMidPaint);
    canvas.drawCircle(
      ui.Offset(w * 0.43, h * 0.22),
      w * 0.20,
      _canopyLightPaint,
    );
    canvas.restore();
  }
}

/// Small decorative berry bush — non-blocking so the player walks smoothly.
class BushComponent extends WorldObject {
  BushComponent({required super.hitbox}) : super(id: 'bush', isSolid: false);

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x2E000000);
  static final ui.Paint _bushDarkPaint = ui.Paint()
    ..color = const ui.Color(0xFF1B5E20);
  static final ui.Paint _bushPaint = ui.Paint()
    ..color = const ui.Color(0xFF2E7D32);
  static final ui.Paint _bushLightPaint = ui.Paint()
    ..color = const ui.Color(0xFF4CAF50);
  static final ui.Paint _berryPaint = ui.Paint()
    ..color = const ui.Color(0xFFFF7043);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final r = size.x / 2;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(r, size.y - 2),
        width: size.x * 0.92,
        height: size.y * 0.35,
      ),
      _shadowPaint,
    );
    canvas.drawCircle(ui.Offset(r, r * 1.05), r * 0.85, _bushDarkPaint);
    canvas.drawCircle(ui.Offset(r * 0.68, r * 0.95), r * 0.56, _bushPaint);
    canvas.drawCircle(ui.Offset(r * 1.32, r * 0.98), r * 0.52, _bushPaint);
    canvas.drawCircle(ui.Offset(r * 0.9, r * 0.72), r * 0.58, _bushLightPaint);
    canvas.drawCircle(ui.Offset(r * 0.68, r * 0.85), 1.5, _berryPaint);
    canvas.drawCircle(ui.Offset(r * 1.22, r * 0.75), 1.5, _berryPaint);
  }
}

/// Decorative swaying wildflower — never blocks movement.
class FlowerComponent extends PositionComponent {
  FlowerComponent({required ui.Offset position, required this.color})
    : super(
        position: vector_math.Vector2(position.dx, position.dy),
        size: vector_math.Vector2.all(9.0),
        priority: -24,
      );

  final ui.Color color;
  double _swayTime = 0.0;
  static final ui.Paint _petalPaint = ui.Paint();
  static final ui.Paint _centerPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFEE58);

  void advanceSway(double dt) {
    _swayTime = (_swayTime + dt) % 100.0;
  }

  @override
  void render(ui.Canvas canvas) {
    _petalPaint.color = color;
    final sway = sin(_swayTime * 2.2 + position.x * 0.08) * 0.8;
    final cx = size.x / 2 + sway;
    final cy = size.y / 2;
    canvas.drawCircle(ui.Offset(cx - 2.0, cy), 1.8, _petalPaint);
    canvas.drawCircle(ui.Offset(cx + 2.0, cy), 1.8, _petalPaint);
    canvas.drawCircle(ui.Offset(cx, cy - 2.0), 1.8, _petalPaint);
    canvas.drawCircle(ui.Offset(cx, cy + 2.0), 1.8, _petalPaint);
    canvas.drawCircle(ui.Offset(cx, cy), 1.5, _centerPaint);
  }
}

/// Decorative grass patch with gentle wind sway — never blocks movement.
class GrassPatchComponent extends PositionComponent {
  GrassPatchComponent({required ui.Offset position, required this.patchSize})
    : super(
        position: vector_math.Vector2(position.dx, position.dy),
        size: vector_math.Vector2(patchSize.width, patchSize.height),
        priority: -30,
      );

  final ui.Size patchSize;
  double _swayTime = 0.0;
  static final ui.Paint _grassPaint = ui.Paint()
    ..color = const ui.Color(0xFF5A9433);
  static final ui.Paint _bladePaint = ui.Paint()
    ..color = const ui.Color(0xFF84BC48)
    ..strokeWidth = 1.2
    ..strokeCap = ui.StrokeCap.round;

  void advanceSway(double dt) {
    _swayTime = (_swayTime + dt) % 100.0;
  }

  @override
  void render(ui.Canvas canvas) {
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(0, 0, patchSize.width, patchSize.height),
        const ui.Radius.circular(6.0),
      ),
      _grassPaint,
    );
    final sway = sin(_swayTime * 2.0 + position.y * 0.05) * 0.9;
    final midX = patchSize.width * 0.5;
    final midY = patchSize.height * 0.6;
    canvas.drawLine(
      ui.Offset(midX - 3, midY + 2),
      ui.Offset(midX - 4 + sway, midY - 4),
      _bladePaint,
    );
    canvas.drawLine(
      ui.Offset(midX + 2, midY + 2),
      ui.Offset(midX + 3 + sway, midY - 5),
      _bladePaint,
    );
  }
}

/// Small decorative river pebble cluster — non-blocking environmental accent.
class DecorativeStoneComponent extends PositionComponent {
  DecorativeStoneComponent({required ui.Offset position})
    : super(
        position: vector_math.Vector2(position.dx, position.dy),
        size: vector_math.Vector2(14, 10),
        priority: -22,
      );

  static final ui.Paint _stoneDark = ui.Paint()
    ..color = const ui.Color(0xFF7D7871);
  static final ui.Paint _stoneLight = ui.Paint()
    ..color = const ui.Color(0xFFA6A096);

  @override
  void render(ui.Canvas canvas) {
    canvas.drawOval(const ui.Rect.fromLTWH(0, 3, 9, 6), _stoneDark);
    canvas.drawOval(const ui.Rect.fromLTWH(1, 3, 7, 4), _stoneLight);
    canvas.drawOval(const ui.Rect.fromLTWH(7, 5, 6, 4.5), _stoneDark);
    canvas.drawOval(const ui.Rect.fromLTWH(8, 5, 4.5, 3), _stoneLight);
  }
}

/// Physical 2.5D timber fence around the player's crop field with a wide open
/// northern entrance matching the farmhouse path.
class FarmFenceBorderComponent extends WorldObject {
  FarmFenceBorderComponent({required super.hitbox})
    : super(id: 'farm_fence_border', isSolid: true, priority: -15);

  static const double gateGapLeft = 232.0;
  static const double gateGapRight = 282.0;

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x2B000000);
  static final ui.Paint _railPaint = ui.Paint()
    ..color = const ui.Color(0xFF8D6548);
  static final ui.Paint _railLightPaint = ui.Paint()
    ..color = const ui.Color(0xFFA97D5D);
  static final ui.Paint _postPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _capPaint = ui.Paint()
    ..color = const ui.Color(0xFFBC9B84);

  @override
  List<ui.Rect> get solidHitboxes {
    final l = position.x;
    final t = position.y;
    final r = l + size.x;
    final b = t + size.y;
    const thick = 7.0;
    return <ui.Rect>[
      ui.Rect.fromLTWH(l, t, gateGapLeft - l, thick),
      ui.Rect.fromLTWH(gateGapRight, t, r - gateGapRight, thick),
      ui.Rect.fromLTWH(l, b - thick, size.x, thick),
      ui.Rect.fromLTWH(l, t, thick, size.y),
      ui.Rect.fromLTWH(r - thick, t, thick, size.y),
    ];
  }

  @override
  void render(ui.Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final gapL = gateGapLeft - position.x;
    final gapR = gateGapRight - position.x;

    _drawHRail(canvas, 2, gapL, 1.8);
    _drawHRail(canvas, 2, gapL, 5.0);
    _drawHRail(canvas, gapR, w - 2, 1.8);
    _drawHRail(canvas, gapR, w - 2, 5.0);
    _drawHRail(canvas, 2, w - 2, h - 7.5);
    _drawHRail(canvas, 2, w - 2, h - 4.2);
    _drawVRail(canvas, 1.8, 2.0, h - 3);
    _drawVRail(canvas, 4.2, 2.0, h - 3);
    _drawVRail(canvas, w - 5.4, 2.0, h - 3);
    _drawVRail(canvas, w - 3.0, 2.0, h - 3);

    for (double x = 2.0; x <= w - 4; x += 26.0) {
      if (x <= gapL - 2 || x >= gapR) {
        _drawPost(canvas, x, 0.0);
      }
      _drawPost(canvas, x, h - 8.0);
    }
    _drawPost(canvas, gapL - 3, 0.0);
    _drawPost(canvas, gapR, 0.0);
    _drawPost(canvas, w - 6.0, 0.0);
    _drawPost(canvas, w - 6.0, h - 8.0);

    for (double y = 26.0; y < h - 10; y += 26.0) {
      _drawPost(canvas, 1.0, y);
      _drawPost(canvas, w - 6.0, y);
    }
  }

  void _drawHRail(ui.Canvas canvas, double x1, double x2, double y) {
    if (x2 <= x1) return;
    canvas.drawRect(ui.Rect.fromLTWH(x1, y + 2, x2 - x1, 3.0), _shadowPaint);
    canvas.drawRect(ui.Rect.fromLTWH(x1, y, x2 - x1, 3.0), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(x1, y, x2 - x1, 1.1), _railLightPaint);
  }

  void _drawVRail(ui.Canvas canvas, double x, double y1, double y2) {
    canvas.drawRect(ui.Rect.fromLTWH(x, y1, 3.2, y2 - y1), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(x, y1, 1.1, y2 - y1), _railLightPaint);
  }

  void _drawPost(ui.Canvas canvas, double x, double y) {
    canvas.drawRect(ui.Rect.fromLTWH(x, y + 2, 5, 9), _shadowPaint);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(x, y, 5, 9),
        const ui.Radius.circular(1.0),
      ),
      _postPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(x, y, 5, 2.2), _capPaint);
  }
}

/// Cozy town street lamp with warm glow pool during dusk and night.
class StreetLampComponent extends PositionComponent {
  StreetLampComponent({required ui.Offset position, this.isNightProvider})
    : super(
        position: vector_math.Vector2(position.dx, position.dy),
        size: vector_math.Vector2(12, 28),
        priority: (position.dy + 26).toInt(),
      );

  final bool Function()? isNightProvider;

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x30000000);
  static final ui.Paint _postPaint = ui.Paint()
    ..color = const ui.Color(0xFF37474F);
  static final ui.Paint _lanternPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFE082);
  static final ui.Paint _glowPaint = ui.Paint()
    ..color = const ui.Color(0x38FFD54F);

  @override
  void render(ui.Canvas canvas) {
    final isNight = isNightProvider?.call() ?? false;
    final cx = size.x / 2;
    if (isNight) {
      canvas.drawCircle(ui.Offset(cx, 7), 24, _glowPaint);
    }
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, size.y - 2),
        width: 10,
        height: 4,
      ),
      _shadowPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(cx - 1.5, 9, 3, size.y - 11), _postPaint);
    canvas.drawRect(ui.Rect.fromLTWH(cx - 3.5, 3, 7, 7), _postPaint);
    canvas.drawRect(ui.Rect.fromLTWH(cx - 2.2, 4.5, 4.4, 4.5), _lanternPaint);
  }
}

/// Renders a water pond with animated wave highlights and leaves a walkable
/// corridor under [bridgeRect] so players can cross the wooden bridge.
class WaterComponent extends WorldObject {
  WaterComponent({
    required super.hitbox,
    required this.animationTime,
    this.bridgeRect,
  }) : super(id: 'water', isSolid: true, priority: -20);

  double animationTime;
  final ui.Rect? bridgeRect;

  static final ui.Paint _shorePaint = ui.Paint()
    ..color = const ui.Color(0xFF81D4FA);
  static final ui.Paint _waterPaint = ui.Paint()
    ..color = const ui.Color(0xFF198AC6);
  static final ui.Paint _deepPaint = ui.Paint()
    ..color = const ui.Color(0xFF0E6BA3);
  static final ui.Paint _borderPaint = ui.Paint()
    ..color = const ui.Color(0xFF6B5344)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final ui.Paint _stonePaint = ui.Paint()
    ..color = const ui.Color(0xFF9E9488);
  static final ui.Paint _reedPaint = ui.Paint()
    ..color = const ui.Color(0xFF33691E)
    ..strokeWidth = 1.6;
  static final ui.Paint _wavePaint = ui.Paint()
    ..color = const ui.Color(0xB3E1F5FE)
    ..strokeWidth = 1.8
    ..strokeCap = ui.StrokeCap.round;
  static final ui.Paint _lilyPaint = ui.Paint()
    ..color = const ui.Color(0xFF4CAF50);
  static final ui.Paint _lotusPaint = ui.Paint()
    ..color = const ui.Color(0xFFF48FB1);

  @override
  List<ui.Rect> get solidHitboxes {
    if (bridgeRect == null) return super.solidHitboxes;
    final b = bridgeRect!;
    final result = <ui.Rect>[];
    if (b.left > hitbox.left) {
      result.add(
        ui.Rect.fromLTRB(hitbox.left, hitbox.top, b.left, hitbox.bottom),
      );
    }
    if (b.right < hitbox.right) {
      result.add(
        ui.Rect.fromLTRB(b.right, hitbox.top, hitbox.right, hitbox.bottom),
      );
    }
    return result;
  }

  @override
  void render(ui.Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final rect = ui.Rect.fromLTWH(0, 0, w, h);

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(18)),
      _shorePaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        rect.deflate(3.5),
        const ui.Radius.circular(15),
      ),
      _waterPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        rect.deflate(10),
        const ui.Radius.circular(12),
      ),
      _deepPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(18)),
      _borderPaint,
    );

    canvas.drawCircle(ui.Offset(w * 0.14, 3), 2.8, _stonePaint);
    canvas.drawCircle(ui.Offset(w * 0.86, 4), 2.5, _stonePaint);
    canvas.drawCircle(ui.Offset(w * 0.78, h - 3), 3.0, _stonePaint);
    canvas.drawLine(ui.Offset(8, h * 0.28), ui.Offset(6, h * 0.14), _reedPaint);
    canvas.drawLine(
      ui.Offset(12, h * 0.30),
      ui.Offset(13, h * 0.16),
      _reedPaint,
    );

    final lilyBob = sin(animationTime * 2.2) * 1.1;
    canvas.drawCircle(ui.Offset(w * 0.22, h * 0.72 + lilyBob), 4.5, _lilyPaint);
    canvas.drawCircle(
      ui.Offset(w * 0.22, h * 0.72 + lilyBob),
      1.8,
      _lotusPaint,
    );
    canvas.drawCircle(
      ui.Offset(w * 0.78, h * 0.34 - lilyBob * 0.8),
      3.8,
      _lilyPaint,
    );

    final shift = (animationTime * 20) % (w - 24);
    for (int i = 0; i < 3; i++) {
      final y = h * (0.26 + i * 0.23);
      final x = 12 + ((shift + i * 32) % (w - 30));
      canvas.drawLine(ui.Offset(x, y), ui.Offset(x + 14, y), _wavePaint);
    }
  }
}

/// Renders a walkable dirt path segment.
class PathComponent extends WorldObject {
  PathComponent({required super.hitbox})
    : super(id: 'path', isSolid: false, priority: -25);

  static final ui.Paint _fillPaint = ui.Paint()
    ..color = const ui.Color(0xFFC9A46B);
  static final ui.Paint _innerPaint = ui.Paint()
    ..color = const ui.Color(0xFFD6B580);
  static final ui.Paint _pebblePaint = ui.Paint()
    ..color = const ui.Color(0xFFB38D54);

  @override
  void render(ui.Canvas canvas) {
    final rect = ui.Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(8)),
      _fillPaint,
    );
    if (size.x > 10 && size.y > 10) {
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          rect.deflate(3.5),
          const ui.Radius.circular(5),
        ),
        _innerPaint,
      );
    }
    canvas.drawCircle(
      ui.Offset(size.x * 0.28, size.y * 0.35),
      1.8,
      _pebblePaint,
    );
    canvas.drawCircle(
      ui.Offset(size.x * 0.72, size.y * 0.68),
      1.5,
      _pebblePaint,
    );
  }
}

/// Renders a walkable wooden bridge over the pond.
class BridgeComponent extends WorldObject {
  BridgeComponent({required super.hitbox})
    : super(id: 'bridge', isSolid: false, priority: -15);

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x33000000);
  static final ui.Paint _plankPaint = ui.Paint()
    ..color = const ui.Color(0xFF9C7868);
  static final ui.Paint _plankLightPaint = ui.Paint()
    ..color = const ui.Color(0xFFB38F7E);
  static final ui.Paint _railPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);

  @override
  void render(ui.Canvas canvas) {
    final w = size.x;
    final h = size.y;

    canvas.drawRect(ui.Rect.fromLTWH(2, 3, w, h), _shadowPaint);
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, h), _plankPaint);
    canvas.drawRect(ui.Rect.fromLTWH(w * 0.2, 0, w * 0.6, h), _plankLightPaint);
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, 3.5, h), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(w - 3.5, 0, 3.5, h), _railPaint);
    for (double y = 8; y < h; y += 10) {
      canvas.drawLine(ui.Offset(3.5, y), ui.Offset(w - 3.5, y), _railPaint);
    }
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 5, 4), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(w - 5, 0, 5, 4), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(0, h - 4, 5, 4), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(w - 5, h - 4, 5, 4), _railPaint);
  }
}

/// Renders the General Store with striped awning, sign, display crate, and steps.
class GeneralStoreComponent extends WorldObject {
  GeneralStoreComponent({required super.hitbox, this.isNightProvider})
    : super(
        id: 'general_store',
        interactionLabel: 'General Store',
        solidHitbox: ui.Rect.fromLTWH(
          hitbox.left + 2,
          hitbox.top + hitbox.height * 0.36,
          hitbox.width - 4,
          hitbox.height * 0.64,
        ),
      );

  final bool Function()? isNightProvider;

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x36000000);
  static final ui.Paint _wallPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFF1C7);
  static final ui.Paint _plinthPaint = ui.Paint()
    ..color = const ui.Color(0xFF9C8B7A);
  static final ui.Paint _roofPaint = ui.Paint()
    ..color = const ui.Color(0xFF2E7D32);
  static final ui.Paint _awningCreamPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFFCF5);
  static final ui.Paint _signPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFD54F);
  static final ui.Paint _trimPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _doorPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _winPaint = ui.Paint()
    ..color = const ui.Color(0xFF90D5F5);
  static final ui.Paint _winLitPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFE082);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;
  ui.Path? _roofPath;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final w = size.x;
    final h = size.y;
    final isNight = isNightProvider?.call() ?? false;

    canvas.drawOval(
      ui.Rect.fromLTWH(2, h * 0.86, w - 4, h * 0.18),
      _shadowPaint,
    );
    final wall = ui.Rect.fromLTWH(2, h * 0.34, w - 4, h * 0.66);
    canvas.drawRect(wall, _wallPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(2, h * 0.90, w - 4, h * 0.10),
      _plinthPaint,
    );
    canvas.drawRect(wall, _outlinePaint);

    _roofPath ??= ui.Path()
      ..moveTo(-2, h * 0.37)
      ..lineTo(w * 0.5, 0)
      ..lineTo(w + 2, h * 0.37)
      ..close();
    canvas.drawPath(_roofPath!, _roofPaint);
    canvas.drawPath(_roofPath!, _outlinePaint);

    final awningY = h * 0.36;
    final stripeW = (w - 4) / 6;
    for (int i = 0; i < 6; i++) {
      canvas.drawRect(
        ui.Rect.fromLTWH(2 + i * stripeW, awningY, stripeW, h * 0.09),
        i.isEven ? _roofPaint : _awningCreamPaint,
      );
    }

    final signRect = ui.Rect.fromLTWH(w * 0.22, h * 0.20, w * 0.56, h * 0.12);
    canvas.drawRect(signRect.inflate(1.2), _trimPaint);
    canvas.drawRect(signRect, _signPaint);
    canvas.drawLine(
      ui.Offset(signRect.left + 6, signRect.center.dy),
      ui.Offset(signRect.right - 6, signRect.center.dy),
      _trimPaint..strokeWidth = 1.4,
    );

    final doorRect = ui.Rect.fromLTWH(w * 0.38, h * 0.66, w * 0.24, h * 0.34);
    canvas.drawRect(
      ui.Rect.fromLTWH(doorRect.left - 3, h * 0.96, doorRect.width + 6, 4.5),
      _plinthPaint,
    );
    canvas.drawRect(doorRect.inflate(1.2), _trimPaint);
    canvas.drawRect(doorRect, _doorPaint);
    canvas.drawCircle(
      ui.Offset(doorRect.right - 4, doorRect.center.dy),
      1.4,
      _signPaint,
    );
    if (isNight) {
      canvas.drawCircle(
        ui.Offset(doorRect.left - 4, h * 0.68),
        7.5,
        _winLitPaint..color = const ui.Color(0x36FFE082),
      );
      _winLitPaint.color = const ui.Color(0xFFFFE082);
    }
    canvas.drawCircle(ui.Offset(doorRect.left - 4, h * 0.68), 2.0, _signPaint);

    for (final wx in <double>[w * 0.11, w * 0.71]) {
      final winRect = ui.Rect.fromLTWH(wx, h * 0.51, w * 0.18, h * 0.16);
      canvas.drawRect(winRect.inflate(1.2), _trimPaint);
      canvas.drawRect(winRect, isNight ? _winLitPaint : _winPaint);
      canvas.drawLine(
        ui.Offset(winRect.center.dx, winRect.top),
        ui.Offset(winRect.center.dx, winRect.bottom),
        _trimPaint..strokeWidth = 1.0,
      );
    }
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(w * 0.10, h * 0.84, w * 0.19, h * 0.14),
        const ui.Radius.circular(1.5),
      ),
      _trimPaint,
    );
    canvas.drawCircle(ui.Offset(w * 0.16, h * 0.87), 2.2, _signPaint);
    canvas.drawCircle(ui.Offset(w * 0.23, h * 0.87), 2.2, _roofPaint);
  }
}

/// Renders a distinct 2.5D villager cottage customized per villager ID with
/// unique roof color, siding tint, porch step, flower boxes, and role props.
class VillagerHouseComponent extends WorldObject {
  VillagerHouseComponent({
    required super.hitbox,
    required this.npcId,
    this.isNightProvider,
  }) : super(
         id: 'house_$npcId',
         interactionLabel: 'Home',
         solidHitbox: ui.Rect.fromLTWH(
           hitbox.left + 3,
           hitbox.top + hitbox.height * 0.38,
           hitbox.width - 6,
           hitbox.height * 0.62,
         ),
       );

  final String npcId;
  final bool Function()? isNightProvider;

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x33000000);
  static final ui.Paint _wallPaint = ui.Paint();
  static final ui.Paint _plinthPaint = ui.Paint()
    ..color = const ui.Color(0xFFA19487);
  static final ui.Paint _roofPaint = ui.Paint();
  static final ui.Paint _trimPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _doorPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _winPaint = ui.Paint()
    ..color = const ui.Color(0xFF90D5F5);
  static final ui.Paint _winLitPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFE082);
  static final ui.Paint _flowerPaint = ui.Paint()
    ..color = const ui.Color(0xFF558B2F);
  static final ui.Paint _accentPaint = ui.Paint();
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;
  ui.Path? _roofPath;

  (ui.Color roof, ui.Color wall, ui.Color accent) get _styleForNpc {
    return switch (npcId) {
      'npc_mayor_mara' => (
        const ui.Color(0xFFA94438),
        const ui.Color(0xFFFFF5E6),
        const ui.Color(0xFFFFD54F),
      ),
      'npc_farmer_tom' => (
        const ui.Color(0xFF4F7350),
        const ui.Color(0xFFE7D6BE),
        const ui.Color(0xFFE6BE53),
      ),
      'npc_resident_luna' => (
        const ui.Color(0xFF7B578C),
        const ui.Color(0xFFF9EFF6),
        const ui.Color(0xFFF48FB1),
      ),
      'npc_carpenter_sam' => (
        const ui.Color(0xFF4E6B8A),
        const ui.Color(0xFFE8D9C5),
        const ui.Color(0xFF8D6E63),
      ),
      'npc_gardener_elsa' => (
        const ui.Color(0xFF548A5E),
        const ui.Color(0xFFF2F5E8),
        const ui.Color(0xFFFF7043),
      ),
      'npc_fisher_leo' => (
        const ui.Color(0xFF7A5643),
        const ui.Color(0xFFE3EDF2),
        const ui.Color(0xFF42A5F5),
      ),
      _ => (
        const ui.Color(0xFF8D4E3B),
        const ui.Color(0xFFF3ECE6),
        const ui.Color(0xFFFFCA28),
      ),
    };
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final w = size.x;
    final h = size.y;
    final isNight = isNightProvider?.call() ?? false;
    final style = _styleForNpc;

    canvas.drawOval(
      ui.Rect.fromLTWH(2, h * 0.86, w - 4, h * 0.18),
      _shadowPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.72, h * 0.06, w * 0.1, h * 0.22),
      _trimPaint,
    );

    final wallRect = ui.Rect.fromLTWH(2, h * 0.36, w - 4, h * 0.64);
    _wallPaint.color = style.$2;
    canvas.drawRect(wallRect, _wallPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(2, h * 0.90, w - 4, h * 0.10),
      _plinthPaint,
    );
    canvas.drawRect(wallRect, _outlinePaint);

    _roofPath ??= ui.Path()
      ..moveTo(-2, h * 0.40)
      ..lineTo(w * 0.5, 0)
      ..lineTo(w + 2, h * 0.40)
      ..close();
    _roofPaint.color = style.$1;
    canvas.drawPath(_roofPath!, _roofPaint);
    canvas.drawLine(
      ui.Offset(w * 0.22, h * 0.22),
      ui.Offset(w * 0.78, h * 0.22),
      _accentPaint
        ..color = const ui.Color(0x30FFFFFF)
        ..strokeWidth = 1.2,
    );
    canvas.drawPath(_roofPath!, _outlinePaint);
    canvas.drawRect(ui.Rect.fromLTWH(2, h * 0.36, w - 4, 3.5), _trimPaint);

    final doorRect = ui.Rect.fromLTWH(w * 0.4, h * 0.70, w * 0.2, h * 0.30);
    canvas.drawRect(
      ui.Rect.fromLTWH(doorRect.left - 3, h * 0.96, doorRect.width + 6, 4),
      _plinthPaint,
    );
    canvas.drawRect(doorRect.inflate(1.0), _trimPaint);
    canvas.drawRect(doorRect, _doorPaint);
    _accentPaint.color = const ui.Color(0xFFFFD54F);
    canvas.drawCircle(
      ui.Offset(doorRect.right - 3, doorRect.center.dy),
      1.2,
      _accentPaint,
    );
    if (isNight) {
      canvas.drawCircle(
        ui.Offset(doorRect.left - 3.5, h * 0.72),
        6.5,
        _winLitPaint..color = const ui.Color(0x36FFE082),
      );
      _winLitPaint.color = const ui.Color(0xFFFFE082);
    }

    _accentPaint.color = style.$3;
    canvas.drawCircle(ui.Offset(w * 0.5, h * 0.22), 3.0, _accentPaint);

    for (final wx in <double>[w * 0.14, w * 0.71]) {
      final winRect = ui.Rect.fromLTWH(wx, h * 0.50, w * 0.15, h * 0.14);
      canvas.drawRect(winRect.inflate(1.0), _trimPaint);
      canvas.drawRect(winRect, isNight ? _winLitPaint : _winPaint);
      canvas.drawLine(
        ui.Offset(winRect.center.dx, winRect.top),
        ui.Offset(winRect.center.dx, winRect.bottom),
        _trimPaint..strokeWidth = 0.9,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(wx - 1, winRect.bottom + 1, w * 0.15 + 2, 2.5),
        _flowerPaint,
      );
      canvas.drawCircle(
        ui.Offset(wx + w * 0.075, winRect.bottom + 1.5),
        1.4,
        _accentPaint,
      );
    }

    switch (npcId) {
      case 'npc_farmer_tom':
        _accentPaint.color = const ui.Color(0xFF795548);
        canvas.drawCircle(ui.Offset(w * 0.83, h * 0.86), 2.3, _accentPaint);
        canvas.drawCircle(ui.Offset(w * 0.89, h * 0.86), 2.3, _accentPaint);
        canvas.drawCircle(ui.Offset(w * 0.86, h * 0.80), 2.3, _accentPaint);
      case 'npc_gardener_elsa':
        canvas.drawCircle(ui.Offset(w * 0.18, h * 0.88), 3.0, _flowerPaint);
        canvas.drawCircle(ui.Offset(w * 0.82, h * 0.88), 3.0, _flowerPaint);
        _accentPaint.color = const ui.Color(0xFFFF7043);
        canvas.drawCircle(ui.Offset(w * 0.18, h * 0.86), 1.4, _accentPaint);
        canvas.drawCircle(ui.Offset(w * 0.82, h * 0.86), 1.4, _accentPaint);
      case 'npc_fisher_leo':
        _accentPaint.color = const ui.Color(0xFFFF7043);
        canvas.drawCircle(ui.Offset(w * 0.83, h * 0.74), 3.2, _accentPaint);
        _accentPaint.color = const ui.Color(0xFFFFFFFF);
        canvas.drawCircle(ui.Offset(w * 0.83, h * 0.74), 1.5, _accentPaint);
      case 'npc_carpenter_sam':
        _accentPaint.color = const ui.Color(0xFFA1785A);
        canvas.drawRect(
          ui.Rect.fromLTWH(w * 0.10, h * 0.82, w * 0.22, 3.0),
          _accentPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(w * 0.12, h * 0.87, w * 0.18, 3.0),
          _accentPaint,
        );
      case 'npc_resident_luna':
        _accentPaint.color = const ui.Color(0xFFFFD54F);
        canvas.drawCircle(ui.Offset(w * 0.5, h * 0.14), 2.0, _accentPaint);
        _accentPaint.color = const ui.Color(0xFFF48FB1);
        canvas.drawCircle(ui.Offset(w * 0.22, h * 0.88), 2.2, _accentPaint);
      case 'npc_mayor_mara':
        _accentPaint.color = const ui.Color(0xFFFFD54F);
        canvas.drawCircle(ui.Offset(w * 0.30, h * 0.76), 2.1, _accentPaint);
        canvas.drawCircle(ui.Offset(w * 0.70, h * 0.76), 2.1, _accentPaint);
    }
  }
}

/// Renders a town notice board.
class NoticeBoardComponent extends WorldObject {
  NoticeBoardComponent({required super.hitbox})
    : super(
        id: 'notice_board',
        isSolid: false,
        interactionLabel: 'Notice Board',
      );

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x2E000000);
  static final ui.Paint _woodPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _boardPaint = ui.Paint()
    ..color = const ui.Color(0xFF8D6E63);
  static final ui.Paint _paperPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFFCF5);
  static final ui.Paint _pinPaint = ui.Paint()
    ..color = const ui.Color(0xFFD84315);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    canvas.drawOval(
      ui.Rect.fromLTWH(w * 0.2, h * 0.88, w * 0.6, h * 0.16),
      _shadowPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.42, h * 0.5, w * 0.16, h * 0.5),
      _woodPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(0, 0, w, h * 0.58),
        const ui.Radius.circular(2),
      ),
      _woodPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(2, 3, w - 4, h * 0.52 - 2), _boardPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.14, h * 0.10, w * 0.34, h * 0.28),
      _paperPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.54, h * 0.14, w * 0.32, h * 0.24),
      _paperPaint,
    );
    canvas.drawCircle(ui.Offset(w * 0.31, h * 0.12), 1.3, _pinPaint);
    canvas.drawCircle(ui.Offset(w * 0.70, h * 0.16), 1.3, _pinPaint);
  }
}

/// Renders a park bench.
class ParkBenchComponent extends WorldObject {
  ParkBenchComponent({required super.hitbox})
    : super(id: 'park_bench', isSolid: false, interactionLabel: 'Park Bench');

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x2E000000);
  static final ui.Paint _darkWoodPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _seatPaint = ui.Paint()
    ..color = const ui.Color(0xFF9C7868);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    canvas.drawOval(
      ui.Rect.fromLTWH(2, h * 0.85, w - 4, h * 0.2),
      _shadowPaint,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(1, 0, w - 2, h * 0.50),
        const ui.Radius.circular(2),
      ),
      _darkWoodPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(3, h * 0.14, w - 6, h * 0.12), _seatPaint);
    canvas.drawRect(ui.Rect.fromLTWH(0, h * 0.52, w, h * 0.26), _seatPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.14, h * 0.78, w * 0.12, h * 0.22),
      _darkWoodPaint,
    );
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.74, h * 0.78, w * 0.12, h * 0.22),
      _darkWoodPaint,
    );
  }
}

/// Renders a community garden plot with watered/blooming state.
class CommunityGardenComponent extends WorldObject {
  CommunityGardenComponent({required super.hitbox})
    : super(
        id: 'community_garden',
        isSolid: false,
        interactionLabel: 'Community Garden',
        priority: -18,
      );

  bool _isWatered = false;
  bool get isWatered => _isWatered;

  void markWatered() {
    _isWatered = true;
  }

  void resetDaily() {
    _isWatered = false;
  }

  static final ui.Paint _borderPaint = ui.Paint()
    ..color = const ui.Color(0xFF6D4C3D)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final ui.Paint _soilPaint = ui.Paint()
    ..color = const ui.Color(0xFF6D4C41);
  static final ui.Paint _wetSoilPaint = ui.Paint()
    ..color = const ui.Color(0xFF4A332B);
  static final ui.Paint _plantPaint = ui.Paint()
    ..color = const ui.Color(0xFF4CAF50);
  static final ui.Paint _plantLightPaint = ui.Paint()
    ..color = const ui.Color(0xFF8BC34A);
  static final ui.Paint _flowerPaint = ui.Paint()
    ..color = const ui.Color(0xFFFF7043);
  static final ui.Paint _flowerGoldPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFD54F);
  static final ui.Paint _dewPaint = ui.Paint()
    ..color = const ui.Color(0xFF81D4FA);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    final rect = ui.Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(rect, _isWatered ? _wetSoilPaint : _soilPaint);
    canvas.drawRect(rect, _borderPaint);

    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 3; j++) {
        final cx = w * 0.2 + i * w * 0.2;
        final cy = h * 0.2 + j * h * 0.3;
        canvas.drawCircle(ui.Offset(cx, cy), 5.2, _plantPaint);
        canvas.drawCircle(ui.Offset(cx - 1.2, cy - 1.2), 2.4, _plantLightPaint);
        if (_isWatered) {
          canvas.drawCircle(ui.Offset(cx + 2.8, cy - 2.2), 1.4, _dewPaint);
        }
      }
    }
    canvas.drawCircle(ui.Offset(w * 0.12, h * 0.15), 3.6, _flowerPaint);
    canvas.drawCircle(ui.Offset(w * 0.88, h * 0.85), 3.6, _flowerPaint);
    canvas.drawCircle(ui.Offset(w * 0.88, h * 0.15), 3.2, _flowerGoldPaint);
    if (_isWatered) {
      canvas.drawCircle(ui.Offset(w * 0.12, h * 0.85), 3.4, _flowerGoldPaint);
      canvas.drawCircle(ui.Offset(w * 0.50, h * 0.50), 3.2, _flowerPaint);
    }
  }
}

/// Safe fenced neighborhood playground park for child NPCs.
class PlaygroundComponent extends WorldObject {
  PlaygroundComponent({required super.hitbox})
    : super(
        id: 'neighborhood_playground',
        isSolid: false,
        interactionLabel: 'Neighborhood Playground',
        priority: -18,
      );

  static final ui.Paint _turfPaint = ui.Paint()
    ..color = const ui.Color(0xFF9CCC65);
  static final ui.Paint _sandPaint = ui.Paint()
    ..color = const ui.Color(0xFFF3D59B);
  static final ui.Paint _fencePaint = ui.Paint()
    ..color = const ui.Color(0xFF8D6E63);
  static final ui.Paint _slidePaint = ui.Paint()
    ..color = const ui.Color(0xFFE57373);
  static final ui.Paint _trimPaint = ui.Paint()
    ..color = const ui.Color(0xFF4FC3F7);
  static final ui.Paint _ballPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFCA28);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF3E2723)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.6;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    final rect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 0, w, h),
      const ui.Radius.circular(8),
    );
    canvas.drawRRect(rect, _turfPaint);
    canvas.drawRRect(rect, _outlinePaint);

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(w * 0.54, h * 0.48, w * 0.34, h * 0.34),
        const ui.Radius.circular(5),
      ),
      _sandPaint,
    );

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(w * 0.14, h * 0.18, w * 0.24, 14),
        const ui.Radius.circular(3),
      ),
      _slidePaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(w * 0.14, h * 0.12, 8, 18), _trimPaint);

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(w * 0.60, h * 0.16, 26, 9),
        const ui.Radius.circular(2),
      ),
      _fencePaint,
    );

    canvas.drawCircle(ui.Offset(w * 0.70, h * 0.65), 4.2, _ballPaint);
    canvas.drawCircle(ui.Offset(w * 0.70, h * 0.65), 4.2, _outlinePaint);

    for (double x = 8; x < w - 6; x += 14) {
      canvas.drawRect(ui.Rect.fromLTWH(x, 0, 4, 6), _fencePaint);
      if (x < w * 0.32 || x > w * 0.62) {
        canvas.drawRect(ui.Rect.fromLTWH(x, h - 6, 4, 6), _fencePaint);
      }
    }
  }
}

/// Renders a colorful open-air Market Stall for selling farm goods.
class MarketStallComponent extends WorldObject {
  MarketStallComponent({required super.hitbox})
    : super(
        id: 'market_stall',
        isSolid: true,
        interactionLabel: 'Market Stall',
        solidHitbox: ui.Rect.fromLTWH(
          hitbox.left + 4,
          hitbox.top + hitbox.height * 0.42,
          hitbox.width - 8,
          hitbox.height * 0.58,
        ),
      );

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x30000000);
  static final ui.Paint _woodPaint = ui.Paint()
    ..color = const ui.Color(0xFF7D5438);
  static final ui.Paint _counterPaint = ui.Paint()
    ..color = const ui.Color(0xFF9C6D49);
  static final ui.Paint _awningRed = ui.Paint()
    ..color = const ui.Color(0xFFC84B31);
  static final ui.Paint _awningCream = ui.Paint()
    ..color = const ui.Color(0xFFF9F1DC);
  static final ui.Paint _producePaint = ui.Paint();
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    canvas.drawOval(
      ui.Rect.fromLTWH(2, h * 0.84, w - 4, h * 0.22),
      _shadowPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(8, h * 0.34, 5, h * 0.62), _woodPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(w - 13, h * 0.34, 5, h * 0.62),
      _woodPaint,
    );
    final counter = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(4, h * 0.56, w - 8, h * 0.42),
      const ui.Radius.circular(2),
    );
    canvas.drawRRect(counter, _counterPaint);
    canvas.drawRRect(counter, _outlinePaint);

    // Produce baskets on the counter
    const colors = [
      ui.Color(0xFFE53935),
      ui.Color(0xFFFFA726),
      ui.Color(0xFF66BB6A),
      ui.Color(0xFFFFD54F),
    ];
    for (int i = 0; i < 4; i++) {
      _producePaint.color = colors[i];
      canvas.drawCircle(
        ui.Offset(15 + i * ((w - 30) / 3), h * 0.63),
        4.5,
        _producePaint,
      );
    }

    // Striped market awning
    const stripes = 6;
    final sw = w / stripes;
    for (int i = 0; i < stripes; i++) {
      canvas.drawRect(
        ui.Rect.fromLTWH(i * sw, 2, sw + 0.5, h * 0.38),
        i.isEven ? _awningRed : _awningCream,
      );
    }
    canvas.drawRect(ui.Rect.fromLTWH(0, 2, w, h * 0.38), _outlinePaint);
  }
}

/// Parameterized 2.5D District 3 commercial/civic building with signboard & emblem.
class DistrictBuildingComponent extends WorldObject {
  DistrictBuildingComponent({
    required super.id,
    required super.hitbox,
    required this.signTitle,
    required this.roofColor,
    required this.wallColor,
    required this.accentColor,
    required this.emblemKind,
    this.isNightProvider,
  }) : super(
         interactionLabel: signTitle,
         solidHitbox: ui.Rect.fromLTWH(
           hitbox.left + 4,
           hitbox.top + hitbox.height * 0.34,
           hitbox.width - 8,
           hitbox.height * 0.66,
         ),
       );

  final String signTitle;
  final ui.Color roofColor;
  final ui.Color wallColor;
  final ui.Color accentColor;
  final String emblemKind;
  final bool Function()? isNightProvider;

  ui.Paragraph? _signParagraph;

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x36000000);
  static final ui.Paint _paint = ui.Paint();
  static final ui.Paint _doorPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _winPaint = ui.Paint()
    ..color = const ui.Color(0xFF9BE0F8);
  static final ui.Paint _winLitPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFE082);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.1;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    final isNight = isNightProvider?.call() ?? false;

    canvas.drawOval(
      ui.Rect.fromLTWH(2, h * 0.87, w - 4, h * 0.17),
      _shadowPaint,
    );

    final wall = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(4, h * 0.32, w - 8, h * 0.68),
      const ui.Radius.circular(2.5),
    );
    _paint.color = wallColor;
    canvas.drawRRect(wall, _paint);
    canvas.drawRRect(wall, _outlinePaint);

    // Roof / cornice
    final roof = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 4, w, h * 0.32),
      const ui.Radius.circular(3),
    );
    _paint.color = roofColor;
    canvas.drawRRect(roof, _paint);
    canvas.drawRRect(roof, _outlinePaint);

    // Accent trim band
    _paint.color = accentColor;
    canvas.drawRect(ui.Rect.fromLTWH(4, h * 0.31, w - 8, 5), _paint);

    // Door
    final door = ui.Rect.fromCenter(
      center: ui.Offset(w * 0.5, h * 0.82),
      width: w * 0.22,
      height: h * 0.34,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(door, const ui.Radius.circular(2)),
      _doorPaint,
    );

    // Windows
    for (final wx in [w * 0.20, w * 0.80]) {
      final win = ui.Rect.fromCenter(
        center: ui.Offset(wx, h * 0.62),
        width: w * 0.18,
        height: h * 0.22,
      );
      canvas.drawRect(win, isNight ? _winLitPaint : _winPaint);
      canvas.drawRect(win, _outlinePaint);
    }

    // Emblem badge on roof (cross for clinic, coin for bank, etc.)
    if (emblemKind == 'cross') {
      _paint.color = const ui.Color(0xFFD32F2F);
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(w * 0.84, h * 0.18),
          width: 10,
          height: 3.5,
        ),
        _paint,
      );
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(w * 0.84, h * 0.18),
          width: 3.5,
          height: 10,
        ),
        _paint,
      );
    } else if (emblemKind == 'coin') {
      _paint.color = const ui.Color(0xFFFFD54F);
      canvas.drawCircle(ui.Offset(w * 0.84, h * 0.18), 5.5, _paint);
    } else if (emblemKind == 'shield') {
      _paint.color = const ui.Color(0xFFFFD54F);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset(w * 0.84, h * 0.18),
            width: 9,
            height: 10,
          ),
          const ui.Radius.circular(2),
        ),
        _paint,
      );
    }

    // Signboard
    final signRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(w * 0.5, h * 0.20),
        width: w * 0.58,
        height: 15,
      ),
      const ui.Radius.circular(2.5),
    );
    _paint.color = const ui.Color(0xFFFFF8E6);
    canvas.drawRRect(signRect, _paint);
    canvas.drawRRect(signRect, _outlinePaint);

    _signParagraph ??=
        (ui.ParagraphBuilder(
                ui.ParagraphStyle(
                  textAlign: ui.TextAlign.center,
                  fontSize: 6.2,
                  fontWeight: ui.FontWeight.w700,
                ),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF2B2118)))
              ..addText(signTitle))
            .build()
          ..layout(ui.ParagraphConstraints(width: w * 0.54));
    canvas.drawParagraph(_signParagraph!, ui.Offset(w * 0.23, h * 0.15));
  }
}

/// Renders a wooden Farm Storage Chest outside the farmhouse/barn.
class StorageChestComponent extends WorldObject {
  StorageChestComponent({required super.hitbox})
    : super(
        id: 'farm_storage_chest',
        isSolid: true,
        interactionLabel: 'Farm Storage',
      );

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x32000000);
  static final ui.Paint _woodPaint = ui.Paint()
    ..color = const ui.Color(0xFF7B4F2E);
  static final ui.Paint _lidPaint = ui.Paint()
    ..color = const ui.Color(0xFF9C6942);
  static final ui.Paint _bandPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _latchPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFD54F);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    canvas.drawOval(
      ui.Rect.fromLTWH(1, h * 0.78, w - 2, h * 0.28),
      _shadowPaint,
    );
    final body = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(1, h * 0.25, w - 2, h * 0.70),
      const ui.Radius.circular(2.5),
    );
    canvas.drawRRect(body, _woodPaint);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(0.5, 1, w - 1, h * 0.38),
        const ui.Radius.circular(2.5),
      ),
      _lidPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(4, 2, 2.5, h * 0.86), _bandPaint);
    canvas.drawRect(ui.Rect.fromLTWH(w - 6.5, 2, 2.5, h * 0.86), _bandPaint);
    canvas.drawRect(
      ui.Rect.fromCenter(
        center: ui.Offset(w * 0.5, h * 0.44),
        width: 4.5,
        height: 4.5,
      ),
      _latchPaint,
    );
    canvas.drawRRect(body, _outlinePaint);
  }
}

/// Wool Packing Station placed outside the barn/sheep meadow for turning
/// raw sheared wool into Packaged Wool.
class WoolPackingStationComponent extends WorldObject {
  WoolPackingStationComponent({required super.hitbox})
    : super(
        id: 'wool_packing_station',
        isSolid: true,
        interactionLabel: 'Wool Packing Table',
      );

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x2E000000);
  static final ui.Paint _tablePaint = ui.Paint()
    ..color = const ui.Color(0xFF8D6E63);
  static final ui.Paint _topPaint = ui.Paint()
    ..color = const ui.Color(0xFFBC8F66);
  static final ui.Paint _woolPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFF8E1);
  static final ui.Paint _ribbonPaint = ui.Paint()
    ..color = const ui.Color(0xFF4F7A54);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    canvas.drawOval(
      ui.Rect.fromLTWH(1, h * 0.78, w - 2, h * 0.28),
      _shadowPaint,
    );
    canvas.drawRect(ui.Rect.fromLTWH(3, h * 0.45, 4, h * 0.48), _tablePaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(w - 7, h * 0.45, 4, h * 0.48),
      _tablePaint,
    );
    final top = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(1, h * 0.18, w - 2, h * 0.42),
      const ui.Radius.circular(2.5),
    );
    canvas.drawRRect(top, _topPaint);
    canvas.drawRRect(top, _outlinePaint);
    final bundle = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(w * 0.5, h * 0.25),
        width: 12,
        height: 8,
      ),
      const ui.Radius.circular(3),
    );
    canvas.drawRRect(bundle, _woolPaint);
    canvas.drawRect(
      ui.Rect.fromCenter(
        center: ui.Offset(w * 0.5, h * 0.25),
        width: 3,
        height: 8,
      ),
      _ribbonPaint,
    );
    canvas.drawRRect(bundle, _outlinePaint);
  }
}

/// Manages all environment objects in the game world.
class EnvironmentManager extends Component {
  EnvironmentManager({this.isNightProvider});

  final bool Function()? isNightProvider;
  final List<WorldObject> _objects = <WorldObject>[];
  final List<TreeCanopyComponent> _canopies = <TreeCanopyComponent>[];
  final List<FlowerComponent> _flowers = <FlowerComponent>[];
  final List<GrassPatchComponent> _grassPatches = <GrassPatchComponent>[];
  bool _farmInitialized = false;
  bool _townInitialized = false;

  static const ui.Rect farmPlotFenceRect = ui.Rect.fromLTWH(44, 466, 282, 194);
  static const ui.Rect pondRect = ui.Rect.fromLTWH(542, 412, 120, 72);
  static const ui.Rect bridgeRect = ui.Rect.fromLTWH(584, 412, 36, 72);
  static const ui.Rect playgroundRect = ui.Rect.fromLTWH(805, 405, 118, 86);
  static const ui.Rect playgroundSafeAreaRect = ui.Rect.fromLTWH(
    816,
    418,
    96,
    60,
  );

  FarmhouseComponent? _farmhouseComponent;

  List<WorldObject> get objects => List.unmodifiable(_objects);

  void setFarmhouseOwnerName(String name) {
    _farmhouseComponent?.ownerName = name;
  }

  List<ui.Rect> get solidHitboxes {
    final result = <ui.Rect>[];
    for (final obj in _objects) {
      result.addAll(obj.solidHitboxes);
    }
    return result;
  }

  WorldObject? objectNear(vector_math.Vector2 worldPosition, double range) {
    for (final obj in _objects) {
      final center = obj.hitbox.center;
      final diff = vector_math.Vector2(
        center.dx - worldPosition.x,
        center.dy - worldPosition.y,
      );
      if (diff.length <= range) {
        return obj;
      }
    }
    return null;
  }

  WorldObject? objectOverlapping(ui.Rect rect, {String? id}) {
    for (final obj in _objects) {
      if (id != null && obj.id != id) continue;
      if (obj.hitbox.inflate(16).overlaps(rect)) {
        return obj;
      }
    }
    return null;
  }

  CommunityGardenComponent? _communityGarden;

  CommunityGardenComponent? get communityGarden => _communityGarden;

  void addObject(WorldObject object) {
    _objects.add(object);
    add(object);
  }

  /// Initializes the starting farm environment.
  void initializeStartingFarm() {
    if (_farmInitialized) return;
    _farmInitialized = true;
    _addPaths();
    _addFarmFenceBorder();
    _addFarmhouse();
    _addStorageChest();
    _addWoolPackingStation();
    _addBarn();
    _addTrees();
    _addBushes();
    _addWater();
    _addBridge();
    _addDecorations();
  }

  /// Initializes the town environment connected to the farm.
  void initializeTown() {
    if (_townInitialized) return;
    _townInitialized = true;
    _addTownPaths();
    _addGeneralStore();
    _addDistrict3Buildings();
    _addVillagerHouses();
    _addNoticeBoard();
    _addParkBench();
    _addCommunityGarden();
    _addPlayground();
    _addTownTrees();
    _addStreetLamps();
  }

  void _addDistrict3Buildings() {
    addObject(
      DistrictBuildingComponent(
        id: 'supermarket',
        hitbox: const ui.Rect.fromLTWH(965, 118, 130, 92),
        signTitle: 'SUPERMARKET',
        roofColor: const ui.Color(0xFF2E7D5B),
        wallColor: const ui.Color(0xFFFFF7E8),
        accentColor: const ui.Color(0xFFFFB74D),
        emblemKind: 'market',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      MarketStallComponent(hitbox: const ui.Rect.fromLTWH(1135, 148, 92, 62)),
    );
    addObject(
      DistrictBuildingComponent(
        id: 'restaurant',
        hitbox: const ui.Rect.fromLTWH(1265, 122, 126, 88),
        signTitle: 'BISTRO',
        roofColor: const ui.Color(0xFFA63D2E),
        wallColor: const ui.Color(0xFFFFF1DC),
        accentColor: const ui.Color(0xFFD99A26),
        emblemKind: 'bistro',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      DistrictBuildingComponent(
        id: 'hiring_office',
        hitbox: const ui.Rect.fromLTWH(965, 310, 110, 82),
        signTitle: 'HIRING OFFICE',
        roofColor: const ui.Color(0xFF5D6D47),
        wallColor: const ui.Color(0xFFF4EFE4),
        accentColor: const ui.Color(0xFF8D6E63),
        emblemKind: 'board',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      DistrictBuildingComponent(
        id: 'town_bank',
        hitbox: const ui.Rect.fromLTWH(1142, 312, 108, 80),
        signTitle: 'TOWN BANK',
        roofColor: const ui.Color(0xFF7B6340),
        wallColor: const ui.Color(0xFFF6F2E9),
        accentColor: const ui.Color(0xFFD4A017),
        emblemKind: 'coin',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      DistrictBuildingComponent(
        id: 'town_hospital',
        hitbox: const ui.Rect.fromLTWH(1278, 312, 116, 80),
        signTitle: 'CLINIC',
        roofColor: const ui.Color(0xFF428EA6),
        wallColor: const ui.Color(0xFFFFFFFF),
        accentColor: const ui.Color(0xFFE53935),
        emblemKind: 'cross',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      DistrictBuildingComponent(
        id: 'police_station',
        hitbox: const ui.Rect.fromLTWH(1142, 476, 110, 80),
        signTitle: 'POLICE',
        roofColor: const ui.Color(0xFF335C81),
        wallColor: const ui.Color(0xFFEFF3F8),
        accentColor: const ui.Color(0xFFFFD54F),
        emblemKind: 'shield',
        isNightProvider: isNightProvider,
      ),
    );
  }

  void _addFarmhouse() {
    _farmhouseComponent = FarmhouseComponent(
      hitbox: const ui.Rect.fromLTWH(180, 120, 150, 125),
      isNightProvider: isNightProvider,
    );
    addObject(_farmhouseComponent!);
  }

  void _addStorageChest() {
    addObject(
      StorageChestComponent(hitbox: const ui.Rect.fromLTWH(144, 220, 26, 22)),
    );
  }

  void _addWoolPackingStation() {
    addObject(
      WoolPackingStationComponent(
        hitbox: const ui.Rect.fromLTWH(504, 322, 36, 22),
      ),
    );
  }

  void _addBarn() {
    addObject(
      BarnComponent(hitbox: const ui.Rect.fromLTWH(370, 190, 125, 105)),
    );
  }

  void _addFarmFenceBorder() {
    addObject(FarmFenceBorderComponent(hitbox: farmPlotFenceRect));
  }

  void _addGeneralStore() {
    addObject(
      GeneralStoreComponent(
        hitbox: const ui.Rect.fromLTWH(540, 145, 115, 80),
        isNightProvider: isNightProvider,
      ),
    );
  }

  void _addVillagerHouses() {
    addObject(
      VillagerHouseComponent(
        hitbox: const ui.Rect.fromLTWH(700, 135, 90, 70),
        npcId: 'npc_mayor_mara',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      VillagerHouseComponent(
        hitbox: const ui.Rect.fromLTWH(55, 325, 88, 65),
        npcId: 'npc_farmer_tom',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      VillagerHouseComponent(
        hitbox: const ui.Rect.fromLTWH(705, 472, 85, 65),
        npcId: 'npc_gardener_elsa',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      VillagerHouseComponent(
        hitbox: const ui.Rect.fromLTWH(550, 525, 85, 65),
        npcId: 'npc_fisher_leo',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      VillagerHouseComponent(
        hitbox: const ui.Rect.fromLTWH(800, 315, 85, 65),
        npcId: 'npc_carpenter_sam',
        isNightProvider: isNightProvider,
      ),
    );
    addObject(
      VillagerHouseComponent(
        hitbox: const ui.Rect.fromLTWH(615, 278, 85, 65),
        npcId: 'npc_resident_luna',
        isNightProvider: isNightProvider,
      ),
    );
  }

  void _addTrees() {
    const positions = <ui.Rect>[
      ui.Rect.fromLTWH(45, 55, 56, 74),
      ui.Rect.fromLTWH(385, 58, 56, 74),
      ui.Rect.fromLTWH(35, 215, 52, 70),
      ui.Rect.fromLTWH(35, 680, 52, 70),
    ];
    for (final rect in positions) {
      addObject(TreeComponent(hitbox: rect));
      final canopy = TreeCanopyComponent(treeRect: rect);
      _canopies.add(canopy);
      add(canopy);
    }
  }

  void _addTownTrees() {
    const positions = <ui.Rect>[
      ui.Rect.fromLTWH(845, 60, 52, 70),
      ui.Rect.fromLTWH(898, 282, 56, 74),
      ui.Rect.fromLTWH(855, 510, 52, 70),
      ui.Rect.fromLTWH(740, 650, 56, 74),
      ui.Rect.fromLTWH(1408, 120, 54, 72),
      ui.Rect.fromLTWH(1408, 430, 54, 72),
    ];
    for (final rect in positions) {
      addObject(TreeComponent(hitbox: rect));
      final canopy = TreeCanopyComponent(treeRect: rect);
      _canopies.add(canopy);
      add(canopy);
    }
  }

  void _addBushes() {
    const positions = <ui.Rect>[
      ui.Rect.fromLTWH(160, 310, 30, 30),
      ui.Rect.fromLTWH(338, 228, 30, 30),
      ui.Rect.fromLTWH(502, 165, 30, 30),
      ui.Rect.fromLTWH(542, 685, 30, 30),
    ];
    for (final rect in positions) {
      addObject(BushComponent(hitbox: rect));
    }
  }

  void _addPaths() {
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(242, 245, 34, 226)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(242, 362, 294, 28)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(332, 362, 28, 520)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(85, 390, 170, 22)));
  }

  void _addTownPaths() {
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(516, 225, 28, 175)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(516, 232, 246, 28)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(732, 205, 26, 55)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(645, 232, 24, 48)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(730, 232, 680, 30)));
    addObject(
      PathComponent(hitbox: const ui.Rect.fromLTWH(1096, 232, 30, 370)),
    );
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(960, 410, 446, 28)));
    addObject(
      PathComponent(hitbox: const ui.Rect.fromLTWH(1096, 574, 156, 28)),
    );
  }

  void _addNoticeBoard() {
    addObject(
      NoticeBoardComponent(hitbox: const ui.Rect.fromLTWH(664, 184, 26, 34)),
    );
  }

  void _addParkBench() {
    addObject(
      ParkBenchComponent(hitbox: const ui.Rect.fromLTWH(558, 278, 42, 22)),
    );
    addObject(
      ParkBenchComponent(hitbox: const ui.Rect.fromLTWH(728, 282, 42, 22)),
    );
  }

  void _addCommunityGarden() {
    _communityGarden = CommunityGardenComponent(
      hitbox: const ui.Rect.fromLTWH(685, 360, 105, 85),
    );
    addObject(_communityGarden!);
  }

  void _addPlayground() {
    addObject(PlaygroundComponent(hitbox: playgroundRect));
  }

  void _addWater() {
    addObject(
      WaterComponent(
        hitbox: pondRect,
        bridgeRect: bridgeRect,
        animationTime: 0,
      ),
    );
  }

  void _addBridge() {
    addObject(BridgeComponent(hitbox: bridgeRect));
  }

  void _addStreetLamps() {
    for (final pos in const [
      ui.Offset(498, 336),
      ui.Offset(604, 222),
      ui.Offset(736, 248),
      ui.Offset(652, 340),
      ui.Offset(1078, 224),
      ui.Offset(1246, 224),
      ui.Offset(1092, 404),
      ui.Offset(1260, 404),
    ]) {
      add(StreetLampComponent(position: pos, isNightProvider: isNightProvider));
    }
  }

  void _addDecorations() {
    for (final patch in const [
      (pos: ui.Offset(120, 140), size: ui.Size(44, 28)),
      (pos: ui.Offset(515, 625), size: ui.Size(56, 32)),
      (pos: ui.Offset(120, 690), size: ui.Size(52, 30)),
    ]) {
      final gp = GrassPatchComponent(
        position: patch.pos,
        patchSize: patch.size,
      );
      _grassPatches.add(gp);
      add(gp);
    }

    for (final flower in const [
      (pos: ui.Offset(155, 250), color: ui.Color(0xFFFF7043)),
      (pos: ui.Offset(315, 325), color: ui.Color(0xFFEC407A)),
      (pos: ui.Offset(485, 342), color: ui.Color(0xFFFFCA28)),
      (pos: ui.Offset(115, 442), color: ui.Color(0xFFAB47BC)),
      (pos: ui.Offset(536, 510), color: ui.Color(0xFFFF7043)),
    ]) {
      final f = FlowerComponent(position: flower.pos, color: flower.color);
      _flowers.add(f);
      add(f);
    }

    for (final stonePos in const [
      ui.Offset(338, 492),
      ui.Offset(518, 492),
      ui.Offset(172, 666),
    ]) {
      add(DecorativeStoneComponent(position: stonePos));
    }
  }

  void updateAnimation(double dt) {
    for (final obj in _objects) {
      if (obj is WaterComponent) {
        obj.animationTime += dt;
      }
    }
    for (final canopy in _canopies) {
      canopy.advanceSway(dt);
    }
    for (final flower in _flowers) {
      flower.advanceSway(dt);
    }
    for (final patch in _grassPatches) {
      patch.advanceSway(dt);
    }
  }
}
