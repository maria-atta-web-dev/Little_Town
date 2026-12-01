import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';

/// Hive backed implementation of [PlayerSaveRepository].
///
/// The save is stored as a JSON string inside a Hive box, which keeps the
/// storage layer independent from the (future) cloud implementation and makes
/// serialization concerns live in the data model.
class LocalPlayerSaveRepository implements PlayerSaveRepository {
  LocalPlayerSaveRepository({HiveInterface? hive}) : _hive = hive ?? Hive;

  final HiveInterface _hive;

  @override
  Future<PlayerSave?> load() async {
    final box = await _hive.openBox<String>(kPlayerSaveBoxName);
    final dynamic raw = box.get(kPlayerSaveBoxKey);

    if (raw == null) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
      return PlayerSave.fromJson(decoded);
    } on SaveSchemaMigrationException {
      rethrow;
    } catch (error) {
      throw SaveDataException(
        message: 'Failed to deserialize local player save: $error',
        cause: error,
      );
    }
  }

  @override
  Future<PlayerSave> loadOrCreate() async {
    final PlayerSave? existing = await load();
    if (existing != null) {
      return existing;
    }

    final PlayerSave newSave = PlayerSave.initial(kDefaultPlayerId);
    await save(newSave);
    return newSave;
  }

  @override
  Future<void> save(PlayerSave save) async {
    final box = await _hive.openBox<String>(kPlayerSaveBoxName);
    await box.put(kPlayerSaveBoxKey, jsonEncode(save.toJson()));
  }

  @override
  Future<void> delete() async {
    final box = await _hive.openBox<String>(kPlayerSaveBoxName);
    await box.delete(kPlayerSaveBoxKey);
  }
}
