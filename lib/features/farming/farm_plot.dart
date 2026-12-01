import 'dart:ui' as ui;

import 'package:flame/components.dart';

/// State of a single farm plot.
enum FarmPlotState {
  /// Empty, untilled dirt.
  empty,

  /// Tilled soil, ready for planting.
  tilled,

  /// Planted with a crop, growing.
  planted,

  /// Ready to harvest.
  ready,
}

/// Data describing a crop type.
class CropData {
  const CropData({
    required this.id,
    required this.name,
    required this.growthStages,
    required this.stageColors,
    required this.growTimeSeconds,
    required this.sellPrice,
  });

  final String id;
  final String name;
  final int growthStages;
  final List<ui.Color> stageColors;
  final int growTimeSeconds;
  final int sellPrice;
}

/// A single cultivable farm plot rendered in the game world.
class FarmPlotComponent extends PositionComponent {
  FarmPlotComponent({
    required this.gridX,
    required this.gridY,
    required this.plotSize,
  }) : super(size: Vector2.all(plotSize));

  /// Grid X coordinate.
  final int gridX;

  /// Grid Y coordinate.
  final int gridY;

  /// Size of the plot in logical pixels.
  final double plotSize;

  FarmPlotState _state = FarmPlotState.empty;
  int _growthStage = 0;
  int _secondsPlanted = 0;
  String? _cropId;

  FarmPlotState get state => _state;
  int get growthStage => _growthStage;
  String? get cropId => _cropId;
  bool get isReady => _state == FarmPlotState.ready;
  bool get isTilled =>
      _state == FarmPlotState.tilled ||
      _state == FarmPlotState.planted ||
      _state == FarmPlotState.ready;

  /// Tills the plot, preparing it for planting.
  void till() {
    _state = FarmPlotState.tilled;
    _growthStage = 0;
    _secondsPlanted = 0;
    _cropId = null;
  }

  /// Plants [crop] on this plot. Requires the plot to be tilled.
  void plant(String cropId, CropData crop) {
    if (_state != FarmPlotState.tilled) {
      return;
    }
    _state = FarmPlotState.planted;
    _growthStage = 0;
    _secondsPlanted = 0;
    _cropId = cropId;
  }

  /// Advances growth by [dt] seconds. Returns true if the plot became ready.
  bool advanceGrowth(double dt, CropData crop) {
    if (_state != FarmPlotState.planted || _cropId != crop.id) {
      return false;
    }

    _secondsPlanted += dt.toInt();
    final targetStage =
        (_secondsPlanted ~/ (crop.growTimeSeconds ~/ crop.growthStages)).clamp(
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
      _cropId = null;
      return harvested;
    }
    return null;
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();

    // Plot base - tilled dirt or grass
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
      case FarmPlotState.ready:
        paint.color = const ui.Color(0xFF4A3218);
        break;
    }
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, plotSize, plotSize), paint);

    // Tilling lines
    if (_state == FarmPlotState.tilled ||
        _state == FarmPlotState.planted ||
        _state == FarmPlotState.ready) {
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
    if (_state == FarmPlotState.planted || _state == FarmPlotState.ready) {
      _drawCrop(canvas, paint);
    }
  }

  void _drawCrop(ui.Canvas canvas, ui.Paint paint) {
    final centerX = plotSize / 2;

    // Stem
    paint.color = const ui.Color(0xFF4A6741);
    canvas.drawRect(
      ui.Rect.fromLTWH(centerX - 1, plotSize * 0.3, 2, plotSize * 0.5),
      paint,
    );

    // Leaves / fruit based on stage
    if (_growthStage >= 1) {
      paint.color = const ui.Color(0xFF7CB342);
      canvas.drawCircle(ui.Offset(centerX - 4, plotSize * 0.35), 3.0, paint);
      canvas.drawCircle(ui.Offset(centerX + 4, plotSize * 0.35), 3.0, paint);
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

  /// Returns all solid plot hitboxes for collision.
  List<ui.Rect> get solidHitboxes => _plots.map((p) => p.hitbox).toList();
}
