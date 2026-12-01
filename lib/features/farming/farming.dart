library;

import 'package:my_little_town/features/farming/farm_plot.dart';
import 'package:my_little_town/features/farming/environment.dart';
import 'package:my_little_town/features/farming/crop_definitions.dart';

export 'package:my_little_town/features/farming/farm_plot.dart';
export 'package:my_little_town/features/farming/environment.dart';
export 'package:my_little_town/features/farming/crop_definitions.dart';

/// Farming feature module.
///
/// Phase 2 implements the farm environment: plots, terrain, buildings, and
/// decorative objects. Phase 3 extends this with tools, crops, watering,
/// inventory integration, and persistence.

/// Contract of the farming feature module.
abstract class FarmingFeature {
  /// Identifier of the crop currently worked by the player, if any.
  String? get activeCropId;

  /// All farm plots in the current world.
  List<FarmPlotComponent> get plots;

  /// All environment objects in the current world.
  List<WorldObject> get environmentObjects;
}

/// Concrete implementation of [FarmingFeature].
class FarmingFeatureImpl implements FarmingFeature {
  FarmingFeatureImpl();

  final List<FarmPlotComponent> _plots = <FarmPlotComponent>[];
  final List<WorldObject> _environmentObjects = <WorldObject>[];

  @override
  String? get activeCropId => null;

  @override
  List<FarmPlotComponent> get plots => List.unmodifiable(_plots);

  @override
  List<WorldObject> get environmentObjects =>
      List.unmodifiable(_environmentObjects);

  void addPlot(FarmPlotComponent plot) {
    _plots.add(plot);
  }

  void addEnvironmentObject(WorldObject object) {
    _environmentObjects.add(object);
  }
}
