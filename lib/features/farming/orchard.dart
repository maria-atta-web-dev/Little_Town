import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:my_little_town/features/seasons/seasons.dart';
import 'package:vector_math/vector_math.dart' as vector_math;

/// Fruit species supported in the farm orchard.
enum FruitTreeType { apple, cherry, orange, peach, mango }

/// Visual and gameplay lifecycle stage of an orchard fruit tree.
enum FruitTreeStage {
  emptySpot,
  sapling,
  young,
  growing,
  mature,
  flowering,
  fruiting,
  ripe,
}

/// Static definition for a fruit tree variety.
class FruitTreeDef {
  const FruitTreeDef({
    required this.type,
    required this.name,
    required this.saplingItemId,
    required this.fruitItemId,
    required this.growTimeSeconds,
    required this.regrowTimeSeconds,
    required this.canopyColor,
    required this.blossomColor,
    required this.fruitColor,
    this.harvestQuantity = 2,
  });

  final FruitTreeType type;
  final String name;
  final String saplingItemId;
  final String fruitItemId;
  final int growTimeSeconds;
  final int regrowTimeSeconds;
  final ui.Color canopyColor;
  final ui.Color blossomColor;
  final ui.Color fruitColor;
  final int harvestQuantity;
}

/// Registry of all orchard fruit tree varieties.
class FruitTreeRegistry {
  FruitTreeRegistry() {
    _registerDefaults();
  }

  final Map<FruitTreeType, FruitTreeDef> _byType =
      <FruitTreeType, FruitTreeDef>{};

  void _registerDefaults() {
    for (final def in const <FruitTreeDef>[
      FruitTreeDef(
        type: FruitTreeType.apple,
        name: 'Apple Tree',
        saplingItemId: 'sapling_apple',
        fruitItemId: 'food_apple',
        growTimeSeconds: 90,
        regrowTimeSeconds: 50,
        canopyColor: ui.Color(0xFF4C8E3D),
        blossomColor: ui.Color(0xFFFFF5F7),
        fruitColor: ui.Color(0xFFE53935),
      ),
      FruitTreeDef(
        type: FruitTreeType.cherry,
        name: 'Cherry Tree',
        saplingItemId: 'sapling_cherry',
        fruitItemId: 'fruit_cherry',
        growTimeSeconds: 100,
        regrowTimeSeconds: 55,
        canopyColor: ui.Color(0xFF3E8440),
        blossomColor: ui.Color(0xFFF8BBD0),
        fruitColor: ui.Color(0xFFC2185B),
      ),
      FruitTreeDef(
        type: FruitTreeType.orange,
        name: 'Orange Tree',
        saplingItemId: 'sapling_orange',
        fruitItemId: 'fruit_orange',
        growTimeSeconds: 110,
        regrowTimeSeconds: 60,
        canopyColor: ui.Color(0xFF3A7D3B),
        blossomColor: ui.Color(0xFFFFFFFF),
        fruitColor: ui.Color(0xFFFB8C00),
      ),
      FruitTreeDef(
        type: FruitTreeType.peach,
        name: 'Peach Tree',
        saplingItemId: 'sapling_peach',
        fruitItemId: 'fruit_peach',
        growTimeSeconds: 115,
        regrowTimeSeconds: 65,
        canopyColor: ui.Color(0xFF559643),
        blossomColor: ui.Color(0xFFF48FB1),
        fruitColor: ui.Color(0xFFFFAB91),
      ),
      FruitTreeDef(
        type: FruitTreeType.mango,
        name: 'Mango Tree',
        saplingItemId: 'sapling_mango',
        fruitItemId: 'fruit_mango',
        growTimeSeconds: 125,
        regrowTimeSeconds: 70,
        canopyColor: ui.Color(0xFF2E6F36),
        blossomColor: ui.Color(0xFFFFF8E1),
        fruitColor: ui.Color(0xFFFFB300),
      ),
    ]) {
      _byType[def.type] = def;
    }
  }

  FruitTreeDef? byType(FruitTreeType type) => _byType[type];

  FruitTreeDef? bySaplingId(String saplingId) {
    for (final def in _byType.values) {
      if (def.saplingItemId == saplingId) return def;
    }
    return null;
  }

  List<FruitTreeDef> get all => List.unmodifiable(_byType.values);
}

