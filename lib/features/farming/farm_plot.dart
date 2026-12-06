import 'dart:ui' as ui;

import 'package:flame/components.dart';

/// State of a single farm plot.
enum FarmPlotState { empty, tilled, planted, plantedWatered, ready }

/// Data describing a crop type.
class CropData {
  const CropData({
    required this.id,
    required this.name,
    required this.seedItemId,
    required this.harvestItemId,
    required this.growthStages,
    required this.stageColors,
    required this.growTimeSeconds,
    required this.sellPrice,
    this.description = '',
  });

  final String id;
  final String name;
  final String seedItemId;
  final String harvestItemId;
  final int growthStages;
  final List<ui.Color> stageColors;
  final int growTimeSeconds;
  final int sellPrice;
  final String description;
}

/// A single cultivable farm plot rendered in the game world.
class FarmPlotComponent extends PositionComponent {
  FarmPlotComponent({
    required this.plotId,
    required this.gridX,
    required this.gridY,
    required this.plotSize,
  }) : super(size: Vector2.all(plotSize));

  final String plotId;
  final int gridX;
  final int gridY;
  final double plotSize;

  FarmPlotState _state = FarmPlotState.empty;
  int _growthStage = 0;
  int _secondsPlanted = 0;
  double _growthAccumulator = 0.0;
  int _secondsWatered = 0;
  String? _cropId;
  bool _isWatered = false;
  bool isLocked = false;
  double _sparkleTimer = 0.0;

