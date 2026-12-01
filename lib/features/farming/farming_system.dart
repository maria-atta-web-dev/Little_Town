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
///
/// The [FarmingSystem] owns the logic for tilling, planting, watering, and
/// harvesting. It validates actions against inventory (seed availability),
/// plot state, and player position. It does not render; rendering is handled
/// by [FarmPlotComponent].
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

  /// Currently selected tool.
  SelectedTool selectedTool = SelectedTool();

  /// Selects [tool] as the active tool.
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

    if (plot.isPlanted) {
      return FarmingActionResult.invalidState;
    }

    plot.till();
    return FarmingActionResult.success;
  }

  /// Attempts to plant seeds in the plot nearest to [worldPosition].
  ///
  /// Consumes one seed from inventory on success.
  FarmingActionResult plantAt(Vector2 worldPosition) {
    if (selectedTool.type != ToolType.seeds ||
        selectedTool.seedItemId == null) {
      return FarmingActionResult.wrongTool;
    }

    final plot = _plotAt(worldPosition);
    if (plot == null) {
      return FarmingActionResult.notInRange;
    }

    if (!plot.isTilled) {
      return FarmingActionResult.notTilled;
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
    return FarmingActionResult.success;
  }

  /// Attempts to harvest the plot nearest to [worldPosition].
  ///
  /// Adds the harvested crop to inventory on success.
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
  void advanceGrowth(double dt) {
    final crops = <String, CropData>{};
    for (final crop in cropRegistry.allCrops) {
      crops[crop.id] = crop;
    }
    grid.advanceAllGrowth(dt, crops);
  }

  FarmPlotComponent? _plotAt(Vector2 worldPosition) {
    // Check plots first (they are the primary interactable farm objects)
    for (final plot in grid.plots) {
      final hitbox = plot.hitbox;
      final center = hitbox.center;
      final diff = Vector2(
        center.dx - worldPosition.x,
        center.dy - worldPosition.y,
      );
      if (diff.length <= 32.0) {
        return plot;
      }
    }
    return null;
  }

  /// Serializes all plot states for saving.
  List<Map<String, dynamic>> toJson() {
    return grid.toJson();
  }

  /// Restores all plot states from saved JSON.
  void fromJson(List<dynamic> json) {
    grid.fromJson(json);
  }
}
