/// Buildings feature module.
///
/// Phase 1 establishes the module boundary. Building placement and ownership
/// are implemented in Phase 2.
library;

/// Contract of the buildings feature module.
abstract class BuildingsFeature {
  /// Identifiers of the buildings owned by the player.
  List<String> get ownedBuildingIds;
}
