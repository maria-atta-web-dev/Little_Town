/// Fishing feature module.
///
/// Phase 1 establishes the module boundary. The fishing mini game is
/// implemented in Phase 2.
library;

/// Contract of the fishing feature module.
abstract class FishingFeature {
  /// Whether the player currently has an active fishing session.
  bool get isFishing;
}
