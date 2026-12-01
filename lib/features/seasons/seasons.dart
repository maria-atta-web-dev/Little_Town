/// Seasons feature module.
///
/// Phase 1 establishes the module boundary. Seasonal content is implemented
/// in Phase 2.
library;

/// Contract of the seasons feature module.
abstract class SeasonsFeature {
  /// Identifier of the current season.
  int get currentSeason;
}
