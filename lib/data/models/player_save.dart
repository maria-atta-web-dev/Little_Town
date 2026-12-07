import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/features/character_customization/character_appearance.dart';

/// Versioned player save model for My Little Town: Pixel Days.
///
/// Supports schema versions 1 through [PlayerSave.currentSchemaVersion]
/// (v4 adds farm storage, bank balance, farm stage, plot/tool tiers, tutorial,
/// and hired worker persistence).
class PlayerSave {
  const PlayerSave({
    this.schemaVersion = kPlayerSaveSchemaVersion,
    this.playerId = kDefaultPlayerId,
    this.lastSavedAt,
    this.lastSyncedAt,
    this.coins = 100,
    this.experience = 0,
    this.energy = 100,
    this.hunger = 100,
    this.hygiene = 100,
    this.gameTimeDay = 1,
    this.gameTimeSeconds = 6 * 60 * 60,
    this.inventory = const <String, int>{},
    this.farmStorage = const <String, int>{},
    this.bankCoins = 0,
    this.farmStage = 1,
    this.unlockedPlotTier = 1,
    this.hoeTier = 1,
    this.wateringTier = 1,
    this.tutorialCompleted = false,
    this.seedRecoveryClaimed = false,
    this.workers = const <Map<String, dynamic>>[],
    this.farmPlots = const <Map<String, dynamic>>[],
    this.orchardTrees = const <Map<String, dynamic>>[],
    this.npcFriendships = const <Map<String, dynamic>>[],
    this.animalStates = const <Map<String, dynamic>>[],
    this.feedingStationCharges = const <String, int>{},
    this.questStates = const <Map<String, dynamic>>[],
    this.recipeStates = const <Map<String, dynamic>>[],
    this.cookingRecipeStates = const <Map<String, dynamic>>[],
    this.fishingProgress = const <Map<String, dynamic>>[],
    this.weatherState = const <String, dynamic>{},
    this.seasonState = const <String, dynamic>{},
    this.playerPosition = const <String, dynamic>{},
    this.characterAppearance,
  });

  /// Current schema version implemented by this build.
  static const int currentSchemaVersion = kPlayerSaveSchemaVersion;

  final int schemaVersion;
  final String playerId;
  final DateTime? lastSavedAt;
  final DateTime? lastSyncedAt;
  final int coins;
  final int experience;
  final int energy;
  final int hunger;
  final int hygiene;
  final int gameTimeDay;
  final int gameTimeSeconds;
  final Map<String, int> inventory;
  final Map<String, int> farmStorage;
  final int bankCoins;
  final int farmStage;
  final int unlockedPlotTier;
  final int hoeTier;
  final int wateringTier;
  final bool tutorialCompleted;
  final bool seedRecoveryClaimed;
  final List<Map<String, dynamic>> workers;
  final List<Map<String, dynamic>> farmPlots;
  final List<Map<String, dynamic>> orchardTrees;
  final List<Map<String, dynamic>> npcFriendships;
  final List<Map<String, dynamic>> animalStates;
  final Map<String, int> feedingStationCharges;
  final List<Map<String, dynamic>> questStates;
  final List<Map<String, dynamic>> recipeStates;
  final List<Map<String, dynamic>> cookingRecipeStates;
  final List<Map<String, dynamic>> fishingProgress;
  final Map<String, dynamic> weatherState;
  final Map<String, dynamic> seasonState;
  final Map<String, dynamic> playerPosition;
  final CharacterAppearance? characterAppearance;

