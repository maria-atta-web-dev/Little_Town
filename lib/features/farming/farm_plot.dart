import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:vector_math/vector_math.dart';

/// State of a single farm plot.
enum FarmPlotState {
  /// Untouched land, not yet prepared.
  empty,

  /// Tilled soil, ready for planting.
  tilled,

  /// Planted with a crop, growing (dry soil).
  planted,

  /// Planted with a crop, watered soil.
  plantedWatered,

  /// Mature crop ready for harvesting.
  ready,
}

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

  /// Unique identifier for this crop type.
  final String id;

  /// Human-readable display name.
  final String name;

  /// Item ID of the seed used to plant this crop.
  final String seedItemId;

  /// Item ID produced when harvesting this crop.
  final String harvestItemId;

  /// Number of distinct growth stages.
  final int growthStages;

  /// Colors for each growth stage (indexed by stage).
  final List<ui.Color> stageColors;

  /// Total seconds to reach maturity.
  final int growTimeSeconds;

  /// Selling price per harvested unit.
  final int sellPrice;

  /// Optional description shown in shops/tooltips.
  final String description;
}

/// A single cultivable farm plot rendered in the game world.
///
/// Each plot has a unique [plotId], tracks its own [state], crop, growth
/// progress, and watering status. All data can be saved and restored.
class FarmPlotComponent extends PositionComponent {
  FarmPlotComponent({
    required this.plotId,
    required this.gridX,
    required this.gridY,
    required this.plotSize,
  }) : super(size: Vector2.all(plotSize));

  /// Unique identifier for this plot (used for save/load).
  final String plotId;

  /// Grid X coordinate.
  final int gridX;

  /// Grid Y coordinate.
  final int gridY;

  /// Size of the plot in logical pixels.
  final double plotSize;

  FarmPlotState _state = FarmPlotState.empty;
  int _growthStage = 0;
  int _secondsPlanted = 0;
  int _secondsWatered = 0;
  String? _cropId;
  bool _isWatered = false;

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

  /// Tills the plot, preparing it for planting.
  void till() {
    _state = FarmPlotState.tilled;
    _growthStage = 0;
    _secondsPlanted = 0;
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

  /// Advances growth by [dt] seconds using game time.
  ///
  /// Watered crops grow faster than dry crops. Returns true when the plot
  /// becomes ready to harvest.
  bool advanceGrowth(double dt, CropData crop) {
    if (!isPlanted || _cropId != crop.id) {
      return false;
    }

    // Watered crops grow at 1.5x speed, dry crops at normal speed.
    final growthRate = _isWatered ? 1.5 : 1.0;
    _secondsPlanted += (dt * growthRate).toInt();

    final secondsPerStage = crop.growTimeSeconds ~/ crop.growthStages;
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

  /// Harvests the plot if ready. Returns the crop harvest item ID if harvested.
  String? harvest() {
    if (_state == FarmPlotState.ready) {
      final harvested = _cropId;
      _state = FarmPlotState.tilled;
      _growthStage = 0;
      _secondsPlanted = 0;
      _secondsWatered = 0;
      _cropId = null;
      _isWatered = false;
      return harvested;
    }
    return null;
  }

  /// Returns the number of seconds this crop has been planted.
  int get secondsPlanted => _secondsPlanted;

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
    _state = FarmPlotState.values[json['state'] as int? ?? 0];
    _growthStage = json['growthStage'] as int? ?? 0;
    _secondsPlanted = json['secondsPlanted'] as int? ?? 0;
    _secondsWatered = json['secondsWatered'] as int? ?? 0;
    _cropId = json['cropId'] as String?;
    _isWatered = (json['isWatered'] as int? ?? 0) == 1;
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();

    // Plot base color depends on state and watering
    switch (_state) {
      case FarmPlotState.empty:
        paint.color = const ui.Color(0xFF8B6B4A);
        break;
      case FarmPlotState.tilled:
        paint.color = const ui.Color(0xFF6B4A2B);
        break;
      case FarmPlotState.planted:
        paint.color = const ui.Color(0xFF5A3E1E);
        break;
      case FarmPlotState.plantedWatered:
        paint.color = const ui.Color(0xFF3E5A4E);
        break;
      case FarmPlotState.ready:
        paint.color = const ui.Color(0xFF4A3218);
        break;
    }
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, plotSize, plotSize), paint);

    // Water indicator overlay
    if (_isWatered) {
      paint.color = const ui.Color(0x6600ACC1);
      canvas.drawRect(ui.Rect.fromLTWH(0, 0, plotSize, plotSize), paint);
    }

