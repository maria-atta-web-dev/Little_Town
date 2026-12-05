import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/cloud_player_save_repository.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';

/// Result of a synchronization cycle.
class SyncResult {
  const SyncResult({
    required this.success,
    required this.localWins,
    required this.cloudWins,
    this.error,
  });

  final bool success;
  final bool localWins;
  final bool cloudWins;
  final Object? error;

  /// Whether a conflict was detected and resolved.
  bool get hasConflict => localWins != cloudWins;
}

/// Coordinates local and cloud saves with conflict resolution.
///
/// Conflict-resolution policy (whole-save revision strategy):
/// - Each save carries `lastSavedAt` (when last modified locally) and
///   `lastSyncedAt` (when last uploaded/downloaded).
/// - On sync, compare the two saves' `lastSavedAt` timestamps.
/// - The save with the later `lastSavedAt` wins — it represents the most
///   recent player progress.
/// - If timestamps are equal, the cloud save wins (assumed authoritative).
/// - The losing side is overwritten with the winner's data.
/// - Local progress is never silently deleted — if local wins, the cloud
///   is updated with local data; if cloud wins, local is replaced.
abstract interface class SaveSynchronizer {
  /// Runs the synchronization cycle for [localSave].
  ///
  /// Returns a [SyncResult] describing the outcome.
  Future<SyncResult> synchronize(PlayerSave localSave);
}

/// Firebase backed synchronizer with conflict resolution.
class FirebaseSaveSynchronizer implements SaveSynchronizer {
  FirebaseSaveSynchronizer({
    required this.localRepository,
    required this.cloudRepository,
  });

  final PlayerSaveRepository localRepository;
  final CloudPlayerSaveRepository cloudRepository;

  @override
  Future<SyncResult> synchronize(PlayerSave localSave) async {
    try {
      final cloudSave = await cloudRepository.download();

      if (cloudSave == null) {
        // No cloud save exists — upload local as the initial cloud save.
        await cloudRepository.upload(localSave);
        return const SyncResult(
          success: true,
          localWins: true,
          cloudWins: false,
        );
      }

      final localTime = localSave.lastSavedAt;
      final cloudTime = cloudSave.lastSavedAt;

      bool localWins;
      if (localTime == null && cloudTime == null) {
        // Both have no timestamps — cloud wins (authoritative).
        localWins = false;
      } else if (localTime == null) {
        localWins = false;
      } else if (cloudTime == null) {
        localWins = true;
      } else {
        localWins = localTime.isAfter(cloudTime);
      }

      if (localWins) {
        // Local is newer — upload to cloud and update local sync timestamp.
        final syncedSave = localSave.copyWith(lastSyncedAt: DateTime.now());
        await cloudRepository.upload(syncedSave);
        await localRepository.save(syncedSave);
        return const SyncResult(
          success: true,
          localWins: true,
          cloudWins: false,
        );
      } else {
        // Cloud is newer — replace local with cloud.
        await localRepository.save(cloudSave);
        return const SyncResult(
          success: true,
          localWins: false,
          cloudWins: true,
        );
      }
    } on AppException {
      rethrow;
    } catch (error) {
      return SyncResult(
        success: false,
        localWins: false,
        cloudWins: false,
        error: error,
      );
    }
  }
}

/// No-op synchronizer used when cloud sync is not available.
class NoopSaveSynchronizer implements SaveSynchronizer {
  @override
  Future<SyncResult> synchronize(PlayerSave localSave) async {
    // Cloud synchronization is not enabled.
    return const SyncResult(success: true, localWins: true, cloudWins: false);
  }
}
