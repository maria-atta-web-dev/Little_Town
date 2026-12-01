import 'package:my_little_town/data/models/player_save.dart';

/// Contract for player save persistence.
///
/// Gameplay features must depend on this interface (or a feature specific
/// repository) instead of concrete storage implementations.
abstract interface class PlayerSaveRepository {
  /// Returns the locally stored [PlayerSave], or `null` when absent.
  Future<PlayerSave?> load();

  /// Returns the locally stored [PlayerSave], creating a fresh one when none
  /// exists yet.
  Future<PlayerSave> loadOrCreate();

  /// Persists [save] locally.
  Future<void> save(PlayerSave save);

  /// Removes the locally stored save.
  Future<void> delete();
}
