import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('my_little_town_save_test');
    Hive.init(tempDir.path);
  });

  tearDown(() {
    Hive.deleteFromDisk();
  });

  test('loadOrCreate returns a new save when none is stored', () async {
    final LocalPlayerSaveRepository repository = LocalPlayerSaveRepository();

    final PlayerSave save = await repository.loadOrCreate();

    expect(save.playerId, kDefaultPlayerId);
    expect(save.schemaVersion, PlayerSave.currentSchemaVersion);

    final PlayerSave? stored = await repository.load();
    expect(stored, isNotNull);
  });

  test('save stores and load restores the player save', () async {
    final LocalPlayerSaveRepository repository = LocalPlayerSaveRepository();
    final PlayerSave save = await repository.loadOrCreate();
    await repository.save(save.copyWith(coins: 77));

    final PlayerSave? loaded = await repository.load();

    expect(loaded, isNotNull);
    expect(loaded!.coins, 77);
  });

  test('save persists the schema version and player id', () async {
    final LocalPlayerSaveRepository repository = LocalPlayerSaveRepository();
    final PlayerSave save = await repository.loadOrCreate();

    final String? raw = Hive.box<String>(kPlayerSaveBoxName)
        .get(kPlayerSaveBoxKey);
    final Map<String, dynamic> decoded =
        jsonDecode(raw ?? '{}') as Map<String, dynamic>;

    expect(decoded['schemaVersion'], save.schemaVersion);
    expect(decoded['playerId'], save.playerId);
  });

  test('load returns null when no save was stored', () async {
    final LocalPlayerSaveRepository repository = LocalPlayerSaveRepository();

    final PlayerSave? save = await repository.load();

    expect(save, isNull);
  });

  test('load wraps deserialization failures into SaveDataException', () async {
    final LocalPlayerSaveRepository repository = LocalPlayerSaveRepository();
    final box = await Hive.openBox<String>(kPlayerSaveBoxName);
    await box.put(kPlayerSaveBoxKey, 'not-a-json-map');

    expect(() => repository.load(), throwsA(isA<SaveDataException>()));
  });

  test('delete removes the stored save', () async {
    final LocalPlayerSaveRepository repository = LocalPlayerSaveRepository();
    await repository.loadOrCreate();
    await repository.delete();

    final PlayerSave? save = await repository.load();
    expect(save, isNull);
  });
}
