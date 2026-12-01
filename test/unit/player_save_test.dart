import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/data/models/player_save.dart';

void main() {
  group('PlayerSave', () {
    test(
      'creates a fresh save with the default player id and schema version',
      () {
        final PlayerSave save = PlayerSave.initial('player-1');

        expect(save.playerId, 'player-1');
        expect(save.schemaVersion, PlayerSave.currentSchemaVersion);
        expect(save.coins, 0);
        expect(save.experience, 0);
        expect(save.inventory, isEmpty);
        expect(save.lastSavedAt, isNull);
        expect(save.lastSyncedAt, isNull);
      },
    );

    test('serializes and deserializes a save preserving all fields', () {
      final DateTime now = DateTime.utc(2026, 12, 1, 10, 0, 0);
      final PlayerSave save = PlayerSave(
        schemaVersion: 1,
        playerId: 'player-9',
        lastSavedAt: now,
        lastSyncedAt: now,
        coins: 125,
        experience: 340,
        inventory: const <String, int>{'seed': 3, 'tool': 1},
      );

      final Map<String, dynamic> json = save.toJson();

      expect(json['schemaVersion'], 1);
      expect(json['playerId'], 'player-9');
      expect(json['coins'], 125);
      expect(json['experience'], 340);

      final PlayerSave restored = PlayerSave.fromJson(json);

      expect(restored.schemaVersion, save.schemaVersion);
      expect(restored.playerId, save.playerId);
      expect(restored.coins, save.coins);
      expect(restored.experience, save.experience);
      expect(restored.inventory, save.inventory);
      expect(restored.lastSavedAt, now);
    });

    test('fills missing fields with defaults when deserializing', () {
      final PlayerSave save = PlayerSave.fromJson(<String, dynamic>{
        'playerId': 'player-2',
      });

      expect(save.schemaVersion, PlayerSave.currentSchemaVersion);
      expect(save.playerId, 'player-2');
      expect(save.coins, 0);
      expect(save.inventory, isEmpty);
    });

    test('throws SaveSchemaMigrationException for future schema versions', () {
      expect(
        () => PlayerSave.fromJson(<String, dynamic>{
          'schemaVersion': PlayerSave.currentSchemaVersion + 1,
        }),
        throwsA(isA<SaveSchemaMigrationException>()),
      );
    });

    test('copyWith overrides provided fields only', () {
      final PlayerSave save = PlayerSave(playerId: 'player-3');

      final PlayerSave updated = save.copyWith(coins: 55);

      expect(updated.coins, 55);
      expect(updated.playerId, 'player-3');
      expect(updated.schemaVersion, save.schemaVersion);
    });
  });

  test('exposes the default save constants', () {
    expect(kDefaultPlayerId, isNotEmpty);
    expect(kPlayerSaveSchemaVersion, greaterThan(0));
  });
}
