import 'package:vector_math/vector_math.dart';

/// Type of animal in the game.
enum AnimalType {
  chicken,
  cow,
  sheep,
  dog,
  cat,
  rooster,
  chick,
  goat,
  duck,
  rabbit,
}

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
    this.enclosureId,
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
  final String? enclosureId;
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
    this.enclosureId,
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
  final String? enclosureId;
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
    String? enclosureId,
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
      enclosureId: enclosureId ?? this.enclosureId,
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
      if (enclosureId != null) 'enclosureId': enclosureId,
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
    final typeIdx = (json['type'] as int? ?? 0).clamp(
      0,
      AnimalType.values.length - 1,
    );
    final careIdx = (json['careState'] as int? ?? 1).clamp(
      0,
      AnimalCareState.values.length - 1,
    );
    final prodIdx = (json['productionState'] as int? ?? 0).clamp(
      0,
      AnimalProductionState.values.length - 1,
    );
    return AnimalState(
      id: json['id'] as String? ?? '',
      type: AnimalType.values[typeIdx],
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
      enclosureId: json['enclosureId'] as String?,
      careState: AnimalCareState.values[careIdx],
      productionState: AnimalProductionState.values[prodIdx],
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
      name: 'Hen',
      enclosureId: 'enclosure_chicken',
      homeLocation: Vector2(436, 466),
      wanderRange: 44.0,
      walkSpeed: 26.0,
      feedItemId: 'material_fiber',
      produceItemId: 'animal_product_egg',
      produceIntervalSeconds: 600,
      hungerIntervalSeconds: 2400,
      description: 'A friendly hen that lays fresh eggs when fed.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.rooster,
      category: AnimalCategory.farm,
      name: 'Rooster',
      enclosureId: 'enclosure_chicken',
      homeLocation: Vector2(462, 472),
      wanderRange: 44.0,
      walkSpeed: 28.0,
      feedItemId: 'material_fiber',
      produceItemId: '',
      produceIntervalSeconds: 0,
      hungerIntervalSeconds: 2400,
      description: 'A proud rooster that watches over the poultry yard.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.chick,
      category: AnimalCategory.farm,
      name: 'Chick',
      enclosureId: 'enclosure_chicken',
      homeLocation: Vector2(416, 474),
      wanderRange: 38.0,
      walkSpeed: 30.0,
      feedItemId: 'material_fiber',
      produceItemId: '',
      produceIntervalSeconds: 0,
      hungerIntervalSeconds: 2400,
      description: 'A cheerful fluffy chick hopping near the coop.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.cow,
      category: AnimalCategory.farm,
      name: 'Cow',
      enclosureId: 'enclosure_cow',
      homeLocation: Vector2(448, 724),
      wanderRange: 54.0,
      walkSpeed: 16.0,
      feedItemId: 'material_fiber',
      produceItemId: 'animal_product_milk',
      produceIntervalSeconds: 900,
      hungerIntervalSeconds: 3000,
      description: 'A gentle dairy cow that gives fresh milk when fed.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.sheep,
      category: AnimalCategory.farm,
      name: 'Sheep',
      enclosureId: 'enclosure_sheep',
      homeLocation: Vector2(436, 594),
      wanderRange: 44.0,
      walkSpeed: 20.0,
      feedItemId: 'material_fiber',
      produceItemId: 'animal_product_wool',
      produceIntervalSeconds: 1080,
      hungerIntervalSeconds: 3600,
      description: 'A fluffy sheep that grows soft wool when fed.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.goat,
      category: AnimalCategory.farm,
      name: 'Goat',
      enclosureId: 'enclosure_goat',
      homeLocation: Vector2(256, 744),
      wanderRange: 42.0,
      walkSpeed: 22.0,
      feedItemId: 'material_fiber',
      produceItemId: 'animal_product_goat_milk',
      produceIntervalSeconds: 720,
      hungerIntervalSeconds: 3000,
      description: 'A playful goat that produces rich goat milk when fed.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.duck,
      category: AnimalCategory.farm,
      name: 'Duck',
      enclosureId: 'enclosure_duck',
      homeLocation: Vector2(432, 854),
      wanderRange: 44.0,
      walkSpeed: 24.0,
      feedItemId: 'material_fiber',
      produceItemId: 'animal_product_duck_egg',
      produceIntervalSeconds: 600,
      hungerIntervalSeconds: 2400,
      description: 'A happy duck that lays duck eggs beside its pond.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.rabbit,
      category: AnimalCategory.farm,
      name: 'Rabbit',
      enclosureId: 'enclosure_rabbit',
      homeLocation: Vector2(256, 862),
      wanderRange: 40.0,
      walkSpeed: 30.0,
      feedItemId: 'material_fiber',
      produceItemId: 'animal_product_rabbit_wool',
      produceIntervalSeconds: 660,
      hungerIntervalSeconds: 2600,
      description: 'A gentle angora rabbit that sheds silky wool when fed.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.dog,
      category: AnimalCategory.pet,
      name: 'Buddy',
      homeLocation: Vector2(205, 305),
      wanderRange: 42.0,
      walkSpeed: 38.0,
      feedItemId: 'food_bread',
      produceItemId: '',
      produceIntervalSeconds: 0,
      hungerIntervalSeconds: 3600,
      baseFriendship: 10,
      description: 'A loyal farm dog that loves company.',
    ),
  );
  registry.register(
    AnimalData(
      type: AnimalType.cat,
      category: AnimalCategory.pet,
      name: 'Miso',
      homeLocation: Vector2(305, 305),
      wanderRange: 38.0,
      walkSpeed: 32.0,
      feedItemId: 'food_bread',
      produceItemId: '',
      produceIntervalSeconds: 0,
      hungerIntervalSeconds: 3600,
      baseFriendship: 5,
      description: 'A cozy cat that enjoys sunny naps near the farmhouse.',
    ),
  );

  return registry;
}
