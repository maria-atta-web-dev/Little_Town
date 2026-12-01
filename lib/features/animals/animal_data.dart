import 'package:vector_math/vector_math.dart';

/// Type of animal in the game.
enum AnimalType { chicken, cow, sheep, dog, cat }

/// Whether an animal is a farm animal or a pet.
enum AnimalCategory { farm, pet }

/// Care state of an animal.
enum AnimalCareState { hungry, content, happy }

/// Production state for farm animals.
enum AnimalProductionState {
  /// Animal needs feeding before producing.
  needsFeeding,

  /// Animal is fed and will produce after the interval.
  readyToProduce,

  /// Animal has a product ready for collection.
  productReady,

  /// Animal is a pet and does not produce.
  pet,
}

/// Data definition for a single animal type.
class AnimalData {
  const AnimalData({
    required this.type,
    required this.category,
    required this.name,
    required this.homeLocation,
    required this.wanderRange,
    required this.walkSpeed,
    required this.feedItemId,
    required this.produceItemId,
    required this.produceIntervalSeconds,
    required this.hungerIntervalSeconds,
    this.baseFriendship = 0,
    this.description = '',
  });

  final AnimalType type;
  final AnimalCategory category;
  final String name;
  final Vector2 homeLocation;
  final double wanderRange;
  final double walkSpeed;
  final String feedItemId;
  final String produceItemId;
  final int produceIntervalSeconds;
  final int hungerIntervalSeconds;
  final int baseFriendship;
  final String description;

  /// Whether this animal produces collectable items.
  bool get produces =>
      produceItemId.isNotEmpty && category == AnimalCategory.farm;

  /// Whether this animal is a pet.
  bool get isPet => category == AnimalCategory.pet;
}

/// Runtime state of a single animal instance.
class AnimalState {
  AnimalState({
    required this.id,
    required this.type,
    required this.position,
    this.homeLocation,
    this.careState = AnimalCareState.content,
    this.productionState = AnimalProductionState.needsFeeding,
    this.secondsSinceFed = 0,
    this.secondsSinceProduced = 0,
    this.lastFedAt,
    this.lastProducedAt,
    this.isFollowingPlayer = false,
  });

  final String id;
  final AnimalType type;
  final Vector2 position;
  final Vector2? homeLocation;
  final AnimalCareState careState;
  final AnimalProductionState productionState;
  final int secondsSinceFed;
  final int secondsSinceProduced;
  final DateTime? lastFedAt;
  final DateTime? lastProducedAt;
  final bool isFollowingPlayer;

  AnimalState copyWith({
    String? id,
    AnimalType? type,
    Vector2? position,
    Vector2? homeLocation,
    AnimalCareState? careState,
    AnimalProductionState? productionState,
    int? secondsSinceFed,
    int? secondsSinceProduced,
    DateTime? lastFedAt,
    DateTime? lastProducedAt,
    bool? isFollowingPlayer,
  }) {
    return AnimalState(
      id: id ?? this.id,
      type: type ?? this.type,
      position: position ?? this.position,
      homeLocation: homeLocation ?? this.homeLocation,
      careState: careState ?? this.careState,
      productionState: productionState ?? this.productionState,
      secondsSinceFed: secondsSinceFed ?? this.secondsSinceFed,
      secondsSinceProduced: secondsSinceProduced ?? this.secondsSinceProduced,
      lastFedAt: lastFedAt ?? this.lastFedAt,
      lastProducedAt: lastProducedAt ?? this.lastProducedAt,
      isFollowingPlayer: isFollowingPlayer ?? this.isFollowingPlayer,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': type.index,
      'position_x': position.x,
      'position_y': position.y,
      'home_x': homeLocation?.x,
      'home_y': homeLocation?.y,
      'careState': careState.index,
      'productionState': productionState.index,
      'secondsSinceFed': secondsSinceFed,
      'secondsSinceProduced': secondsSinceProduced,
      'lastFedAt': lastFedAt?.toIso8601String(),
      'lastProducedAt': lastProducedAt?.toIso8601String(),
      'isFollowingPlayer': isFollowingPlayer ? 1 : 0,
    };
  }

