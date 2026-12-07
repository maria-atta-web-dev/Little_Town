import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:vector_math/vector_math.dart' as vector_math;

import 'animal_data.dart';

/// Defines a fenced animal enclosure with solid fence segments, a hinged gate,
/// feeding station, drinking water trough, and strict interior walkable bounds.
class AnimalEnclosure {
  const AnimalEnclosure({
    required this.id,
    required this.name,
    required this.animalType,
    required this.bounds,
    required this.gateRect,
    required this.feedingStationRect,
    required this.feedingSpot,
    this._drinkingStationRect,
    this._drinkingSpot,
    this.shelterRect,
    this.fenceThickness = 8.0,
    this.gateOnLeft = true,
    this.gateOnRight = false,
  });

  final String id;
  final String name;
  final AnimalType animalType;
  final ui.Rect bounds;
  final ui.Rect gateRect;
  final ui.Rect feedingStationRect;
  final vector_math.Vector2 feedingSpot;
  final ui.Rect? _drinkingStationRect;
  final vector_math.Vector2? _drinkingSpot;
  final ui.Rect? shelterRect;
  final double fenceThickness;
  final bool gateOnLeft;
  final bool gateOnRight;

  ui.Rect get drinkingStationRect =>
      _drinkingStationRect ??
      ui.Rect.fromLTWH(bounds.right - 46, bounds.bottom - 30, 24, 14);

  vector_math.Vector2 get drinkingSpot =>
      _drinkingSpot ??
      vector_math.Vector2(
        drinkingStationRect.center.dx - 16,
        drinkingStationRect.center.dy,
      );

  /// Safe interior area where animals can walk without touching fences.
  ui.Rect get walkableBounds {
    final margin = fenceThickness + 8.0;
    return ui.Rect.fromLTRB(
      bounds.left + margin,
      bounds.top + margin,
      bounds.right - margin,
      bounds.bottom - margin,
    );
  }

  /// Internal solid obstacles inside the enclosure (shelter + troughs).
  List<ui.Rect> get interiorSolids => <ui.Rect>[
    ?shelterRect,
    feedingStationRect,
    drinkingStationRect,
  ];

  /// Returns true when [point] is safely inside [walkableBounds] and clear of
  /// interior solids.
  bool containsWalkablePoint(vector_math.Vector2 point, {double padding = 0}) {
    final safe = walkableBounds.deflate(padding);
    if (!safe.contains(ui.Offset(point.x, point.y))) {
      return false;
    }
    for (final solid in interiorSolids) {
      if (solid.inflate(padding + 4).contains(ui.Offset(point.x, point.y))) {
        return false;
      }
    }
    return true;
  }

  /// Clamps [point] inside [walkableBounds] and pushes it clear of interior
  /// solids.
  vector_math.Vector2 clampToWalkable(
    vector_math.Vector2 point, {
    double padding = 2.0,
  }) {
    final safe = walkableBounds.deflate(padding);
    var x = point.x.clamp(safe.left, safe.right).toDouble();
    var y = point.y.clamp(safe.top, safe.bottom).toDouble();

    for (final solid in interiorSolids) {
      final inflated = solid.inflate(padding + 6);
      if (inflated.contains(ui.Offset(x, y))) {
        final dLeft = (x - inflated.left).abs();
        final dRight = (inflated.right - x).abs();
        final dTop = (y - inflated.top).abs();
        final dBottom = (inflated.bottom - y).abs();
        final minD = min(min(dLeft, dRight), min(dTop, dBottom));
        if (minD == dRight && inflated.right <= safe.right) {
          x = inflated.right;
        } else if (minD == dLeft && inflated.left >= safe.left) {
          x = inflated.left;
        } else if (minD == dBottom && inflated.bottom <= safe.bottom) {
          y = inflated.bottom;
        } else if (inflated.top >= safe.top) {
          y = inflated.top;
        } else {
          x = feedingSpot.x;
          y = feedingSpot.y;
        }
      }
    }
    return vector_math.Vector2(
      x.clamp(safe.left, safe.right).toDouble(),
      y.clamp(safe.top, safe.bottom).toDouble(),
    );
  }

