/// Cooking feature module.
///
/// Phase 1 establishes the module boundary. Cooking and cooking progression
/// are implemented in Phase 2.
library;

/// Contract of the cooking feature module.
abstract class CookingFeature {
  /// Identifiers of the recipes the player has cooked so far.
  List<String> get cookedRecipeIds;
}