  factory AnimalState.fromJson(Map<String, dynamic> json) {
    return AnimalState(
      id: json['id'] as String? ?? '',
      type: AnimalType.values[json['type'] as int? ?? 0],
      position: Vector2(
        (json['position_x'] as num? ?? 0).toDouble(),
        (json['position_y'] as num? ?? 0).toDouble(),
      ),
      homeLocation: json['home_x'] != null && json['home_y'] != null
          ? Vector2(
              (json['home_x'] as num).toDouble(),
              (json['home_y'] as num).toDouble(),
            )
          : null,
      careState: AnimalCareState.values[json['careState'] as int? ?? 1],
      productionState:
          AnimalProductionState.values[json['productionState'] as int? ?? 0],
      secondsSinceFed: json['secondsSinceFed'] as int? ?? 0,
      secondsSinceProduced: json['secondsSinceProduced'] as int? ?? 0,
      lastFedAt: _readDateTime(json, 'lastFedAt'),
      lastProducedAt: _readDateTime(json, 'lastProducedAt'),
      isFollowingPlayer: (json['isFollowingPlayer'] as int? ?? 0) == 1,
    );
  }

  static DateTime? _readDateTime(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

/// Registry of animal type definitions.
class AnimalRegistry {
  AnimalRegistry();

  final Map<AnimalType, AnimalData> _animalsByType = <AnimalType, AnimalData>{};

  void register(AnimalData animal) {
    _animalsByType[animal.type] = animal;
  }

  AnimalData? dataFor(AnimalType type) => _animalsByType[type];

  List<AnimalData> get allAnimals => List.unmodifiable(_animalsByType.values);

  List<AnimalData> get farmAnimals => _animalsByType.values
      .where((a) => a.category == AnimalCategory.farm)
      .toList();

  List<AnimalData> get pets => _animalsByType.values
      .where((a) => a.category == AnimalCategory.pet)
      .toList();
}

/// Creates the default animal registry with chickens, cows, sheep, dog, cat.
AnimalRegistry createDefaultAnimalRegistry() {
  final registry = AnimalRegistry();

  registry.register(
    AnimalData(
      type: AnimalType.chicken,
      category: AnimalCategory.farm,
      name: 'Chicken',
      homeLocation: Vector2(200, 550),
      wanderRange: 80.0,
      walkSpeed: 30.0,
      feedItemId: 'material_fiber',
      produceItemId: 'craft_seed_bag',
      produceIntervalSeconds: 300,
      hungerIntervalSeconds: 600,
      description: 'A friendly chicken that lays eggs.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.cow,
      category: AnimalCategory.farm,
      name: 'Cow',
      homeLocation: Vector2(320, 550),
      wanderRange: 100.0,
      walkSpeed: 25.0,
      feedItemId: 'material_fiber',
      produceItemId: 'food_apple',
      produceIntervalSeconds: 600,
      hungerIntervalSeconds: 900,
      description: 'A gentle cow that produces milk.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.sheep,
      category: AnimalCategory.farm,
      name: 'Sheep',
      homeLocation: Vector2(440, 550),
      wanderRange: 90.0,
      walkSpeed: 28.0,
      feedItemId: 'material_fiber',
      produceItemId: 'material_fiber',
      produceIntervalSeconds: 900,
      hungerIntervalSeconds: 1200,
      description: 'A woolly sheep that produces fiber.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.dog,
      category: AnimalCategory.pet,
      name: 'Buddy',
      homeLocation: Vector2(280, 480),
      wanderRange: 60.0,
      walkSpeed: 40.0,
      feedItemId: 'food_bread',
      produceItemId: '',
      produceIntervalSeconds: 0,
      hungerIntervalSeconds: 1800,
      baseFriendship: 10,
      description: 'A loyal dog that follows the player.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.cat,
      category: AnimalCategory.pet,
      name: 'Miso',
      homeLocation: Vector2(360, 480),
      wanderRange: 50.0,
      walkSpeed: 35.0,
      feedItemId: 'food_bread',
      produceItemId: '',
      produceIntervalSeconds: 0,
      hungerIntervalSeconds: 1800,
      baseFriendship: 5,
      description: 'A curious cat that likes to nap in the sun.',
    ),
  );

  return registry;
}