  /// Computes exact physical fence collision segments matching rendered rails,
  /// leaving the gate gap clear when [gateOpen] is true.
  List<ui.Rect> solidFenceSegments({required bool gateOpen}) {
    final t = fenceThickness;
    final segments = <ui.Rect>[
      ui.Rect.fromLTWH(bounds.left, bounds.top, bounds.width, t),
      ui.Rect.fromLTWH(bounds.left, bounds.bottom - t, bounds.width, t),
    ];

    if (gateOnRight) {
      if (gateRect.top > bounds.top) {
        segments.add(
          ui.Rect.fromLTWH(
            bounds.right - t,
            bounds.top,
            t,
            gateRect.top - bounds.top,
          ),
        );
      }
      if (gateRect.bottom < bounds.bottom) {
        segments.add(
          ui.Rect.fromLTWH(
            bounds.right - t,
            gateRect.bottom,
            t,
            bounds.bottom - gateRect.bottom,
          ),
        );
      }
    } else {
      segments.add(
        ui.Rect.fromLTWH(bounds.right - t, bounds.top, t, bounds.height),
      );
    }

    if (gateOnLeft && !gateOnRight) {
      if (gateRect.top > bounds.top) {
        segments.add(
          ui.Rect.fromLTWH(
            bounds.left,
            bounds.top,
            t,
            gateRect.top - bounds.top,
          ),
        );
      }
      if (gateRect.bottom < bounds.bottom) {
        segments.add(
          ui.Rect.fromLTWH(
            bounds.left,
            gateRect.bottom,
            t,
            bounds.bottom - gateRect.bottom,
          ),
        );
      }
    } else {
      segments.add(ui.Rect.fromLTWH(bounds.left, bounds.top, t, bounds.height));
    }

    if (!gateOpen) {
      segments.add(gateRect);
    }
    if (shelterRect != null) {
      segments.add(shelterRect!);
    }
    segments.add(feedingStationRect);
    segments.add(drinkingStationRect);
    return segments;
  }
}

/// Registry of all fenced farm enclosures.
class AnimalEnclosureRegistry {
  AnimalEnclosureRegistry() {
    _registerDefaults();
  }

  final Map<String, AnimalEnclosure> _enclosures = <String, AnimalEnclosure>{};

