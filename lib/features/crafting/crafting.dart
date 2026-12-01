/// Crafting feature module.
///
/// Phase 1 establishes the module boundary. Crafting recipes are implemented
/// in Phase 2.
library;

/// Contract of the crafting feature module.
abstract class CraftingFeature {
  /// Identifiers of the recipes available to the player.
  List<String> get availableRecipeIds;
}
