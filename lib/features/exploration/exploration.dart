/// Exploration feature module.
///
/// Phase 1 establishes the module boundary. Map discovery and exploration
/// progress are implemented in Phase 2.
library;

/// Contract of the exploration feature module.
abstract class ExplorationFeature {
  /// Exploration progress value of the player.
  double get explorationProgress;
}
