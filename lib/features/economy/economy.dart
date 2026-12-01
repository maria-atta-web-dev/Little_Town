/// Economy feature module.
///
/// Phase 1 establishes the module boundary. Currency, shops and trade logic
/// are implemented in Phase 2.
library;

/// Contract of the economy feature module.
abstract class EconomyFeature {
  /// Soft currency balance of the player.
  int get coins;
}
