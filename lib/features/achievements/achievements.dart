/// Achievements feature module.
///
/// Phase 1 establishes the module boundary. Achievement tracking is
/// implemented in Phase 2.
library;

/// Contract of the achievements feature module.
abstract class AchievementsFeature {
  /// Identifiers of the achievements unlocked by the player.
  List<String> get unlockedAchievementIds;
}