/// A single plantable orchard tree slot rendered in 2.5D on the farm orchard.
class OrchardTreeComponent extends PositionComponent {
  OrchardTreeComponent({
    required this.slotId,
    required vector_math.Vector2 worldPosition,
    required this.registry,
  }) : super(
         position: worldPosition,
         size: vector_math.Vector2(48, 58),
         anchor: Anchor.bottomCenter,
         priority: worldPosition.y.toInt(),
       );

  final String slotId;
  final FruitTreeRegistry registry;

  FruitTreeType? _treeType;
  FruitTreeStage _stage = FruitTreeStage.emptySpot;
  double _growthSeconds = 0.0;
  bool _isWatered = false;
  bool _hasHarvestedOnce = false;
  double _swayTimer = 0.0;
  int _lastGameDay = 1;
  int _lastGameSeconds = 6 * 3600;

  static final ui.Paint _soilPaint = ui.Paint()
    ..color = const ui.Color(0xFF7D5A3C);
  static final ui.Paint _soilRingPaint = ui.Paint()
    ..color = const ui.Color(0xFF5D4037)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.4;
  static final ui.Paint _waterSoilPaint = ui.Paint()
    ..color = const ui.Color(0xFF0097A7);
  static final ui.Paint _shadowPaint = ui.Paint()
    ..color = const ui.Color(0x36000000);
  static final ui.Paint _trunkPaint = ui.Paint()
    ..color = const ui.Color(0xFF6D4C3D);
  static final ui.Paint _trunkHighlightPaint = ui.Paint()
    ..color = const ui.Color(0xFF8D6E63);
  static final ui.Paint _stemPaint = ui.Paint()
    ..color = const ui.Color(0xFF33691E)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.1
    ..strokeCap = ui.StrokeCap.round;
  static final ui.Paint _paint = ui.Paint();
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.1;
  static final ui.Paint _readyRingPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFEB3B)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.6;

  FruitTreeType? get treeType => _treeType;
  FruitTreeStage get stage => _stage;
  bool get isPlanted => _stage != FruitTreeStage.emptySpot && _treeType != null;
  bool get isWatered => _isWatered;
  bool get isRipe => _stage == FruitTreeStage.ripe;
  bool get hasHarvestedOnce => _hasHarvestedOnce;
  double get growthSeconds => _growthSeconds;
  int get lastGameDay => _lastGameDay;
  int get lastGameSeconds => _lastGameSeconds;
  FruitTreeDef? get treeDef =>
      _treeType != null ? registry.byType(_treeType!) : null;

  double get overallProgress {
    final def = treeDef;
    if (!isPlanted || def == null) return 0.0;
    if (_stage == FruitTreeStage.ripe) return 1.0;
    final target = _hasHarvestedOnce
        ? def.regrowTimeSeconds.toDouble()
        : def.growTimeSeconds.toDouble();
    return target > 0 ? (_growthSeconds / target).clamp(0.0, 1.0) : 0.0;
  }

  double get floweringProgress {
    if (!isPlanted) return 0.0;
    if (_stage == FruitTreeStage.fruiting || _stage == FruitTreeStage.ripe) {
      return 1.0;
    }
    if (_stage != FruitTreeStage.flowering) return 0.0;
    final p = overallProgress;
    if (_hasHarvestedOnce) {
      return (p / 0.45).clamp(0.0, 1.0);
    }
    return ((p - 0.52) / 0.20).clamp(0.0, 1.0);
  }

  double get fruitProgress {
    if (!isPlanted) return 0.0;
    if (_stage == FruitTreeStage.ripe) return 1.0;
    if (_stage != FruitTreeStage.fruiting) return 0.0;
    final p = overallProgress;
    if (_hasHarvestedOnce) {
      return ((p - 0.45) / 0.55).clamp(0.0, 1.0);
    }
    return ((p - 0.72) / 0.28).clamp(0.0, 1.0);
  }

  String get stageLabel {
    return switch (_stage) {
      FruitTreeStage.emptySpot => 'Empty Spot',
      FruitTreeStage.sapling => 'Sapling',
      FruitTreeStage.young => 'Young Tree',
      FruitTreeStage.growing => 'Growing Tree',
      FruitTreeStage.mature => 'Mature Tree',
      FruitTreeStage.flowering => 'Flowering',
      FruitTreeStage.fruiting => 'Fruit Developing',
      FruitTreeStage.ripe => 'Harvest Ready',
    };
  }

  void syncGameTime(int gameDay, int gameSeconds) {
    _lastGameDay = gameDay;
    _lastGameSeconds = gameSeconds;
  }

  /// Plants [type] sapling on an empty orchard spot.
  bool plant(
    FruitTreeType type, {
    int gameDay = 1,
    int gameSeconds = 6 * 3600,
  }) {
    if (isPlanted) return false;
    _treeType = type;
    _stage = FruitTreeStage.sapling;
    _growthSeconds = 0.0;
    _isWatered = false;
    _hasHarvestedOnce = false;
    _lastGameDay = gameDay;
    _lastGameSeconds = gameSeconds;
    return true;
  }

  /// Waters the planted tree so it grows and produces fruit efficiently.
  bool water() {
    if (!isPlanted || _isWatered || _stage == FruitTreeStage.ripe) {
      return false;
    }
    _isWatered = true;
    return true;
  }

  /// Advances tree growth & fruit maturation by [dt] seconds.
  bool advanceGrowth(
    double dt, {
    double seasonMultiplier = 1.0,
    bool autoWater = false,
    SeasonType? season,
  }) {
    _swayTimer += dt;
    if (!isPlanted || _stage == FruitTreeStage.ripe) {
      return false;
    }
    if (autoWater && !_isWatered) {
      _isWatered = true;
    }
    final def = treeDef;
    if (def == null) return false;

    final waterBonus = _isWatered ? 1.5 : 0.35;
    final stageSeasonFactor = switch (season) {
      SeasonType.spring => _stage == FruitTreeStage.flowering ? 1.15 : 1.0,
      SeasonType.summer => _stage == FruitTreeStage.fruiting ? 1.15 : 1.0,
      SeasonType.winter => 0.4,
      _ => 1.0,
    };
    _growthSeconds += dt * waterBonus * seasonMultiplier * stageSeasonFactor;

    final targetTotal = _hasHarvestedOnce
        ? def.regrowTimeSeconds.toDouble()
        : def.growTimeSeconds.toDouble();
    final progress = (_growthSeconds / targetTotal).clamp(0.0, 1.0);

    final prevStage = _stage;
    if (progress >= 1.0) {
      _stage = FruitTreeStage.ripe;
      _isWatered = false;
    } else if (_hasHarvestedOnce) {
      _stage = progress >= 0.45
          ? FruitTreeStage.fruiting
          : FruitTreeStage.flowering;
    } else if (progress >= 0.72) {
      _stage = FruitTreeStage.fruiting;
    } else if (progress >= 0.52) {
      _stage = FruitTreeStage.flowering;
    } else if (progress >= 0.40) {
      _stage = FruitTreeStage.mature;
    } else if (progress >= 0.24) {
      _stage = FruitTreeStage.growing;
    } else if (progress >= 0.12) {
      _stage = FruitTreeStage.young;
    } else {
      _stage = FruitTreeStage.sapling;
    }
    return prevStage != FruitTreeStage.ripe && _stage == FruitTreeStage.ripe;
  }

  /// Harvests ripe fruit and returns `(itemId, quantity)` or null if not ripe.
  ({String itemId, int quantity})? harvest() {
    if (_stage != FruitTreeStage.ripe || _treeType == null) {
      return null;
    }
    final def = treeDef;
    if (def == null) return null;
    _hasHarvestedOnce = true;
    _stage = FruitTreeStage.flowering;
    _growthSeconds = 0.0;
    _isWatered = false;
    return (itemId: def.fruitItemId, quantity: def.harvestQuantity);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'slotId': slotId,
      'treeType': _treeType?.index,
      'position_x': position.x,
      'position_y': position.y,
      'stage': _stage.index,
      'stageName': _stage.name,
      'growthSeconds': _growthSeconds,
      'isWatered': _isWatered,
      'hasHarvestedOnce': _hasHarvestedOnce,
      'floweringProgress': floweringProgress,
      'fruitProgress': fruitProgress,
      'isReadyToHarvest': isRipe,
      'lastGameDay': _lastGameDay,
      'lastGameSeconds': _lastGameSeconds,
    };
  }

  void fromJson(Map<String, dynamic> json) {
    final typeIdx = json['treeType'] as int?;
    if (typeIdx != null &&
        typeIdx >= 0 &&
        typeIdx < FruitTreeType.values.length) {
      _treeType = FruitTreeType.values[typeIdx];
    } else {
      _treeType = null;
    }

    final px = (json['position_x'] as num?)?.toDouble();
    final py = (json['position_y'] as num?)?.toDouble();
    if (px != null &&
        py != null &&
        OrchardManager.orchardZoneBounds.contains(ui.Offset(px, py))) {
      position.setValues(px, py);
      priority = py.toInt();
    }

    _growthSeconds = (json['growthSeconds'] as num? ?? 0.0).toDouble();
    _isWatered = json['isWatered'] as bool? ?? false;
    _hasHarvestedOnce = json['hasHarvestedOnce'] as bool? ?? false;
    _lastGameDay = json['lastGameDay'] as int? ?? 1;
    _lastGameSeconds = json['lastGameSeconds'] as int? ?? 6 * 3600;

    if (_treeType == null) {
      _stage = FruitTreeStage.emptySpot;
      return;
    }

    final stageName = json['stageName'] as String?;
    FruitTreeStage? resolved;
    if (stageName != null) {
      for (final val in FruitTreeStage.values) {
        if (val.name == stageName) {
          resolved = val;
          break;
        }
      }
    }
    if (resolved == null) {
      final legacyIdx = json['stage'] as int? ?? 0;
      resolved = switch (legacyIdx) {
        0 => FruitTreeStage.emptySpot,
        1 => FruitTreeStage.sapling,
        2 => FruitTreeStage.growing,
        3 => FruitTreeStage.flowering,
        4 => FruitTreeStage.fruiting,
        5 => FruitTreeStage.ripe,
        _ => FruitTreeStage.sapling,
      };
    }
    _stage = resolved;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _swayTimer += dt;
  }

  @override
  void render(ui.Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final cx = w * 0.5;
    final baseY = h - 6.0;

    final soilOval = ui.Rect.fromCenter(
      center: ui.Offset(cx, baseY),
      width: 24,
      height: 11,
    );
    canvas.drawOval(soilOval, _soilPaint);
    canvas.drawOval(soilOval, _soilRingPaint);

    if (_isWatered) {
      canvas.drawOval(soilOval.deflate(2.5), _waterSoilPaint);
    }

    if (!isPlanted) return;
    final def = treeDef;
    if (def == null) return;

    final sway = sin(_swayTimer * 1.8 + slotId.hashCode) * 0.8;

    if (_stage == FruitTreeStage.sapling) {
      canvas.drawRect(
        ui.Rect.fromLTWH(cx - 1.8, baseY - 12, 3.6, 12),
        _trunkPaint,
      );
      _paint.color = def.canopyColor;
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx - 4 + sway * 0.5, baseY - 13),
          width: 9,
          height: 6,
        ),
        _paint,
      );
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx + 4 + sway * 0.5, baseY - 14),
          width: 9,
          height: 6,
        ),
        _paint,
      );
      return;
    }

    if (_stage == FruitTreeStage.young) {
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, baseY + 1),
          width: 18,
          height: 7,
        ),
        _shadowPaint,
      );
      final youngTrunk = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(cx - 2.3, baseY - 14, 4.6, 15),
        const ui.Radius.circular(1.5),
      );
      canvas.drawRRect(youngTrunk, _trunkPaint);
      canvas.drawRRect(youngTrunk, _outlinePaint);
      _paint.color = def.canopyColor;
      final crown = ui.Rect.fromCenter(
        center: ui.Offset(cx + sway * 0.7, baseY - 19),
        width: 20,
        height: 16,
      );
      canvas.drawOval(crown, _paint);
      canvas.drawOval(crown, _outlinePaint);
      return;
    }

    final scale = switch (_stage) {
      FruitTreeStage.growing => 0.78,
      FruitTreeStage.mature => 0.94,
      _ => 1.0,
    };
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, baseY + 1),
        width: 32 * scale,
        height: 11.5 * scale,
      ),
      _shadowPaint,
    );

    final trunkW = 7.4 * scale;
    final trunkH = 18.5 * scale;
    final trunkRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(cx - trunkW / 2, baseY - trunkH, trunkW, trunkH + 2),
      const ui.Radius.circular(2.2),
    );
    canvas.drawRRect(trunkRect, _trunkPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(
        cx - trunkW * 0.25,
        baseY - trunkH + 2,
        trunkW * 0.35,
        trunkH - 3,
      ),
      _trunkHighlightPaint,
    );
    canvas.drawRRect(trunkRect, _outlinePaint);

    final canopyCenter = ui.Offset(cx + sway, baseY - trunkH - 12 * scale);
    final (canopyW, canopyH) = switch (_treeType!) {
      FruitTreeType.apple => (36.0 * scale, 28.0 * scale),
      FruitTreeType.cherry => (38.0 * scale, 26.0 * scale),
      FruitTreeType.orange => (33.0 * scale, 29.0 * scale),
      FruitTreeType.peach => (37.0 * scale, 27.0 * scale),
      FruitTreeType.mango => (34.0 * scale, 32.0 * scale),
    };

    _paint.color = ui.Color.lerp(
      def.canopyColor,
      const ui.Color(0xFF1B3B1A),
      0.22,
    )!;
    final backCanopy = ui.Rect.fromCenter(
      center: canopyCenter,
      width: canopyW,
      height: canopyH,
    );
    canvas.drawOval(backCanopy, _paint);

    _paint.color = def.canopyColor;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(canopyCenter.dx, canopyCenter.dy - 1.5),
        width: canopyW * 0.92,
        height: canopyH * 0.86,
      ),
      _paint,
    );
    canvas.drawOval(backCanopy, _outlinePaint);

    _paint.color = ui.Color.lerp(
      def.canopyColor,
      const ui.Color(0xFFFFFFFF),
      0.18,
    )!;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(canopyCenter.dx - 3, canopyCenter.dy - 5),
        width: canopyW * 0.58,
        height: canopyH * 0.48,
      ),
      _paint,
    );

    const offsets = <ui.Offset>[
      ui.Offset(-9, -4),
      ui.Offset(7, -6),
      ui.Offset(-4, 5),
      ui.Offset(9, 4),
      ui.Offset(0, -1),
    ];

    if (_stage == FruitTreeStage.flowering) {
      _paint.color = def.blossomColor;
      for (final off in offsets) {
        final bc = canopyCenter + off * scale;
        canvas.drawCircle(bc, 2.7, _paint);
        canvas.drawCircle(bc + const ui.Offset(1.4, -1.0), 1.6, _paint);
        _paint.color = const ui.Color(0xFFFFD54F);
        canvas.drawCircle(bc, 0.9, _paint);
        _paint.color = def.blossomColor;
      }
    } else if (_stage == FruitTreeStage.fruiting) {
      _paint.color = const ui.Color(0xFF9CCC65);
      for (final off in offsets) {
        final fc = canopyCenter + off * scale;
        canvas.drawCircle(fc, 2.4, _paint);
        canvas.drawCircle(fc, 2.4, _outlinePaint);
      }
    } else if (_stage == FruitTreeStage.ripe) {
      for (final off in offsets) {
        final fc = canopyCenter + off * scale;
        _drawSpeciesFruit(canvas, fc, def);
      }
      canvas.drawOval(backCanopy.inflate(2), _readyRingPaint);
    }
  }

  void _drawSpeciesFruit(ui.Canvas canvas, ui.Offset c, FruitTreeDef def) {
    switch (_treeType!) {
      case FruitTreeType.apple:
        _paint.color = def.fruitColor;
        canvas.drawCircle(c, 3.2, _paint);
        canvas.drawCircle(c, 3.2, _outlinePaint);
        canvas.drawLine(
          c + const ui.Offset(0, -3.0),
          c + const ui.Offset(0.8, -4.6),
          _stemPaint,
        );
      case FruitTreeType.cherry:
        canvas.drawLine(
          c + const ui.Offset(0, -3.4),
          c + const ui.Offset(-1.6, 0.2),
          _stemPaint,
        );
        canvas.drawLine(
          c + const ui.Offset(0, -3.4),
          c + const ui.Offset(1.6, 0.4),
          _stemPaint,
        );
        _paint.color = def.fruitColor;
        canvas.drawCircle(c + const ui.Offset(-1.6, 0.5), 2.0, _paint);
        canvas.drawCircle(c + const ui.Offset(1.6, 0.7), 2.0, _paint);
        canvas.drawCircle(c + const ui.Offset(-1.6, 0.5), 2.0, _outlinePaint);
        canvas.drawCircle(c + const ui.Offset(1.6, 0.7), 2.0, _outlinePaint);
      case FruitTreeType.orange:
        _paint.color = def.fruitColor;
        canvas.drawCircle(c, 3.3, _paint);
        canvas.drawCircle(c, 3.3, _outlinePaint);
        _paint.color = const ui.Color(0xFFFFE082);
        canvas.drawCircle(c + const ui.Offset(-1.0, -1.0), 0.9, _paint);
      case FruitTreeType.peach:
        _paint.color = def.fruitColor;
        canvas.drawOval(
          ui.Rect.fromCenter(center: c, width: 6.0, height: 5.4),
          _paint,
        );
        _paint.color = const ui.Color(0xFFE57373);
        canvas.drawCircle(c + const ui.Offset(1.0, 0.4), 1.4, _paint);
        canvas.drawOval(
          ui.Rect.fromCenter(center: c, width: 6.0, height: 5.4),
          _outlinePaint,
        );
      case FruitTreeType.mango:
        _paint.color = def.fruitColor;
        canvas.drawOval(
          ui.Rect.fromCenter(center: c, width: 5.0, height: 6.8),
          _paint,
        );
        canvas.drawOval(
          ui.Rect.fromCenter(center: c, width: 5.0, height: 6.8),
          _outlinePaint,
        );
    }
  }
}

