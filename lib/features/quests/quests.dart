/// Quests feature module.
///
/// Phase 1 establishes the module boundary. Quest tracking is implemented in
/// Phase 2.
library;

/// Contract of the quests feature module.
abstract class QuestsFeature {
  /// Identifiers of the quests currently active.
  List<String> get activeQuestIds;
}
