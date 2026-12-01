/// Farming feature module.
///
/// Phase 1 establishes the module boundary. Planting, watering and
/// harvesting loops are implemented in Phase 2.
library;

/// Contract of the farming feature module.
abstract class FarmingFeature {
  /// Identifier of the crop currently worked by the player, if any.
  String? get activeCropId;
}