  /// Creates a fresh save for a newly created player.
  factory PlayerSave.initial(String playerId) {
    return PlayerSave(playerId: playerId, coins: 0);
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

    final dynamic rawAppearance = json['characterAppearance'];
    CharacterAppearance? appearance;
    if (rawAppearance is Map) {
      appearance = CharacterAppearance.fromJson(
        Map<String, dynamic>.from(rawAppearance),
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
      hunger: (_readInt(json, 'hunger') ?? 100).clamp(0, 100),
      hygiene: (_readInt(json, 'hygiene') ?? 100).clamp(0, 100),
      gameTimeDay: _readInt(json, 'gameTimeDay') ?? 1,
      gameTimeSeconds: _readInt(json, 'gameTimeSeconds') ?? 6 * 60 * 60,
      inventory: _readStringIntMap(json, 'inventory'),
      farmStorage: _readStringIntMap(json, 'farmStorage'),
      bankCoins: _readInt(json, 'bankCoins') ?? 0,
      farmStage: (_readInt(json, 'farmStage') ?? 1).clamp(1, 4),
      unlockedPlotTier: (_readInt(json, 'unlockedPlotTier') ?? 1).clamp(1, 3),
      hoeTier: (_readInt(json, 'hoeTier') ?? 1).clamp(1, 3),
      wateringTier: (_readInt(json, 'wateringTier') ?? 1).clamp(1, 3),
      tutorialCompleted: json['tutorialCompleted'] as bool? ?? false,
      seedRecoveryClaimed: json['seedRecoveryClaimed'] as bool? ?? false,
      workers: _readPlotList(json, 'workers'),
      farmPlots: _readPlotList(json, 'farmPlots'),
      orchardTrees: _readPlotList(json, 'orchardTrees'),
      npcFriendships: _readPlotList(json, 'npcFriendships'),
      animalStates: _readPlotList(json, 'animalStates'),
      feedingStationCharges: _readStringIntMap(json, 'feedingStationCharges'),
      questStates: _readPlotList(json, 'questStates'),
      recipeStates: _readPlotList(json, 'recipeStates'),
      cookingRecipeStates: _readPlotList(json, 'cookingRecipeStates'),
      fishingProgress: _readPlotList(json, 'fishingProgress'),
      weatherState: _readStringDynamicMap(json, 'weatherState'),
      seasonState: _readStringDynamicMap(json, 'seasonState'),
      playerPosition: _readStringDynamicMap(json, 'playerPosition'),
      characterAppearance: appearance,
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
      'hunger': hunger,
      'hygiene': hygiene,
      'gameTimeDay': gameTimeDay,
      'gameTimeSeconds': gameTimeSeconds,
      'inventory': inventory,
      'farmStorage': farmStorage,
      'bankCoins': bankCoins,
      'farmStage': farmStage,
      'unlockedPlotTier': unlockedPlotTier,
      'hoeTier': hoeTier,
      'wateringTier': wateringTier,
      'tutorialCompleted': tutorialCompleted,
      if (seedRecoveryClaimed) 'seedRecoveryClaimed': seedRecoveryClaimed,
      'workers': workers,
      'farmPlots': farmPlots,
      'orchardTrees': orchardTrees,
      'npcFriendships': npcFriendships,
      'animalStates': animalStates,
      if (feedingStationCharges.isNotEmpty)
        'feedingStationCharges': feedingStationCharges,
      'questStates': questStates,
      'recipeStates': recipeStates,
      'cookingRecipeStates': cookingRecipeStates,
      'fishingProgress': fishingProgress,
      'weatherState': weatherState,
      'seasonState': seasonState,
      'playerPosition': playerPosition,
      if (characterAppearance != null)
        'characterAppearance': characterAppearance!.toJson(),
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
    int? hunger,
    int? hygiene,
    int? gameTimeDay,
    int? gameTimeSeconds,
    Map<String, int>? inventory,
    Map<String, int>? farmStorage,
    int? bankCoins,
    int? farmStage,
    int? unlockedPlotTier,
    int? hoeTier,
    int? wateringTier,
    bool? tutorialCompleted,
    bool? seedRecoveryClaimed,
    List<Map<String, dynamic>>? workers,
    List<Map<String, dynamic>>? farmPlots,
    List<Map<String, dynamic>>? orchardTrees,
    List<Map<String, dynamic>>? npcFriendships,
    List<Map<String, dynamic>>? animalStates,
    Map<String, int>? feedingStationCharges,
    List<Map<String, dynamic>>? questStates,
    List<Map<String, dynamic>>? recipeStates,
    List<Map<String, dynamic>>? cookingRecipeStates,
    List<Map<String, dynamic>>? fishingProgress,
    Map<String, dynamic>? weatherState,
    Map<String, dynamic>? seasonState,
    Map<String, dynamic>? playerPosition,
    CharacterAppearance? characterAppearance,
  }) {
    return PlayerSave(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      playerId: playerId ?? this.playerId,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      coins: coins ?? this.coins,
      experience: experience ?? this.experience,
      energy: energy ?? this.energy,
      hunger: hunger ?? this.hunger,
      hygiene: hygiene ?? this.hygiene,
      gameTimeDay: gameTimeDay ?? this.gameTimeDay,
      gameTimeSeconds: gameTimeSeconds ?? this.gameTimeSeconds,
      inventory: inventory ?? this.inventory,
      farmStorage: farmStorage ?? this.farmStorage,
      bankCoins: bankCoins ?? this.bankCoins,
      farmStage: farmStage ?? this.farmStage,
      unlockedPlotTier: unlockedPlotTier ?? this.unlockedPlotTier,
      hoeTier: hoeTier ?? this.hoeTier,
      wateringTier: wateringTier ?? this.wateringTier,
      tutorialCompleted: tutorialCompleted ?? this.tutorialCompleted,
      seedRecoveryClaimed: seedRecoveryClaimed ?? this.seedRecoveryClaimed,
      workers: workers ?? this.workers,
      farmPlots: farmPlots ?? this.farmPlots,
      orchardTrees: orchardTrees ?? this.orchardTrees,
      npcFriendships: npcFriendships ?? this.npcFriendships,
      animalStates: animalStates ?? this.animalStates,
      feedingStationCharges:
          feedingStationCharges ?? this.feedingStationCharges,
      questStates: questStates ?? this.questStates,
      recipeStates: recipeStates ?? this.recipeStates,
      cookingRecipeStates: cookingRecipeStates ?? this.cookingRecipeStates,
      fishingProgress: fishingProgress ?? this.fishingProgress,
      weatherState: weatherState ?? this.weatherState,
      seasonState: seasonState ?? this.seasonState,
      playerPosition: playerPosition ?? this.playerPosition,
      characterAppearance: characterAppearance ?? this.characterAppearance,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerSave &&
      other.schemaVersion == schemaVersion &&
      other.playerId == playerId &&
      other.coins == coins &&
      other.experience == experience &&
      other.characterAppearance == characterAppearance;

  @override
  int get hashCode => Object.hash(
    schemaVersion,
    playerId,
    coins,
    experience,
    farmPlots,
    npcFriendships,
    animalStates,
    characterAppearance,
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
      return value
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }
    return const <Map<String, dynamic>>[];
  }
}
