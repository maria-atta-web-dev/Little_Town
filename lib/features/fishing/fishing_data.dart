library;

import 'dart:ui' as ui;

/// Type of fishing location.
enum FishingLocationType { pond, river, lake }

/// A fishing location where fish can be caught.
class FishingLocation {
  const FishingLocation({
    required this.id,
    required this.name,
    required this.type,
    required this.position,
    this.availableFishIds = const <String>[],
  });

  final String id;
  final String name;
  final FishingLocationType type;
  final ui.Offset position;
  final List<String> availableFishIds;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'type': type.index,
      'positionX': position.dx,
      'positionY': position.dy,
      'availableFishIds': availableFishIds,
    };
  }

  factory FishingLocation.fromJson(Map<String, dynamic> json) {
    return FishingLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      type: FishingLocationType.values[json['type'] as int],
      position: ui.Offset(
        json['positionX'] as double,
        json['positionY'] as double,
      ),
      availableFishIds:
          (json['availableFishIds'] as List?)?.cast<String>() ??
          const <String>[],
    );
  }
}

/// Static data definition for a fish type.
class FishData {
  const FishData({
    required this.id,
    required this.name,
    required this.rarity,
    required this.sellValue,
    required this.locationIds,
    required this.catchDifficulty,
    this.availableHours = const <int>[],
    this.seasonIds = const <String>[],
    this.weatherIds = const <String>[],
  });

  final String id;
  final String name;
  final String rarity; // common, uncommon, rare, legendary
  final int sellValue;
  final List<String> locationIds;
  final double catchDifficulty; // 0.0 (easy) to 1.0 (hard)
  final List<int>
  availableHours; // hours of day when available (empty = always)
  final List<String> seasonIds; // seasons when available (empty = always)
  final List<String>
  weatherIds; // weather types when available (empty = always)

  /// Whether this fish can be caught at the given time/conditions.
  bool isAvailableAt({
    required int hourOfDay,
    required String seasonId,
    required String weatherId,
  }) {
    if (availableHours.isNotEmpty && !availableHours.contains(hourOfDay)) {
      return false;
    }
    if (seasonIds.isNotEmpty && !seasonIds.contains(seasonId)) {
      return false;
    }
    if (weatherIds.isNotEmpty && !weatherIds.contains(weatherId)) {
      return false;
    }
    return true;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'rarity': rarity,
      'sellValue': sellValue,
      'locationIds': locationIds,
      'catchDifficulty': catchDifficulty,
      'availableHours': availableHours,
      'seasonIds': seasonIds,
      'weatherIds': weatherIds,
    };
  }

  factory FishData.fromJson(Map<String, dynamic> json) {
    return FishData(
      id: json['id'] as String,
      name: json['name'] as String,
      rarity: json['rarity'] as String,
      sellValue: json['sellValue'] as int,
      locationIds: (json['locationIds'] as List?)?.cast<String>() ?? [],
      catchDifficulty: (json['catchDifficulty'] as num).toDouble(),
      availableHours: (json['availableHours'] as List?)?.cast<int>() ?? [],
      seasonIds: (json['seasonIds'] as List?)?.cast<String>() ?? [],
      weatherIds: (json['weatherIds'] as List?)?.cast<String>() ?? [],
    );
  }
}

/// Runtime result of a fishing attempt.
class FishCatchResult {
  const FishCatchResult({
    required this.success,
    required this.fishData,
    this.message = '',
  });

  final bool success;
  final FishData? fishData;
  final String message;
}

/// Registry of all fish types and fishing locations.
class FishingRegistry {
  FishingRegistry();

  final Map<String, FishData> _fishById = <String, FishData>{};
  final Map<String, FishingLocation> _locationsById =
      <String, FishingLocation>{};

  void registerFish(FishData fish) {
    _fishById[fish.id] = fish;
  }

  void registerLocation(FishingLocation location) {
    _locationsById[location.id] = location;
  }

  FishData? fishById(String id) => _fishById[id];

  FishingLocation? locationById(String id) => _locationsById[id];

  List<FishData> get allFish => List.unmodifiable(_fishById.values);

  List<FishingLocation> get allLocations =>
      List.unmodifiable(_locationsById.values);

  /// Returns fish available at [locationId] under current conditions.
  List<FishData> fishAvailableAt(
    String locationId, {
    required int hourOfDay,
    required String seasonId,
    required String weatherId,
  }) {
    final location = _locationsById[locationId];
    if (location == null) {
      return const <FishData>[];
    }

    return List.unmodifiable(
      location.availableFishIds
          .map((id) => _fishById[id])
          .whereType<FishData>()
          .where(
            (f) => f.isAvailableAt(
              hourOfDay: hourOfDay,
              seasonId: seasonId,
              weatherId: weatherId,
            ),
          ),
    );
  }
}

/// Creates the default fishing registry with sample fish and locations.
FishingRegistry createDefaultFishingRegistry() {
  final registry = FishingRegistry();

  // Fishing locations
  registry.registerLocation(
    FishingLocation(
      id: 'fishing_pond',
      name: 'Farm Pond',
      type: FishingLocationType.pond,
      position: const ui.Offset(560, 430),
      availableFishIds: ['fish_minnow', 'fish_carp', 'fish_sunfish'],
    ),
  );

  registry.registerLocation(
    FishingLocation(
      id: 'fishing_river',
      name: 'Town River',
      type: FishingLocationType.river,
      position: const ui.Offset(720, 200),
      availableFishIds: ['fish_trout', 'fish_bass', 'fish_catfish'],
    ),
  );

  // Fish types
  registry.registerFish(
    FishData(
      id: 'fish_minnow',
      name: 'Minnow',
      rarity: 'common',
      sellValue: 5,
      locationIds: ['fishing_pond'],
      catchDifficulty: 0.2,
      availableHours: const [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18],
    ),
  );

  registry.registerFish(
    FishData(
      id: 'fish_carp',
      name: 'Carp',
      rarity: 'common',
      sellValue: 8,
      locationIds: ['fishing_pond'],
      catchDifficulty: 0.3,
      availableHours: const [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18],
    ),
  );

  registry.registerFish(
    FishData(
      id: 'fish_sunfish',
      name: 'Sunfish',
      rarity: 'uncommon',
      sellValue: 15,
      locationIds: ['fishing_pond'],
      catchDifficulty: 0.5,
      availableHours: const [9, 10, 11, 12, 13, 14, 15, 16],
    ),
  );

  registry.registerFish(
    FishData(
      id: 'fish_trout',
      name: 'Trout',
      rarity: 'uncommon',
      sellValue: 12,
      locationIds: ['fishing_river'],
      catchDifficulty: 0.4,
      seasonIds: ['spring', 'autumn'],
    ),
  );

  registry.registerFish(
    FishData(
      id: 'fish_bass',
      name: 'Bass',
      rarity: 'rare',
      sellValue: 25,
      locationIds: ['fishing_river'],
      catchDifficulty: 0.7,
      seasonIds: ['summer'],
    ),
  );

  registry.registerFish(
    FishData(
      id: 'fish_catfish',
      name: 'Catfish',
      rarity: 'rare',
      sellValue: 30,
      locationIds: ['fishing_river'],
      catchDifficulty: 0.8,
      availableHours: const [18, 19, 20, 21, 22, 23, 0, 1, 2, 3, 4, 5],
    ),
  );

  return registry;
}
