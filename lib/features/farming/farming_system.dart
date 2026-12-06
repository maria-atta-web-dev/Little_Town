import 'package:my_little_town/features/farming/crop_definitions.dart';
import 'package:my_little_town/features/farming/farm_plot.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:vector_math/vector_math.dart';

/// Result of a farming action performed by the player.
enum FarmingActionResult {
  success,
  notInRange,
  notTilled,
  notPlanted,
  alreadyWatered,
  noSeeds,
  wrongTool,
  notReady,
  invalidState,
}

/// Tool selection state for the player.
class SelectedTool {
  SelectedTool({this.type = ToolType.none, this.seedItemId});

  final ToolType type;
  final String? seedItemId;

  SelectedTool copyWith({ToolType? type, String? seedItemId}) {
    return SelectedTool(
      type: type ?? this.type,
      seedItemId: seedItemId ?? this.seedItemId,
    );
  }
}

/// Connects farm plots, tools, inventory, and player actions into a complete
/// farming gameplay loop.
class FarmingSystem {
  FarmingSystem({
    required this.grid,
    required this.inventory,
    required this.cropRegistry,
    required this.seedRegistry,
  });

  final FarmPlotGrid grid;
  final InventoryFeature inventory;
  final CropRegistry cropRegistry;
  final SeedRegistry seedRegistry;
  Map<String, CropData>? _cachedCrops;

  /// Currently selected tool.
  SelectedTool selectedTool = SelectedTool();

  int hoeTier = 1;
  int wateringTier = 1;

  /// Selects [type] as the active tool.
  void selectTool(ToolType type) {
    selectedTool = SelectedTool(type: type);
  }

  /// Selects a seed tool for planting [seedItemId].
  void selectSeed(String seedItemId) {
    selectedTool = SelectedTool(type: ToolType.seeds, seedItemId: seedItemId);
  }

  /// Clears the current tool selection.
  void clearSelection() {
    selectedTool = SelectedTool();
  }

  /// Attempts to till the plot nearest to [worldPosition].
  FarmingActionResult tillAt(Vector2 worldPosition) {
    if (selectedTool.type != ToolType.hoe) {
      return FarmingActionResult.wrongTool;
    }

    final plot = _plotAt(worldPosition);
    if (plot == null) {
      return FarmingActionResult.notInRange;
    }

    if (plot.isLocked || plot.isPlanted) {
      return FarmingActionResult.invalidState;
    }

    plot.till();
    if (hoeTier >= 2) {
      for (final neighbor in grid.plots) {
        if (!neighbor.isLocked &&
            !neighbor.isPlanted &&
            !neighbor.isTilled &&
            neighbor.gridY == plot.gridY &&
            (neighbor.gridX - plot.gridX).abs() <= (hoeTier - 1)) {
          neighbor.till();
        }
      }
    }
    return FarmingActionResult.success;
  }

  /// Attempts to plant seeds in the plot nearest to [worldPosition].
  FarmingActionResult plantAt(Vector2 worldPosition) {
    if (selectedTool.type != ToolType.seeds ||
        selectedTool.seedItemId == null) {
      return FarmingActionResult.wrongTool;
    }

    final plot = _plotAt(worldPosition);
    if (plot == null) {
      return FarmingActionResult.notInRange;
    }

    if (plot.isLocked || !plot.isTilled) {
      return FarmingActionResult.notTilled;
    }
    if (plot.isPlanted) {
      return FarmingActionResult.invalidState;
    }

    final seedItemId = selectedTool.seedItemId!;
    if (!inventory.has(seedItemId, 1)) {
      return FarmingActionResult.noSeeds;
    }

    final crop = cropRegistry.cropBySeedId(seedItemId);
    if (crop == null) {
      return FarmingActionResult.invalidState;
    }

    inventory.remove(seedItemId, 1);
    plot.plant(crop.id, crop);
    return FarmingActionResult.success;
  }

