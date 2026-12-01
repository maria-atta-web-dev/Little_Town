import 'package:my_little_town/data/models/player_save.dart';

/// Coordinates local and cloud saves.
///
/// Phase 1 provides the default no-op synchronizer. The Firebase backed
/// implementation is prepared in the cloud repository module.
abstract interface class SaveSynchronizer {
  /// Runs the synchronization cycle for [localSave].
  Future<void> synchronize(PlayerSave localSave);
}

/// No-op synchronizer used until cloud sync is enabled.
class NoopSaveSynchronizer implements SaveSynchronizer {
  @override
  Future<void> synchronize(PlayerSave localSave) async {
    // Cloud synchronization is not enabled in Phase 1.
    return;
  }
}
