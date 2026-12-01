/// Settings feature module.
///
/// Phase 1 establishes the module boundary. Gameplay settings are implemented
/// in Phase 2.
library;

/// Contract of the settings feature module.
abstract class SettingsFeature {
  /// Whether the game audio is currently muted.
  bool get isMuted;
}