  /// Attempts to water the plot nearest to [worldPosition].
  FarmingActionResult waterAt(Vector2 worldPosition) {
    if (selectedTool.type != ToolType.wateringCan) {
      return FarmingActionResult.wrongTool;
    }

    final plot = _plotAt(worldPosition);
    if (plot == null) {
      return FarmingActionResult.notInRange;
    }

    if (!plot.isPlanted) {
      return FarmingActionResult.notPlanted;
    }

    if (plot.isWatered) {
      return FarmingActionResult.alreadyWatered;
    }

    plot.water();
    if (wateringTier >= 2) {
      for (final neighbor in grid.plots) {
        if (!neighbor.isLocked &&
            neighbor.isPlanted &&
            !neighbor.isWatered &&
            (neighbor.gridX - plot.gridX).abs() <= (wateringTier - 1) &&
            (neighbor.gridY - plot.gridY).abs() <= 1) {
          neighbor.water();
        }
      }
    }
    return FarmingActionResult.success;
  }

  /// Attempts to harvest the plot nearest to [worldPosition].
  FarmingActionResult harvestAt(Vector2 worldPosition) {
    if (selectedTool.type != ToolType.harvest) {
      return FarmingActionResult.wrongTool;
    }

    final plot = _plotAt(worldPosition);
    if (plot == null) {
      return FarmingActionResult.notInRange;
    }

    if (!plot.isReady) {
      return FarmingActionResult.notReady;
    }

    final harvestedId = plot.harvest();
    if (harvestedId == null) {
      return FarmingActionResult.invalidState;
    }

    final crop = cropRegistry.cropById(harvestedId);
    if (crop == null) {
      return FarmingActionResult.invalidState;
    }

    inventory.add(crop.harvestItemId, 1);
    return FarmingActionResult.success;
  }

  /// Returns whether [worldPosition] is within range of any farm plot.
  bool isNearPlot(Vector2 worldPosition) => _plotAt(worldPosition) != null;

  /// Returns the plot nearest to [worldPosition] within interaction range.
  FarmPlotComponent? nearestPlot(Vector2 worldPosition) =>
      _plotAt(worldPosition);

  /// Returns a human-readable message for [result].
  String messageFor(FarmingActionResult result) {
    switch (result) {
      case FarmingActionResult.success:
        return 'Action completed.';
      case FarmingActionResult.notInRange:
        return 'Too far away. Move closer.';
      case FarmingActionResult.notTilled:
        return 'Soil must be tilled first.';
      case FarmingActionResult.notPlanted:
        return 'Nothing planted here.';
      case FarmingActionResult.alreadyWatered:
        return 'Already watered.';
      case FarmingActionResult.noSeeds:
        return 'Not enough seeds.';
      case FarmingActionResult.wrongTool:
        return 'Wrong tool selected.';
      case FarmingActionResult.notReady:
        return 'Crop is not ready to harvest.';
      case FarmingActionResult.invalidState:
        return 'Cannot perform this action.';
    }
  }

  /// Advances growth for all plots by [dt] seconds.
  void advanceGrowth(
    double dt, {
    double seasonMultiplier = 1.0,
    bool autoWater = false,
  }) {
    _cachedCrops ??= <String, CropData>{
      for (final crop in cropRegistry.allCrops) crop.id: crop,
    };
    grid.advanceAllGrowth(
      dt,
      _cachedCrops!,
      seasonMultiplier: seasonMultiplier,
      autoWater: autoWater,
    );
  }

  FarmPlotComponent? _plotAt(Vector2 worldPosition) {
    FarmPlotComponent? nearest;
    var bestDist = 42.0;
    for (final plot in grid.plots) {
      if (plot.isLocked) continue;
      final center = plot.hitbox.center;
      final dx = center.dx - worldPosition.x;
      final dy = center.dy - worldPosition.y;
      final dist = Vector2(dx, dy).length;
      if (dist <= bestDist) {
        bestDist = dist;
        nearest = plot;
      }
    }
    return nearest;
  }

  List<Map<String, dynamic>> toJson() => grid.toJson();

  void fromJson(List<dynamic> json) => grid.fromJson(json);
}
