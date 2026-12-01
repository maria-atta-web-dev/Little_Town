/// NPC feature module.
///
/// Phase 1 establishes the module boundary. NPC conversations and behaviour
/// are implemented in Phase 2.
library;

/// Contract of the NPC feature module.
abstract class NpcFeature {
  /// Identifier of the nearest NPC, if any.
  String? get nearestNpcId;
}