  static final ui.Paint _lockedSoilPaint = ui.Paint()
    ..color = const ui.Color(0xFF71874C);
  static final ui.Paint _lockedRockPaint = ui.Paint()
    ..color = const ui.Color(0xFF8D8A82);
  static final ui.Paint _soilPaint = ui.Paint();
  static final ui.Paint _soilHighlightPaint = ui.Paint()
    ..color = const ui.Color(0x28FFF8E7);
  static final ui.Paint _borderPaint = ui.Paint()
    ..color = const ui.Color(0xFF4E342E)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.2;
  static final ui.Paint _waterOverlayPaint = ui.Paint()
    ..color = const ui.Color(0x5200ACC1);
  static final ui.Paint _dropletPaint = ui.Paint()
    ..color = const ui.Color(0xCCB2EBF2);
  static final ui.Paint _furrowPaint = ui.Paint()
    ..color = const ui.Color(0xFF3E2810)
    ..strokeWidth = 1.2;
  static final ui.Paint _readyRingPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFEB3B)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.8;
  static final ui.Paint _stemPaint = ui.Paint()
    ..color = const ui.Color(0xFF33691E);
  static final ui.Paint _leafLightPaint = ui.Paint()
    ..color = const ui.Color(0xFF7CB342);
  static final ui.Paint _leafPaint = ui.Paint()
    ..color = const ui.Color(0xFF4CAF50);
  static final ui.Paint _fruitPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFD54F);
  static final ui.Paint _fruitAccentPaint = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF);

  FarmPlotState get state => _state;
  int get growthStage => _growthStage;
  String? get cropId => _cropId;
  bool get isReady => _state == FarmPlotState.ready;
  bool get isTilled =>
      _state == FarmPlotState.tilled ||
      _state == FarmPlotState.planted ||
      _state == FarmPlotState.plantedWatered ||
      _state == FarmPlotState.ready;
  bool get isPlanted =>
      _state == FarmPlotState.planted ||
      _state == FarmPlotState.plantedWatered ||
      _state == FarmPlotState.ready;
  bool get isWatered => _isWatered;
  int get secondsPlanted => _secondsPlanted;

  /// Tills the plot, preparing it for planting.
  void till() {
    _state = FarmPlotState.tilled;
    _growthStage = 0;
    _secondsPlanted = 0;
    _growthAccumulator = 0.0;
    _secondsWatered = 0;
    _cropId = null;
    _isWatered = false;
  }

  /// Plants [crop] on this plot. Requires the plot to be tilled.
  void plant(String cropId, CropData crop) {
    if (_state != FarmPlotState.tilled) {
      return;
    }
    _state = FarmPlotState.planted;
    _growthStage = 0;
    _secondsPlanted = 0;
    _growthAccumulator = 0.0;
    _secondsWatered = 0;
    _cropId = cropId;
    _isWatered = false;
  }

  /// Waters the planted crop. Only valid when planted and not already watered.
  void water() {
    if (!isPlanted || _isWatered) {
      return;
    }
    _isWatered = true;
    if (_state == FarmPlotState.planted) {
      _state = FarmPlotState.plantedWatered;
    }
    _secondsWatered = _secondsPlanted;
  }

  /// Advances growth by [dt] seconds using fractional accumulation.
  bool advanceGrowth(
    double dt,
    CropData crop, {
    double seasonMultiplier = 1.0,
  }) {
    if (!isPlanted || _state == FarmPlotState.ready || _cropId != crop.id) {
      return false;
    }

    final growthRate = (_isWatered ? 1.5 : 1.0) * seasonMultiplier;
    _growthAccumulator += dt * growthRate;
    if (_growthAccumulator >= 1.0) {
      final wholeSeconds = _growthAccumulator.floor();
      _growthAccumulator -= wholeSeconds;
      _secondsPlanted += wholeSeconds;
    }

    final secondsPerStage = (crop.growTimeSeconds / crop.growthStages).clamp(
      1.0,
      double.infinity,
    );
    final targetStage = (_secondsPlanted ~/ secondsPerStage).clamp(
      0,
      crop.growthStages - 1,
    );
    if (targetStage != _growthStage) {
      _growthStage = targetStage;
    }

    if (_secondsPlanted >= crop.growTimeSeconds) {
      _state = FarmPlotState.ready;
      _growthStage = crop.growthStages - 1;
      return true;
    }
    return false;
  }

  /// Harvests the plot if ready. Returns the crop id if harvested.
  String? harvest() {
    if (_state == FarmPlotState.ready) {
      final harvested = _cropId;
      _state = FarmPlotState.tilled;
      _growthStage = 0;
      _secondsPlanted = 0;
      _growthAccumulator = 0.0;
      _secondsWatered = 0;
      _cropId = null;
      _isWatered = false;
      return harvested;
    }
    return null;
  }

  /// Serializes this plot's state to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'plotId': plotId,
      'state': _state.index,
      'growthStage': _growthStage,
      'secondsPlanted': _secondsPlanted,
      'secondsWatered': _secondsWatered,
      'cropId': _cropId,
      'isWatered': _isWatered ? 1 : 0,
    };
  }

  /// Restores this plot's state from a JSON-compatible map.
  void fromJson(Map<String, dynamic> json) {
    final stateIdx = (json['state'] as int? ?? 0).clamp(
      0,
      FarmPlotState.values.length - 1,
    );
    _state = FarmPlotState.values[stateIdx];
    _growthStage = json['growthStage'] as int? ?? 0;
    _secondsPlanted = json['secondsPlanted'] as int? ?? 0;
    _growthAccumulator = 0.0;
    _secondsWatered = json['secondsWatered'] as int? ?? 0;
    _cropId = json['cropId'] as String?;
    _isWatered = (json['isWatered'] as int? ?? 0) == 1;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_state == FarmPlotState.ready) {
      _sparkleTimer = (_sparkleTimer + dt) % 10.0;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    switch (_state) {
      case FarmPlotState.empty:
        _soilPaint.color = const ui.Color(0xFF8D6E4E);
      case FarmPlotState.tilled:
        _soilPaint.color = const ui.Color(0xFF6B4A2B);
      case FarmPlotState.planted:
        _soilPaint.color = const ui.Color(0xFF5A3E1E);
      case FarmPlotState.plantedWatered:
        _soilPaint.color = const ui.Color(0xFF3E5245);
      case FarmPlotState.ready:
        _soilPaint.color = const ui.Color(0xFF4A3218);
    }
    final rect = ui.Rect.fromLTWH(0, 0, plotSize, plotSize);
    final rrect = ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(3));
    if (isLocked) {
      canvas.drawRRect(rrect, _lockedSoilPaint);
      canvas.drawRRect(rrect, _borderPaint);
      canvas.drawCircle(
        ui.Offset(plotSize * 0.35, plotSize * 0.45),
        4.0,
        _lockedRockPaint,
      );
      canvas.drawCircle(
        ui.Offset(plotSize * 0.65, plotSize * 0.62),
        3.0,
        _lockedRockPaint,
      );
      return;
    }
    canvas.drawRRect(rrect, _soilPaint);
    canvas.drawRect(
      ui.Rect.fromLTWH(2, 1.5, plotSize - 4, 2.5),
      _soilHighlightPaint,
    );
    canvas.drawRRect(rrect, _borderPaint);

    if (_isWatered) {
      canvas.drawRRect(rrect, _waterOverlayPaint);
      canvas.drawCircle(
        ui.Offset(plotSize * 0.22, plotSize * 0.26),
        1.4,
        _dropletPaint,
      );
      canvas.drawCircle(
        ui.Offset(plotSize * 0.76, plotSize * 0.74),
        1.4,
        _dropletPaint,
      );
    }

    if (isTilled) {
      canvas.drawLine(
        ui.Offset(plotSize * 0.33, 3),
        ui.Offset(plotSize * 0.33, plotSize - 3),
        _furrowPaint,
      );
      canvas.drawLine(
        ui.Offset(plotSize * 0.66, 3),
        ui.Offset(plotSize * 0.66, plotSize - 3),
        _furrowPaint,
      );
    }

    if (isPlanted) {
      _drawCrop(canvas);
    }

    if (_state == FarmPlotState.ready) {
      final pulse = 1.0 - (((_sparkleTimer % 1.2) - 0.6).abs() / 0.6);
      final sx = plotSize * 0.79;
      final sy = plotSize * 0.21 - pulse * 1.4;
      canvas.drawCircle(
        ui.Offset(sx, sy),
        plotSize * (0.12 + 0.04 * pulse),
        _readyRingPaint,
      );
      canvas.drawCircle(
        ui.Offset(sx, sy),
        1.7 + 0.6 * pulse,
        _fruitAccentPaint,
      );
    }
  }

  void _drawCrop(ui.Canvas canvas) {
    final centerX = plotSize / 2;

    canvas.drawRect(
      ui.Rect.fromLTWH(centerX - 1.5, plotSize * 0.38, 3, plotSize * 0.45),
      _stemPaint,
    );

    if (_growthStage >= 1) {
      canvas.drawCircle(
        ui.Offset(centerX - 5, plotSize * 0.48),
        3.2,
        _leafLightPaint,
      );
      canvas.drawCircle(
        ui.Offset(centerX + 5, plotSize * 0.48),
        3.2,
        _leafLightPaint,
      );
    }
    if (_growthStage >= 2) {
      canvas.drawCircle(
        ui.Offset(centerX - 3, plotSize * 0.34),
        4.2,
        _leafPaint,
      );
      canvas.drawCircle(
        ui.Offset(centerX + 3, plotSize * 0.34),
        4.2,
        _leafPaint,
      );
    }
    if (_growthStage >= 3) {
      switch (_cropId) {
        case 'carrot':
          _fruitPaint.color = const ui.Color(0xFFFF7043);
          canvas.drawRRect(
            ui.RRect.fromRectAndRadius(
              ui.Rect.fromCenter(
                center: ui.Offset(centerX, plotSize * 0.62),
                width: 6.5,
                height: 8.5,
              ),
              const ui.Radius.circular(3),
            ),
            _fruitPaint,
          );
        case 'tomato':
          _fruitPaint.color = const ui.Color(0xFFE53935);
          canvas.drawCircle(
            ui.Offset(centerX - 4, plotSize * 0.32),
            3.4,
            _fruitPaint,
          );
          canvas.drawCircle(
            ui.Offset(centerX + 4, plotSize * 0.36),
            3.4,
            _fruitPaint,
          );
          canvas.drawCircle(
            ui.Offset(centerX, plotSize * 0.23),
            3.2,
            _fruitPaint,
          );
        case 'strawberry':
          _fruitPaint.color = const ui.Color(0xFFEC407A);
          canvas.drawCircle(
            ui.Offset(centerX - 3.8, plotSize * 0.38),
            2.8,
            _fruitPaint,
          );
          canvas.drawCircle(
            ui.Offset(centerX + 3.8, plotSize * 0.38),
            2.8,
            _fruitPaint,
          );
          canvas.drawCircle(
            ui.Offset(centerX, plotSize * 0.28),
            2.8,
            _fruitPaint,
          );
        case 'potato':
          _fruitPaint.color = const ui.Color(0xFFD7A86E);
          canvas.drawOval(
            ui.Rect.fromCenter(
              center: ui.Offset(centerX - 3.5, plotSize * 0.66),
              width: 6,
              height: 4.5,
            ),
            _fruitPaint,
          );
          canvas.drawOval(
            ui.Rect.fromCenter(
              center: ui.Offset(centerX + 3.5, plotSize * 0.64),
              width: 6,
              height: 4.5,
            ),
            _fruitPaint,
          );
        default:
          _fruitPaint.color = const ui.Color(0xFFF3E5F5);
          canvas.drawCircle(
            ui.Offset(centerX, plotSize * 0.62),
            5.0,
            _fruitPaint,
          );
          _fruitPaint.color = const ui.Color(0xFFAB47BC);
          canvas.drawRect(
            ui.Rect.fromCenter(
              center: ui.Offset(centerX, plotSize * 0.56),
              width: 7.5,
              height: 2.5,
            ),
            _fruitPaint,
          );
      }
    }
  }

  ui.Rect get hitbox =>
      ui.Rect.fromLTWH(position.x, position.y, plotSize, plotSize);
}