  void _registerDefaults() {
    register(
      AnimalEnclosure(
        id: 'enclosure_chicken',
        name: 'Poultry Yard',
        animalType: AnimalType.chicken,
        bounds: const ui.Rect.fromLTWH(366, 398, 152, 114),
        gateRect: const ui.Rect.fromLTWH(366, 442, 10, 34),
        shelterRect: const ui.Rect.fromLTWH(382, 410, 34, 24),
        feedingStationRect: const ui.Rect.fromLTWH(468, 414, 28, 18),
        feedingSpot: vector_math.Vector2(478, 446),
        drinkingStationRect: const ui.Rect.fromLTWH(472, 480, 24, 14),
        drinkingSpot: vector_math.Vector2(452, 484),
      ),
    );
    register(
      AnimalEnclosure(
        id: 'enclosure_sheep',
        name: 'Sheep Meadow',
        animalType: AnimalType.sheep,
        bounds: const ui.Rect.fromLTWH(366, 526, 152, 114),
        gateRect: const ui.Rect.fromLTWH(366, 570, 10, 34),
        shelterRect: const ui.Rect.fromLTWH(382, 538, 34, 24),
        feedingStationRect: const ui.Rect.fromLTWH(464, 542, 32, 18),
        feedingSpot: vector_math.Vector2(476, 574),
        drinkingStationRect: const ui.Rect.fromLTWH(472, 608, 24, 14),
        drinkingSpot: vector_math.Vector2(452, 612),
      ),
    );
    register(
      AnimalEnclosure(
        id: 'enclosure_cow',
        name: 'Cow Pasture',
        animalType: AnimalType.cow,
        bounds: const ui.Rect.fromLTWH(366, 654, 168, 114),
        gateRect: const ui.Rect.fromLTWH(366, 696, 10, 36),
        shelterRect: const ui.Rect.fromLTWH(384, 666, 40, 26),
        feedingStationRect: const ui.Rect.fromLTWH(480, 670, 34, 20),
        feedingSpot: vector_math.Vector2(488, 706),
        drinkingStationRect: const ui.Rect.fromLTWH(486, 738, 26, 15),
        drinkingSpot: vector_math.Vector2(464, 742),
      ),
    );
    register(
      AnimalEnclosure(
        id: 'enclosure_duck',
        name: 'Duck Pond',
        animalType: AnimalType.duck,
        bounds: const ui.Rect.fromLTWH(366, 782, 168, 118),
        gateRect: const ui.Rect.fromLTWH(366, 824, 10, 34),
        shelterRect: const ui.Rect.fromLTWH(384, 796, 42, 28),
        feedingStationRect: const ui.Rect.fromLTWH(482, 798, 30, 18),
        feedingSpot: vector_math.Vector2(486, 832),
        drinkingStationRect: const ui.Rect.fromLTWH(486, 868, 26, 14),
        drinkingSpot: vector_math.Vector2(464, 872),
      ),
    );
    register(
      AnimalEnclosure(
        id: 'enclosure_goat',
        name: 'Goat Pen',
        animalType: AnimalType.goat,
        bounds: const ui.Rect.fromLTWH(194, 678, 134, 106),
        gateRect: const ui.Rect.fromLTWH(318, 714, 10, 34),
        shelterRect: const ui.Rect.fromLTWH(210, 692, 34, 24),
        feedingStationRect: const ui.Rect.fromLTWH(276, 694, 28, 18),
        feedingSpot: vector_math.Vector2(280, 728),
        drinkingStationRect: const ui.Rect.fromLTWH(212, 752, 24, 14),
        drinkingSpot: vector_math.Vector2(248, 756),
        gateOnLeft: false,
        gateOnRight: true,
      ),
    );
    register(
      AnimalEnclosure(
        id: 'enclosure_rabbit',
        name: 'Rabbit Hutch',
        animalType: AnimalType.rabbit,
        bounds: const ui.Rect.fromLTWH(194, 796, 134, 104),
        gateRect: const ui.Rect.fromLTWH(318, 830, 10, 34),
        shelterRect: const ui.Rect.fromLTWH(210, 810, 34, 24),
        feedingStationRect: const ui.Rect.fromLTWH(276, 812, 28, 18),
        feedingSpot: vector_math.Vector2(280, 846),
        drinkingStationRect: const ui.Rect.fromLTWH(212, 868, 24, 14),
        drinkingSpot: vector_math.Vector2(248, 872),
        gateOnLeft: false,
        gateOnRight: true,
      ),
    );
  }

  void register(AnimalEnclosure enclosure) {
    _enclosures[enclosure.id] = enclosure;
  }

  AnimalEnclosure? byId(String id) => _enclosures[id];

  AnimalEnclosure? forAnimalType(AnimalType type) {
    if (type == AnimalType.rooster || type == AnimalType.chick) {
      return _enclosures['enclosure_chicken'];
    }
    for (final enclosure in _enclosures.values) {
      if (enclosure.animalType == type) return enclosure;
    }
    return null;
  }

  List<AnimalEnclosure> get all => List.unmodifiable(_enclosures.values);
}

/// Interactive feeding trough/tray placed inside an animal enclosure.
class FeedingStationComponent extends PositionComponent {
  FeedingStationComponent({
    required this.enclosureId,
    required this.animalType,
    required ui.Rect rect,
    this.foodCharges = 0,
  }) : super(
         position: vector_math.Vector2(rect.left, rect.top),
         size: vector_math.Vector2(rect.width, rect.height),
         priority: rect.bottom.toInt(),
       );

  final String enclosureId;
  final AnimalType animalType;
  int foodCharges;