    // Tilling lines
    if (isTilled) {
      paint.color = const ui.Color(0xFF3E2810);
      canvas.drawLine(
        ui.Offset(plotSize * 0.33, 0),
        ui.Offset(plotSize * 0.33, plotSize),
        paint..strokeWidth = 1.0,
      );
      canvas.drawLine(
        ui.Offset(plotSize * 0.66, 0),
        ui.Offset(plotSize * 0.66, plotSize),
        paint..strokeWidth = 1.0,
      );
    }

    // Crop growth
    if (isPlanted) {
      _drawCrop(canvas, paint);
    }

    // Ready indicator
    if (_state == FarmPlotState.ready) {
      paint.color = const ui.Color(0xFF00C853);
      paint.style = ui.PaintingStyle.stroke;
      paint.strokeWidth = 2.0;
      canvas.drawCircle(
        ui.Offset(plotSize * 0.8, plotSize * 0.2),
        plotSize * 0.15,
        paint,
      );
    }
  }

  void _drawCrop(ui.Canvas canvas, ui.Paint paint) {
    final centerX = plotSize / 2;
    final centerY = plotSize / 2;

    // Gentle sway animation based on growth stage
    final sway = (_growthStage * 0.1) % 1.0;

    // Stem
    paint.color = const ui.Color(0xFF4A6741);
    canvas.drawRect(
      ui.Rect.fromLTWH(centerX - 1, plotSize * 0.35, 2, plotSize * 0.5),
      paint,
    );

    // Leaves / fruit based on stage
    if (_growthStage >= 1) {
      paint.color = const ui.Color(0xFF7CB342);
      canvas.drawCircle(
        ui.Offset(centerX - 4 + sway, plotSize * 0.35),
        3.0,
        paint,
      );
      canvas.drawCircle(
        ui.Offset(centerX + 4 - sway, plotSize * 0.35),
        3.0,
        paint,
      );
    }
    if (_growthStage >= 2) {
      paint.color = const ui.Color(0xFF4CAF50);
      canvas.drawCircle(ui.Offset(centerX, plotSize * 0.25), 4.0, paint);
    }
    if (_growthStage >= 3) {
      paint.color = const ui.Color(0xFFFFD54F);
      canvas.drawCircle(ui.Offset(centerX, plotSize * 0.2), 5.0, paint);
    }
  }

  /// Returns the world-space hitbox of this plot.
  ui.Rect get hitbox =>
      ui.Rect.fromLTWH(position.x, position.y, plotSize, plotSize);
}

/// A collection of farm plots arranged in a grid.
class FarmPlotGrid extends Component {
  FarmPlotGrid({
    required int columns,
    required int rows,
    required double plotSize,
    required double spacing,
  }) : _columns = columns,
       _rows = rows,
       _plotSize = plotSize,
       _spacing = spacing;

  final int _columns;
  final int _rows;
  final double _plotSize;
  final double _spacing;

  final List<FarmPlotComponent> _plots = <FarmPlotComponent>[];

  /// All plots in the grid.
  List<FarmPlotComponent> get plots => List.unmodifiable(_plots);

  /// Creates the grid at [origin] in world space.
  void createGrid(ui.Offset origin) {
    for (int row = 0; row < _rows; row++) {
      for (int col = 0; col < _columns; col++) {
        final plot = FarmPlotComponent(
          plotId: 'plot_${col}_${row}',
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
  }

  /// Returns the plot at [gridX], [gridY], or null if out of range.
  FarmPlotComponent? plotAt(int gridX, int gridY) {
    if (gridX < 0 || gridX >= _columns || gridY < 0 || gridY >= _rows) {
      return null;
    }
    return _plots[gridY * _columns + gridX];
  }

  /// Returns the plot with [plotId], or null if not found.
  FarmPlotComponent? plotById(String plotId) {
    try {
      return _plots.firstWhere((p) => p.plotId == plotId);
    } on StateError {
      return null;
    }
  }

  /// Returns all solid plot hitboxes for collision.
  List<ui.Rect> get solidHitboxes => _plots.map((p) => p.hitbox).toList();

  /// Returns all plots that are ready to harvest.
  List<FarmPlotComponent> get readyPlots =>
      _plots.where((p) => p.isReady).toList();

  /// Serializes all plot states.
  List<Map<String, dynamic>> toJson() {
    return _plots.map((p) => p.toJson()).toList();
  }

  /// Restores all plot states from JSON.
  void fromJson(List<dynamic> json) {
    for (final entry in json) {
      final map = entry as Map<String, dynamic>;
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
  int advanceAllGrowth(double dt, Map<String, CropData> crops) {
    int readyCount = 0;
    for (final plot in _plots) {
      if (plot.isPlanted && plot.cropId != null) {
        final crop = crops[plot.cropId];
        if (crop != null && plot.advanceGrowth(dt, crop)) {
          readyCount++;
        }
      }
    }
    return readyCount;
  }
}