/// A collection of farm plots arranged in a grid.
class FarmPlotGrid extends Component {
  FarmPlotGrid({
    required this._columns,
    required this._rows,
    required this._plotSize,
    required this._spacing,
    this.includeExpansion = false,
  }) : super(priority: -10);

  final int _columns;
  final int _rows;
  final double _plotSize;
  final double _spacing;
  final bool includeExpansion;

  final List<FarmPlotComponent> _plots = <FarmPlotComponent>[];
  int _unlockedTier = 1;

  int get unlockedTier => _unlockedTier;
  List<FarmPlotComponent> get plots => List.unmodifiable(_plots);

  /// Creates the grid at [origin] in world space plus expansion plots.
  void createGrid(ui.Offset origin) {
    if (_plots.isNotEmpty) {
      for (final plot in _plots) {
        plot.removeFromParent();
      }
      _plots.clear();
    }
    for (int row = 0; row < _rows; row++) {
      for (int col = 0; col < _columns; col++) {
        final plot = FarmPlotComponent(
          plotId: 'plot_${col}_$row',
          gridX: col,
          gridY: row,
          plotSize: _plotSize,
        );
        plot.position = Vector2(
          origin.dx + col * (_plotSize + _spacing),
          origin.dy + row * (_plotSize + _spacing),
        );
        _plots.add(plot);
        add(plot);
      }
    }
    if (includeExpansion) {
      for (int expIdx = 0; expIdx < 12; expIdx++) {
        final col = expIdx % 2;
        final row = expIdx ~/ 2;
        final tierRequired = row < 3 ? 2 : 3;
        final plot = FarmPlotComponent(
          plotId: 'plot_exp_$expIdx',
          gridX: 6 + col,
          gridY: row,
          plotSize: _plotSize,
        )..isLocked = _unlockedTier < tierRequired;
        plot.position = Vector2(
          96.0 + col * (_plotSize + _spacing),
          678.0 + row * (_plotSize + _spacing),
        );
        _plots.add(plot);
        add(plot);
      }
    }
  }

