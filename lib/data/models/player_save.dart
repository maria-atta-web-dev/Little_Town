import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/errors/exceptions.dart';

/// Versioned player save model for My Little Town: Pixel Days.
///
/// Phase 1 implements schema version [PlayerSave.currentSchemaVersion]. Future
/// versions must add migration logic in [PlayerSave.fromJson] before raising
/// the current version.
class PlayerSave {
  const PlayerSave({
    this.schemaVersion = kPlayerSaveSchemaVersion,
    this.playerId = kDefaultPlayerId,
    this.lastSavedAt,
    this.lastSyncedAt,
    this.coins = 0,
    this.experience = 0,
    this.inventory = const <String, int>{},
    this.farmPlots = const <Map<String, dynamic>>[],
    this.npcFriendships = const <Map<String, dynamic>>[],
    this.animalStates = const <Map<String, dynamic>>[],
  });

  /// Current schema version implemented by this build.
  static const int currentSchemaVersion = kPlayerSaveSchemaVersion;

  /// Schema version of this save instance.
  final int schemaVersion;

  /// Identifier of the player this save belongs to.
  final String playerId;

  /// When the save was last written locally.
  final DateTime? lastSavedAt;

  /// When the save was last uploaded to the cloud.
  final DateTime? lastSyncedAt;

  /// Soft currency of the player.
  final int coins;

  /// Experience / progress value of the player.
  final int experience;

  /// Simple inventory state: item id -> quantity.
  final Map<String, int> inventory;

  /// Farm plot states serialized as JSON list.
  final List<Map<String, dynamic>> farmPlots;

  /// NPC friendship states serialized as JSON list.
  final List<Map<String, dynamic>> npcFriendships;

  /// Animal states serialized as JSON list.
  final List<Map<String, dynamic>> animalStates;

  /// Creates a fresh save for a newly created player.
  factory PlayerSave.initial(String playerId) {
    return PlayerSave(playerId: playerId);
  }

  /// Creates a save instance from a decoded JSON map.
  factory PlayerSave.fromJson(Map<String, dynamic> json) {
    final int schemaVersion =
        _readInt(json, 'schemaVersion') ?? PlayerSave.currentSchemaVersion;

    if (schemaVersion > PlayerSave.currentSchemaVersion) {
      throw SaveSchemaMigrationException(
        message:
            'Save schema version $schemaVersion is newer than the supported '
            'version ${PlayerSave.currentSchemaVersion}.',
      );
    }

    return PlayerSave(
      schemaVersion: schemaVersion,
      playerId: json['playerId'] as String? ?? kDefaultPlayerId,
      lastSavedAt: _readDateTime(json, 'lastSavedAt'),
      lastSyncedAt: _readDateTime(json, 'lastSyncedAt'),
      coins: _readInt(json, 'coins') ?? 0,
      experience: _readInt(json, 'experience') ?? 0,
      inventory: _readStringIntMap(json, 'inventory'),
      farmPlots: _readPlotList(json, 'farmPlots'),
      npcFriendships: _readPlotList(json, 'npcFriendships'),
      animalStates: _readPlotList(json, 'animalStates'),
    );
  }

  /// Serializes this save into a JSON compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'playerId': playerId,
      'lastSavedAt': lastSavedAt?.toIso8601String(),
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      'coins': coins,
      'experience': experience,
      'inventory': inventory,
      'farmPlots': farmPlots,
      'npcFriendships': npcFriendships,
      'animalStates': animalStates,
    };
  }

  /// Returns a copy of this save with the provided overrides.
  PlayerSave copyWith({
    int? schemaVersion,
    String? playerId,
    DateTime? lastSavedAt,
    DateTime? lastSyncedAt,
    int? coins,
    int? experience,
    Map<String, int>? inventory,
    List<Map<String, dynamic>>? farmPlots,
    List<Map<String, dynamic>>? npcFriendships,
    List<Map<String, dynamic>>? animalStates,
  }) {
    return PlayerSave(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      playerId: playerId ?? this.playerId,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      coins: coins ?? this.coins,
      experience: experience ?? this.experience,
      inventory: inventory ?? this.inventory,
      farmPlots: farmPlots ?? this.farmPlots,
      npcFriendships: npcFriendships ?? this.npcFriendships,
      animalStates: animalStates ?? this.animalStates,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerSave &&
      other.schemaVersion == schemaVersion &&
      other.playerId == playerId &&
      other.coins == coins &&
      other.experience == experience;

  @override
  int get hashCode => Object.hash(
    schemaVersion,
    playerId,
    coins,
    experience,
    farmPlots,
    npcFriendships,
    animalStates,
  );

  static int? _readInt(Map<String, dynamic> json, String key) {
    final dynamic value = json[key];
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  static DateTime? _readDateTime(Map<String, dynamic> json, String key) {
    final dynamic value = json[key];
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static Map<String, int> _readStringIntMap(
    Map<String, dynamic> json,
    String key,
  ) {
    final dynamic value = json[key];
    if (value is Map<String, dynamic>) {
      return value.map((k, v) => MapEntry(k, v is num ? v.toInt() : 0));
    }
    if (value is Map) {
      return value.map((k, v) => MapEntry('$k', v is num ? v.toInt() : 0));
    }
    return const <String, int>{};
  }

  static List<Map<String, dynamic>> _readPlotList(
    Map<String, dynamic> json,
    String key,
  ) {
    final dynamic value = json[key];
    if (value is List) {
      return value.whereType<Map<String, dynamic>>().toList();
    }
    return const <Map<String, dynamic>>[];
  }
}