/// Manages all orchard planting slots in District 1.
class OrchardManager extends Component {
  OrchardManager({FruitTreeRegistry? registry})
    : registry = registry ?? FruitTreeRegistry(),
      super(priority: -5);

  static const ui.Rect orchardZoneBounds = ui.Rect.fromLTWH(40, 910, 440, 95);
  static const double minimumTreeSpacing = 52.0;

  final FruitTreeRegistry registry;
  final List<OrchardTreeComponent> _slots = <OrchardTreeComponent>[];
  bool _created = false;

  List<OrchardTreeComponent> get slots => List.unmodifiable(_slots);

  /// Creates 6 orchard planting slots along the South Farm Orchard meadow.
  void initializeDefaultOrchard() {
    if (_created) return;
    _created = true;
    const xs = <double>[78, 148, 218, 288, 358, 428];
    for (int i = 0; i < xs.length; i++) {
      final tree = OrchardTreeComponent(
        slotId: 'orchard_$i',
        worldPosition: vector_math.Vector2(xs[i], 968),
        registry: registry,
      );
      _slots.add(tree);
      add(tree);
    }
  }

  /// Validates that [pos] lies inside the South Orchard meadow, is clear of
  /// [solidObstacles], and does not overlap any existing planted tree.
  bool isValidPlantingPosition(
    vector_math.Vector2 pos, {
    String? ignoreSlotId,
    List<ui.Rect> solidObstacles = const <ui.Rect>[],
  }) {
    if (!orchardZoneBounds.contains(ui.Offset(pos.x, pos.y))) {
      return false;
    }
    final treeFootprint = ui.Rect.fromCenter(
      center: ui.Offset(pos.x, pos.y - 6),
      width: 28,
      height: 18,
    );
    for (final solid in solidObstacles) {
      if (treeFootprint.overlaps(solid)) {
        return false;
      }
    }
    for (final slot in _slots) {
      if (slot.slotId == ignoreSlotId) continue;
      if (slot.isPlanted &&
          slot.position.distanceTo(pos) < minimumTreeSpacing) {
        return false;
      }
    }
    return true;
  }

  OrchardTreeComponent? nearestSlot(
    vector_math.Vector2 pos, {
    double range = 44.0,
  }) {
    OrchardTreeComponent? best;
    var bestDist = range;
    for (final slot in _slots) {
      final dist = pos.distanceTo(slot.position);
      if (dist <= bestDist) {
        bestDist = dist;
        best = slot;
      }
    }
    return best;
  }

  void advanceAllGrowth(
    double dt, {
    double seasonMultiplier = 1.0,
    bool autoWater = false,
    SeasonType? season,
  }) {
    for (final slot in _slots) {
      slot.advanceGrowth(
        dt,
        seasonMultiplier: seasonMultiplier,
        autoWater: autoWater,
        season: season,
      );
    }
  }

  List<Map<String, dynamic>> toJson() => _slots.map((s) => s.toJson()).toList();

  void fromJson(List<dynamic> json) {
    for (final raw in json) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final id = map['slotId'] as String?;
      if (id == null) continue;
      for (final slot in _slots) {
        if (slot.slotId == id) {
          slot.fromJson(map);
          break;
        }
      }
    }
  }
}
