import 'package:my_little_town/data/models/player_save.dart';

/// Contract for cloud (Firebase) player save storage.
///
/// The local repository stays the source of truth while offline; the cloud
/// repository is only called by the synchronization layer.
abstract interface class CloudPlayerSaveRepository {
  /// Uploads [save] to the player's cloud document.
  Future<void> upload(PlayerSave save);

  /// Downloads the latest cloud save for the player.
  Future<PlayerSave?> download();

  /// Deletes the cloud save.
  Future<void> delete();
}