  bool get hasFood => foodCharges > 0;

  ui.Rect get hitbox =>
      ui.Rect.fromLTWH(position.x, position.y, size.x, size.y);

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x30000000);
  static final ui.Paint _woodPaint = ui.Paint()
    ..color = const ui.Color(0xFF6D4C3D);
  static final ui.Paint _woodLightPaint = ui.Paint()
    ..color = const ui.Color(0xFF8D6E63);
  static final ui.Paint _interiorEmptyPaint = ui.Paint()
    ..color = const ui.Color(0xFF3E2723);
  static final ui.Paint _hayPaint = ui.Paint()
    ..color = const ui.Color(0xFFE6BE53);
  static final ui.Paint _hayHighlightPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFE082);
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
      ui.Rect.fromLTWH(1, h * 0.72, w - 2, h * 0.34),
      _shadowPaint,
    );
    final outer = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 0, w, h * 0.88),
      const ui.Radius.circular(3.0),
    );
    canvas.drawRRect(outer, _woodPaint);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(1.5, 1.5, w - 3, h * 0.34),
        const ui.Radius.circular(2.0),
      ),
      _woodLightPaint,
    );

    final inner = ui.Rect.fromLTWH(3.5, 4.0, w - 7, h * 0.48);
    canvas.drawRect(inner, _interiorEmptyPaint);
    if (hasFood) {
      if (animalType == AnimalType.chicken) {
        _hayPaint.color = const ui.Color(0xFFF4C84A);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            inner.deflate(1.2),
            const ui.Radius.circular(2.0),
          ),
          _hayPaint,
        );
        _hayHighlightPaint.color = const ui.Color(0xFFFFEE9C);
        for (int i = 0; i < 4; i++) {
          canvas.drawCircle(
            ui.Offset(
              inner.left + 4.5 + i * 4.2,
              inner.center.dy + (i.isEven ? -1.0 : 1.2),
            ),
            1.2,
            _hayHighlightPaint,
          );
        }
      } else {
        _hayPaint.color = const ui.Color(0xFFE6BE53);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            inner.deflate(0.8),
            const ui.Radius.circular(2.0),
          ),
          _hayPaint,
        );
        _hayHighlightPaint.color = const ui.Color(0xFFFFE082);
        canvas.drawLine(
          ui.Offset(inner.left + 3, inner.center.dy - 1),
          ui.Offset(inner.right - 4, inner.center.dy + 1),
          _hayHighlightPaint..strokeWidth = 1.6,
        );
        canvas.drawLine(
          ui.Offset(inner.left + 5, inner.center.dy + 2),
          ui.Offset(inner.right - 3, inner.center.dy - 1.5),
          _hayHighlightPaint..strokeWidth = 1.3,
        );
      }
    }
    canvas.drawRRect(outer, _outlinePaint);
  }
}

/// Visible feed pile placed inside an enclosure when the player feeds an animal.
class PlacedFeedComponent extends PositionComponent {
  PlacedFeedComponent({
    required vector_math.Vector2 worldPosition,
    required this.feedItemId,
  }) : super(
         position: worldPosition,
         size: vector_math.Vector2(14, 10),
         anchor: Anchor.center,
         priority: worldPosition.y.toInt() - 1,
       );

  final String feedItemId;
  double _lifeRemaining = 12.0;
  bool _beingEaten = false;
  double _eatDuration = 3.2;
  double _eatElapsed = 0.0;

  bool get isBeingEaten => _beingEaten;
  bool get isConsumed => _beingEaten && _eatElapsed >= _eatDuration;