  /// Unlocks expansion plots up to [tier] (1..3).
  void setUnlockedTier(int tier) {
    _unlockedTier = tier.clamp(1, 3);
    for (final plot in _plots) {
      if (!plot.plotId.startsWith('plot_exp_')) continue;
      final idx = int.tryParse(plot.plotId.substring(9)) ?? 0;
      final tierRequired = (idx ~/ 2) < 3 ? 2 : 3;
      plot.isLocked = _unlockedTier < tierRequired;
    }
  }

  FarmPlotComponent? plotAt(int gridX, int gridY) {
    if (gridX < 0 || gridX >= _columns || gridY < 0 || gridY >= _rows) {
      return null;
    }
    return _plots[gridY * _columns + gridX];
  }

  FarmPlotComponent? plotById(String plotId) {
    for (final p in _plots) {
      if (p.plotId == plotId) return p;
    }
    return null;
  }

  /// Farm plots are walkable soil tiles (empty list returned for solids).
  List<ui.Rect> get solidHitboxes => const <ui.Rect>[];

  List<FarmPlotComponent> get readyPlots =>
      _plots.where((p) => p.isReady).toList();

  List<Map<String, dynamic>> toJson() {
    return _plots.map((p) => p.toJson()).toList();
  }

  void fromJson(List<dynamic> json) {
    for (final entry in json) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);
      final plotId = map['plotId'] as String?;
      if (plotId != null) {
        final plot = plotById(plotId);
        if (plot != null) {
          plot.fromJson(map);
        }
      }
    }
  }

  /// Advances growth for all planted plots.
  int advanceAllGrowth(
    double dt,
    Map<String, CropData> crops, {
    double seasonMultiplier = 1.0,
    bool autoWater = false,
  }) {
    int readyCount = 0;
    for (final plot in _plots) {
      if (autoWater && plot.isPlanted && !plot.isWatered) {
        plot.water();
      }
      if (plot.isPlanted && plot.cropId != null) {
        final crop = crops[plot.cropId];
        if (crop != null &&
            plot.advanceGrowth(dt, crop, seasonMultiplier: seasonMultiplier)) {
          readyCount++;
        }
      }
    }
    return readyCount;
  }
}
