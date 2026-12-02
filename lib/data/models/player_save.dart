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
    this.energy = 100,
    this.inventory = const <String, int>{},
    this.farmPlots = const <Map<String, dynamic>>[],
    this.npcFriendships = const <Map<String, dynamic>>[],
    this.animalStates = const <Map<String, dynamic>>[],
    this.questStates = const <Map<String, dynamic>>[],
    this.recipeStates = const <Map<String, dynamic>>[],
    this.cookingRecipeStates = const <Map<String, dynamic>>[],
    this.fishingProgress = const <Map<String, dynamic>>[],
    this.weatherState = const <String, dynamic>{},
    this.seasonState = const <String, dynamic>{},
    this.playerPosition = const <String, dynamic>{},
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

  /// Current player energy level.
  final int energy;

  /// Simple inventory state: item id -> quantity.
  final Map<String, int> inventory;

  /// Farm plot states serialized as JSON list.
  final List<Map<String, dynamic>> farmPlots;

  /// NPC friendship states serialized as JSON list.
  final List<Map<String, dynamic>> npcFriendships;

  /// Animal states serialized as JSON list.
  final List<Map<String, dynamic>> animalStates;

  /// Quest states serialized as JSON list.
  final List<Map<String, dynamic>> questStates;

  /// Crafting recipe states serialized as JSON list.
  final List<Map<String, dynamic>> recipeStates;

  /// Cooking recipe states serialized as JSON list.
  final List<Map<String, dynamic>> cookingRecipeStates;

  /// Fishing progress serialized as JSON list.
  final List<Map<String, dynamic>> fishingProgress;

  /// Weather state serialized as JSON map.
  final Map<String, dynamic> weatherState;

  /// Season state serialized as JSON map.
  final Map<String, dynamic> seasonState;

  /// Player world position serialized as JSON map.
  final Map<String, dynamic> playerPosition;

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
      energy: _readInt(json, 'energy') ?? 100,
      inventory: _readStringIntMap(json, 'inventory'),
      farmPlots: _readPlotList(json, 'farmPlots'),
      npcFriendships: _readPlotList(json, 'npcFriendships'),
      animalStates: _readPlotList(json, 'animalStates'),
      questStates: _readPlotList(json, 'questStates'),
      recipeStates: _readPlotList(json, 'recipeStates'),
      cookingRecipeStates: _readPlotList(json, 'cookingRecipeStates'),
      fishingProgress: _readPlotList(json, 'fishingProgress'),
      weatherState: _readStringDynamicMap(json, 'weatherState'),
      seasonState: _readStringDynamicMap(json, 'seasonState'),
      playerPosition: _readStringDynamicMap(json, 'playerPosition'),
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
      'energy': energy,
      'inventory': inventory,
      'farmPlots': farmPlots,
      'npcFriendships': npcFriendships,
      'animalStates': animalStates,
      'questStates': questStates,
      'recipeStates': recipeStates,
      'cookingRecipeStates': cookingRecipeStates,
      'fishingProgress': fishingProgress,
      'weatherState': weatherState,
      'seasonState': seasonState,
      'playerPosition': playerPosition,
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
    int? energy,
    Map<String, int>? inventory,
    List<Map<String, dynamic>>? farmPlots,
    List<Map<String, dynamic>>? npcFriendships,
    List<Map<String, dynamic>>? animalStates,
    List<Map<String, dynamic>>? questStates,
    List<Map<String, dynamic>>? recipeStates,
    List<Map<String, dynamic>>? cookingRecipeStates,
    List<Map<String, dynamic>>? fishingProgress,
    Map<String, dynamic>? weatherState,
    Map<String, dynamic>? seasonState,
    Map<String, dynamic>? playerPosition,
  }) {
    return PlayerSave(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      playerId: playerId ?? this.playerId,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      coins: coins ?? this.coins,
      experience: experience ?? this.experience,
      energy: energy ?? this.energy,
      inventory: inventory ?? this.inventory,
      farmPlots: farmPlots ?? this.farmPlots,
      npcFriendships: npcFriendships ?? this.npcFriendships,
      animalStates: animalStates ?? this.animalStates,
      questStates: questStates ?? this.questStates,
      recipeStates: recipeStates ?? this.recipeStates,
      cookingRecipeStates: cookingRecipeStates ?? this.cookingRecipeStates,
      fishingProgress: fishingProgress ?? this.fishingProgress,
      weatherState: weatherState ?? this.weatherState,
      seasonState: seasonState ?? this.seasonState,
      playerPosition: playerPosition ?? this.playerPosition,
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

  static Map<String, dynamic> _readStringDynamicMap(
    Map<String, dynamic> json,
    String key,
  ) {
    final dynamic value = json[key];
    if (value is Map<String, dynamic>) {
      return Map<String, dynamic>.from(value);
    }
    if (value is Map) {
      return value.map((k, v) => MapEntry('$k', v));
    }
    return const <String, dynamic>{};
  }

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