  /// Marks this food pile as actively being eaten over [duration] seconds.
  void beginBeingEaten({double duration = 3.2}) {
    _beingEaten = true;
    _eatDuration = duration > 0 ? duration : 0.1;
    _eatElapsed = 0.0;
    if (_lifeRemaining < _eatDuration + 0.5) {
      _lifeRemaining = _eatDuration + 0.5;
    }
  }

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x28000000);
  static final ui.Paint _pilePaint = ui.Paint();
  static final ui.Paint _speckPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFF8E1);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.8;

  @override
  void update(double dt) {
    super.update(dt);
    if (_beingEaten) {
      _eatElapsed += dt;
      if (_eatElapsed >= _eatDuration) {
        removeFromParent();
      }
      return;
    }
    _lifeRemaining -= dt;
    if (_lifeRemaining <= 0) {
      removeFromParent();
    }
  }

  @override
  void render(ui.Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final scale = _beingEaten
        ? (1.0 - (_eatElapsed / _eatDuration).clamp(0.0, 1.0) * 0.65)
        : 1.0;
    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.scale(scale, scale);
    canvas.translate(-w * 0.5, -h * 0.5);
    canvas.drawOval(ui.Rect.fromLTWH(0.5, 2, w - 1, h - 2), _shadowPaint);
    final isVeggie =
        feedItemId == 'feed_rabbit' ||
        feedItemId == 'carrot' ||
        feedItemId == 'turnip' ||
        feedItemId == 'tomato';
    final isHay =
        feedItemId == 'feed_hay' ||
        feedItemId == 'feed_cattle' ||
        feedItemId == 'material_fiber';
    _pilePaint.color = isVeggie
        ? const ui.Color(0xFFFF8A65)
        : (isHay ? const ui.Color(0xFF9CCC65) : const ui.Color(0xFFE6BE53));
    final pile = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(1, 1.5, w - 2, h - 3),
      const ui.Radius.circular(4),
    );
    canvas.drawRRect(pile, _pilePaint);
    canvas.drawRRect(pile, _outlinePaint);
    canvas.drawCircle(ui.Offset(w * 0.36, h * 0.44), 1.1, _speckPaint);
    canvas.drawCircle(ui.Offset(w * 0.64, h * 0.52), 1.1, _speckPaint);
    canvas.restore();
  }
}

/// Interactive hinged gate for an [AnimalEnclosure].
class EnclosureGateComponent extends PositionComponent {
  EnclosureGateComponent({required this.enclosure})
    : super(
        position: vector_math.Vector2(
          enclosure.gateRect.left,
          enclosure.gateRect.top,
        ),
        size: vector_math.Vector2(
          enclosure.gateRect.width,
          enclosure.gateRect.height,
        ),
        priority: enclosure.gateRect.bottom.toInt(),
      );

  final AnimalEnclosure enclosure;
  bool isOpen = false;
  double _openAngle = 0.0;

  static final ui.Paint _postPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _gateWoodPaint = ui.Paint()
    ..color = const ui.Color(0xFFA1785A);
  static final ui.Paint _latchPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFD54F);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.9;

  ui.Rect get hitbox => enclosure.gateRect;

  void toggle() {
    isOpen = !isOpen;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final target = isOpen ? -1.15 : 0.0;
    final diff = target - _openAngle;
    if (diff.abs() > 0.01) {
      _openAngle += diff * (dt * 10.0).clamp(0.0, 1.0);
    } else {
      _openAngle = target;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final h = size.y;

    canvas.drawRect(ui.Rect.fromLTWH(0, -3, 5, 7), _postPaint);
    canvas.drawRect(ui.Rect.fromLTWH(0, h - 4, 5, 7), _postPaint);

    canvas.save();
    canvas.translate(2.5, 2.0);
    canvas.rotate(_openAngle);
    final gateBody = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(-1.0, 1.0, 5.0, h - 6.0),
      const ui.Radius.circular(1.5),
    );
    canvas.drawRRect(gateBody, _gateWoodPaint);
    canvas.drawRRect(gateBody, _outlinePaint);
    canvas.drawRect(ui.Rect.fromLTWH(0.2, 6.0, 2.6, h - 16.0), _postPaint);
    canvas.drawCircle(ui.Offset(1.8, (h - 4) * 0.5), 1.6, _latchPaint);
    canvas.restore();
  }
}

/// Renders the physical 2.5D wooden post-and-rail perimeter, decorative cozy
/// tufts, and small shelter hut for an [AnimalEnclosure].
class EnclosureFenceComponent extends PositionComponent {
  EnclosureFenceComponent({required this.enclosure})
    : super(
        position: vector_math.Vector2(
          enclosure.bounds.left,
          enclosure.bounds.top,
        ),
        size: vector_math.Vector2(
          enclosure.bounds.width,
          enclosure.bounds.height,
        ),
        priority: -16,
      );

  final AnimalEnclosure enclosure;

  static final ui.Paint _pastureTintPaint = ui.Paint()
    ..color = const ui.Color(0x2899C25C);
  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x2B000000);
  static final ui.Paint _railPaint = ui.Paint()
    ..color = const ui.Color(0xFF8D6548);
  static final ui.Paint _railLightPaint = ui.Paint()
    ..color = const ui.Color(0xFFA97D5D);
  static final ui.Paint _postPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _postCapPaint = ui.Paint()
    ..color = const ui.Color(0xFFBC9B84);
  static final ui.Paint _tuftPaint = ui.Paint()
    ..color = const ui.Color(0xFF538B30)
    ..strokeWidth = 1.4
    ..strokeCap = ui.StrokeCap.round;
  static final ui.Paint _coopWallPaint = ui.Paint()
    ..color = const ui.Color(0xFFEBD9B8);
  static final ui.Paint _coopRoofPaint = ui.Paint()
    ..color = const ui.Color(0xFFB74E38);
  static final ui.Paint _cloverPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFF8E1);
  static final ui.Paint _coopDoorPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E);
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.9;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(4, 4, w - 8, h - 8),
        const ui.Radius.circular(8),
      ),
      _pastureTintPaint,
    );

    for (int i = 0; i < 5; i++) {
      final gx =
          20.0 + ((i * 31 + enclosure.id.hashCode.abs()) % (w.toInt() - 40));
      final gy =
          22.0 + ((i * 23 + enclosure.id.hashCode.abs()) % (h.toInt() - 42));
      canvas.drawLine(ui.Offset(gx, gy), ui.Offset(gx - 2, gy - 4), _tuftPaint);
      canvas.drawLine(ui.Offset(gx, gy), ui.Offset(gx + 2, gy - 5), _tuftPaint);
      if (i.isEven) {
        canvas.drawCircle(ui.Offset(gx + 4, gy - 1), 1.2, _cloverPaint);
      }
    }

    _drawShelter(canvas);
    _drawFencePerimeter(canvas, w, h);
  }

  void _drawShelter(ui.Canvas canvas) {
    final sr = enclosure.shelterRect;
    if (sr == null) return;
    final local = sr.shift(ui.Offset(-position.x, -position.y));
    canvas.drawOval(
      ui.Rect.fromLTWH(local.left + 1, local.bottom - 4, local.width - 2, 7),
      _shadowPaint,
    );
    final wall = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(
        local.left + 2,
        local.top + local.height * 0.35,
        local.width - 4,
        local.height * 0.65,
      ),
      const ui.Radius.circular(2.0),
    );
    canvas.drawRRect(wall, _coopWallPaint);
    canvas.drawRRect(wall, _outlinePaint);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(local.center.dx - 4.5, local.bottom - 9.0, 9.0, 9.0),
        const ui.Radius.circular(3.0),
      ),
      _coopDoorPaint,
    );

    final roofPath = ui.Path()
      ..moveTo(local.left - 1, local.top + local.height * 0.42)
      ..lineTo(local.center.dx, local.top)
      ..lineTo(local.right + 1, local.top + local.height * 0.42)
      ..close();
    if (enclosure.animalType == AnimalType.duck) {
      final pond = ui.RRect.fromRectAndRadius(
        local.deflate(1.5),
        const ui.Radius.circular(10),
      );
      _coopRoofPaint.color = const ui.Color(0xFF4CA3D4);
      canvas.drawRRect(pond, _coopRoofPaint);
      canvas.drawRRect(pond, _outlinePaint);
      return;
    }
    _coopRoofPaint.color = switch (enclosure.animalType) {
      AnimalType.chicken => const ui.Color(0xFFC25138),
      AnimalType.sheep => const ui.Color(0xFF4F7A54),
      AnimalType.cow => const ui.Color(0xFF8C523B),
      AnimalType.goat => const ui.Color(0xFF6D7B47),
      AnimalType.rabbit => const ui.Color(0xFFB56B52),
      _ => const ui.Color(0xFF795548),
    };
    canvas.drawPath(roofPath, _coopRoofPaint);
    canvas.drawPath(roofPath, _outlinePaint);
  }

  void _drawFencePerimeter(ui.Canvas canvas, double w, double h) {
    final gateTop = enclosure.gateRect.top - position.y;
    final gateBottom = enclosure.gateRect.bottom - position.y;

    _drawHorizontalRail(canvas, 2, w - 2, 2.0);
    _drawHorizontalRail(canvas, 2, w - 2, 5.2);
    _drawHorizontalRail(canvas, 2, w - 2, h - 7.5);
    _drawHorizontalRail(canvas, 2, w - 2, h - 4.2);

    if (enclosure.gateOnRight) {
      if (gateTop > 4) {
        _drawVerticalRail(canvas, w - 5.5, 2, gateTop);
        _drawVerticalRail(canvas, w - 3.0, 2, gateTop);
      }
      if (gateBottom < h - 4) {
        _drawVerticalRail(canvas, w - 5.5, gateBottom, h - 2);
        _drawVerticalRail(canvas, w - 3.0, gateBottom, h - 2);
      }
    } else {
      _drawVerticalRail(canvas, w - 5.5, 2, h - 2);
      _drawVerticalRail(canvas, w - 3.0, 2, h - 2);
    }

    if (enclosure.gateOnLeft && !enclosure.gateOnRight) {
      if (gateTop > 4) {
        _drawVerticalRail(canvas, 2.0, 2, gateTop);
        _drawVerticalRail(canvas, 4.4, 2, gateTop);
      }
      if (gateBottom < h - 4) {
        _drawVerticalRail(canvas, 2.0, gateBottom, h - 2);
        _drawVerticalRail(canvas, 4.4, gateBottom, h - 2);
      }
    } else {
      _drawVerticalRail(canvas, 2.0, 2, h - 2);
      _drawVerticalRail(canvas, 4.4, 2, h - 2);
    }

    for (double x = 2.0; x <= w - 4; x += 22.0) {
      _drawPost(canvas, x, 0.0);
      _drawPost(canvas, x, h - 8.0);
    }
    _drawPost(canvas, w - 6.0, 0.0);
    _drawPost(canvas, w - 6.0, h - 8.0);

    for (double y = 20.0; y < h - 10; y += 22.0) {
      if (!enclosure.gateOnRight || y + 8 < gateTop || y > gateBottom) {
        _drawPost(canvas, w - 6.0, y);
      }
      if (!enclosure.gateOnLeft ||
          enclosure.gateOnRight ||
          y + 8 < gateTop ||
          y > gateBottom) {
        _drawPost(canvas, 1.0, y);
      }
    }
  }

  void _drawHorizontalRail(ui.Canvas canvas, double x1, double x2, double y) {
    canvas.drawRect(ui.Rect.fromLTWH(x1, y + 2, x2 - x1, 3.2), _shadowPaint);
    canvas.drawRect(ui.Rect.fromLTWH(x1, y, x2 - x1, 3.0), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(x1, y, x2 - x1, 1.2), _railLightPaint);
  }

  void _drawVerticalRail(ui.Canvas canvas, double x, double y1, double y2) {
    canvas.drawRect(ui.Rect.fromLTWH(x, y1, 3.2, y2 - y1), _railPaint);
    canvas.drawRect(ui.Rect.fromLTWH(x, y1, 1.2, y2 - y1), _railLightPaint);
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
    canvas.drawRect(ui.Rect.fromLTWH(x, y, 5, 2.2), _postCapPaint);
  }
}

/// Interactive drinking water trough inside an [AnimalEnclosure].
class DrinkingStationComponent extends PositionComponent {
  DrinkingStationComponent({
    required this.enclosureId,
    required ui.Rect rect,
    this.waterCharges = 4,
  }) : super(
         position: vector_math.Vector2(rect.left, rect.top),
         size: vector_math.Vector2(rect.width, rect.height),
         priority: rect.bottom.toInt(),
       );

  final String enclosureId;
  int waterCharges;
  double _ripple = 0.0;

  bool get hasWater => waterCharges > 0;

  ui.Rect get hitbox =>
      ui.Rect.fromLTWH(position.x, position.y, size.x, size.y);

  void refill() {
    waterCharges = 4;
  }

  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x2E000000);
  static final ui.Paint _stonePaint = ui.Paint()
    ..color = const ui.Color(0xFF7D7B76);
  static final ui.Paint _stoneLightPaint = ui.Paint()
    ..color = const ui.Color(0xFFA09E98);
  static final ui.Paint _dryPaint = ui.Paint()
    ..color = const ui.Color(0xFF4A4843);
  static final ui.Paint _waterPaint = ui.Paint()
    ..color = const ui.Color(0xFF4FC3F7);
  static final ui.Paint _ripplePaint = ui.Paint()
    ..color = const ui.Color(0x99E1F5FE)
    ..strokeWidth = 1.1;
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 0.9;

  @override
  void update(double dt) {
    super.update(dt);
    _ripple += dt;
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    canvas.drawOval(
      ui.Rect.fromLTWH(1, h * 0.72, w - 2, h * 0.34),
      _shadowPaint,
    );
    final outer = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 0, w, h * 0.88),
      const ui.Radius.circular(3.0),
    );
    canvas.drawRRect(outer, _stonePaint);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(1.5, 1.2, w - 3, h * 0.32),
        const ui.Radius.circular(2.0),
      ),
      _stoneLightPaint,
    );
    final basin = ui.Rect.fromLTWH(3.0, 3.2, w - 6, h * 0.46);
    canvas.drawRect(basin, hasWater ? _waterPaint : _dryPaint);
    if (hasWater) {
      final offset = sin(_ripple * 3.0) * 1.4;
      canvas.drawLine(
        ui.Offset(basin.left + 3 + offset, basin.center.dy),
        ui.Offset(basin.right - 4 + offset, basin.center.dy),
        _ripplePaint,
      );
    }
    canvas.drawRRect(outer, _outlinePaint);
  }
}

/// Small wooden identification signboard beside an animal enclosure gate.
class EnclosureSignComponent extends PositionComponent {
  EnclosureSignComponent({required this.enclosure})
    : super(
        position: vector_math.Vector2(
          enclosure.gateOnRight
              ? enclosure.gateRect.left - 34
              : enclosure.gateRect.left + 14,
          enclosure.bounds.top - 10,
        ),
        size: vector_math.Vector2(44, 15),
        priority: enclosure.bounds.top.toInt() + 2,
      );

  final AnimalEnclosure enclosure;
  ui.Paragraph? _paragraph;

  static final ui.Paint _postPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037);
  static final ui.Paint _boardPaint = ui.Paint()
    ..color = const ui.Color(0xFFF3E4C8);
  static final ui.Paint _borderPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    _paragraph ??=
        (ui.ParagraphBuilder(
                ui.ParagraphStyle(
                  textAlign: ui.TextAlign.center,
                  fontSize: 5.5,
                  fontWeight: ui.FontWeight.w700,
                ),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF3E2723)))
              ..addText(enclosure.name))
            .build()
          ..layout(const ui.ParagraphConstraints(width: 42));

    canvas.drawRect(ui.Rect.fromLTWH(20, 10, 4, 6), _postPaint);
    final board = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 0, size.x, 11),
      const ui.Radius.circular(2.0),
    );
    canvas.drawRRect(board, _boardPaint);
    canvas.drawRRect(board, _borderPaint);
    canvas.drawParagraph(_paragraph!, const ui.Offset(1, 2));
  }
}
