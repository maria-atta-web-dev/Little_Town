import 'dart:ui' as ui;

import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:vector_math/vector_math.dart';

import 'animal_component.dart';
import 'animal_data.dart';
import 'enclosure.dart';

/// Result of feeding an animal or enclosure feeding station.
class FeedResult {
  const FeedResult({
    required this.success,
    required this.message,
    required this.producedItemId,
  });

  final bool success;
  final String message;
  final String? producedItemId;
}

/// Result of collecting an animal product.
class CollectResult {
  const CollectResult({
    required this.success,
    required this.itemId,
    required this.quantity,
    required this.message,
  });

  final bool success;
  final String itemId;
  final int quantity;
  final String message;
}

/// Contract of the animals feature module.
abstract class AnimalsFeature {
  AnimalRegistry get registry;
  AnimalEnclosureRegistry get enclosures;
  List<AnimalComponent> get components;
  AnimalComponent? componentFor(String id);
  AnimalState? stateFor(String id);
  AnimalData? dataFor(AnimalType type);
  List<AnimalComponent> get farmAnimals;
  List<AnimalComponent> get pets;

  void spawnAnimal({
    required String id,
    required AnimalType type,
    required Vector2 position,
  });

  void spawnDefaultAnimals();
  void despawnAnimal(String id);
  void updateCare(double dt);
  void updateWandering(double dt);
  FeedResult feedAnimal(String id, String feedItemId);
  CollectResult collectProduct(String id);
  void togglePetFollow(String id, Vector2 playerPosition);
  List<Map<String, dynamic>> animalStatesToJson();
  void animalStatesFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [AnimalsFeature].
class AnimalsFeatureImpl implements AnimalsFeature {
  AnimalsFeatureImpl({
    required this._registry,
    AnimalEnclosureRegistry? enclosures,
  }) : _enclosures = enclosures ?? AnimalEnclosureRegistry();

  final AnimalRegistry _registry;
  final AnimalEnclosureRegistry _enclosures;

  final Map<String, AnimalComponent> _components = <String, AnimalComponent>{};
  final Map<String, AnimalState> _states = <String, AnimalState>{};
  final Map<String, FeedingStationComponent> _feedingStations =
      <String, FeedingStationComponent>{};
  final Map<String, EnclosureGateComponent> _gates =
      <String, EnclosureGateComponent>{};
  List<ui.Rect> _solidObstacles = const <ui.Rect>[];
  double _careAccumulator = 0.0;

  @override
  AnimalRegistry get registry => _registry;

  @override
  AnimalEnclosureRegistry get enclosures => _enclosures;

  @override
  List<AnimalComponent> get components => List.unmodifiable(_components.values);

  List<FeedingStationComponent> get feedingStations =>
      List.unmodifiable(_feedingStations.values);

  List<EnclosureGateComponent> get gates => List.unmodifiable(_gates.values);

  FeedingStationComponent? feedingStationFor(String enclosureId) =>
      _feedingStations[enclosureId];

  EnclosureGateComponent? gateFor(String enclosureId) => _gates[enclosureId];

  /// Registers the active enclosure gates & feeding stations and updates solid
  /// obstacles used by free-roaming pets.
  void attachEnvironment({
    required List<FeedingStationComponent> feedingStations,
    required List<EnclosureGateComponent> gates,
    List<ui.Rect> solidObstacles = const <ui.Rect>[],
  }) {
    _feedingStations
      ..clear()
      ..addEntries(feedingStations.map((f) => MapEntry(f.enclosureId, f)));
    _gates
      ..clear()
      ..addEntries(gates.map((g) => MapEntry(g.enclosure.id, g)));
    _solidObstacles = solidObstacles;
  }

  void updateSolidObstacles(List<ui.Rect> solidObstacles) {
    _solidObstacles = solidObstacles;
  }

  /// Returns all solid fence, shelter, trough, and closed-gate hitboxes.
  List<ui.Rect> get enclosureSolidHitboxes {
    final result = <ui.Rect>[];
    for (final enclosure in _enclosures.all) {
      final gateOpen = _gates[enclosure.id]?.isOpen ?? false;
      result.addAll(enclosure.solidFenceSegments(gateOpen: gateOpen));
    }
    return result;
  }

  @override
  AnimalComponent? componentFor(String id) => _components[id];

  @override
  AnimalState? stateFor(String id) => _states[id];

  @override
  AnimalData? dataFor(AnimalType type) => _registry.dataFor(type);

  @override
  List<AnimalComponent> get farmAnimals => _components.values
      .where((c) => c.category == AnimalCategory.farm)
      .toList();

  @override
  List<AnimalComponent> get pets =>
      _components.values.where((c) => c.isPet).toList();

  AnimalEnclosure? _resolveEnclosure(AnimalType type, String? enclosureId) {
    if (enclosureId != null) {
      final byId = _enclosures.byId(enclosureId);
      if (byId != null) return byId;
    }
    return _enclosures.forAnimalType(type);
  }

  @override
  void spawnAnimal({
    required String id,
    required AnimalType type,
    required Vector2 position,
  }) {
    if (_components.containsKey(id)) return;
    final data = _registry.dataFor(type);
    if (data == null) return;

    final enclosure = _resolveEnclosure(type, data.enclosureId);
    final safePos = enclosure != null
        ? enclosure.clampToWalkable(position, padding: 3.0)
        : position.clone();

    final state = AnimalState(
      id: id,
      type: type,
      position: safePos.clone(),
      homeLocation: enclosure != null
          ? enclosure.clampToWalkable(data.homeLocation, padding: 3.0)
          : data.homeLocation.clone(),
      enclosureId: enclosure?.id,
    );

    final comp = AnimalComponent(
      animalData: data,
      state: state,
      enclosure: enclosure,
    )..position.setValues(safePos.x, safePos.y);

    _components[id] = comp;
    _states[id] = state;
  }

  @override
  void spawnDefaultAnimals() {
    spawnAnimal(
      id: 'animal_chicken_1',
      type: AnimalType.chicken,
      position: Vector2(414, 480),
    );
    spawnAnimal(
      id: 'animal_chicken_2',
      type: AnimalType.chicken,
      position: Vector2(456, 492),
    );
    spawnAnimal(
      id: 'animal_rooster_1',
      type: AnimalType.rooster,
      position: Vector2(464, 464),
    );
    spawnAnimal(
      id: 'animal_chick_1',
      type: AnimalType.chick,
      position: Vector2(422, 468),
    );
    spawnAnimal(
      id: 'animal_sheep_1',
      type: AnimalType.sheep,
      position: Vector2(428, 608),
    );
    spawnAnimal(
      id: 'animal_cow_1',
      type: AnimalType.cow,
      position: Vector2(448, 748),
    );
    spawnAnimal(
      id: 'animal_goat_1',
      type: AnimalType.goat,
      position: Vector2(256, 744),
    );
    spawnAnimal(
      id: 'animal_duck_1',
      type: AnimalType.duck,
      position: Vector2(432, 854),
    );
    spawnAnimal(
      id: 'animal_rabbit_1',
      type: AnimalType.rabbit,
      position: Vector2(256, 862),
    );
    spawnAnimal(
      id: 'animal_dog_1',
      type: AnimalType.dog,
      position: Vector2(205, 305),
    );
    spawnAnimal(
      id: 'animal_cat_1',
      type: AnimalType.cat,
      position: Vector2(305, 305),
    );
  }

  /// Ensures newly added animal species are spawned when loading older saves.
  void ensureMissingSpeciesPopulated() {
    final starterSpecs = <({String id, AnimalType type, Vector2 pos})>[
      (
        id: 'animal_rooster_1',
        type: AnimalType.rooster,
        pos: Vector2(464, 464),
      ),
      (id: 'animal_chick_1', type: AnimalType.chick, pos: Vector2(422, 468)),
      (id: 'animal_goat_1', type: AnimalType.goat, pos: Vector2(256, 744)),
      (id: 'animal_duck_1', type: AnimalType.duck, pos: Vector2(432, 854)),
      (id: 'animal_rabbit_1', type: AnimalType.rabbit, pos: Vector2(256, 862)),
    ];
    for (final spec in starterSpecs) {
      final hasType = _components.values.any((c) => c.type == spec.type);
      if (!hasType && !_components.containsKey(spec.id)) {
        spawnAnimal(id: spec.id, type: spec.type, position: spec.pos);
      }
    }
  }

  @override
  void despawnAnimal(String id) {
    _components.remove(id);
    _states.remove(id);
  }

  @override
  void updateCare(double dt) {
    _careAccumulator += dt;
    if (_careAccumulator < 1.0) {
      return;
    }
    final wholeSeconds = _careAccumulator.floor();
    _careAccumulator -= wholeSeconds;

    for (final entry in _states.entries) {
      final state = entry.value;
      final data = _registry.dataFor(state.type);
      if (data == null) continue;

      var newSecondsFed = state.secondsSinceFed + wholeSeconds;
      var careState = state.careState;
      var productionState = state.productionState;
      var newSecondsProduced = state.secondsSinceProduced;

      if (newSecondsFed >= data.hungerIntervalSeconds) {
        careState = AnimalCareState.hungry;
        if (productionState == AnimalProductionState.readyToProduce) {
          productionState = AnimalProductionState.needsFeeding;
          newSecondsProduced = 0;
        }
      } else if (careState == AnimalCareState.happy &&
          newSecondsFed >= data.hungerIntervalSeconds ~/ 2) {
        careState = AnimalCareState.content;
      }

      var lastFedAt = state.lastFedAt;
      if (state.enclosureId != null &&
          (careState == AnimalCareState.hungry ||
              productionState == AnimalProductionState.needsFeeding)) {
        final station = _feedingStations[state.enclosureId];
        if (station != null && station.hasFood) {
          station.foodCharges--;
          newSecondsFed = 0;
          lastFedAt = DateTime.now();
          careState = AnimalCareState.happy;
          if (data.produces &&
              productionState != AnimalProductionState.productReady) {
            productionState = AnimalProductionState.readyToProduce;
          }
          _components[entry.key]?.sendToEat();
        }
      }

      if (data.produces &&
          productionState == AnimalProductionState.readyToProduce &&
          careState != AnimalCareState.hungry) {
        newSecondsProduced += wholeSeconds;
        if (newSecondsProduced >= data.produceIntervalSeconds) {
          productionState = AnimalProductionState.productReady;
          newSecondsProduced = 0;
        }
      }

      final updated = state.copyWith(
        careState: careState,
        productionState: productionState,
        secondsSinceFed: newSecondsFed,
        secondsSinceProduced: newSecondsProduced,
        lastFedAt: lastFedAt,
      );
      _states[entry.key] = updated;
      _components[entry.key]?.state = updated;
    }
  }

  @override
  void updateWandering(double dt) {
    final allComps = _components.values.toList(growable: false);
    for (final comp in allComps) {
      final state = _states[comp.id];
      if (state == null) continue;
      final home = state.homeLocation ?? comp.position;
      final sameEnclosurePeers = comp.enclosure != null
          ? allComps
                .where((c) => c.enclosure?.id == comp.enclosure?.id)
                .toList(growable: false)
          : const <AnimalComponent>[];
      comp.updateWander(
        dt,
        home,
        peers: sameEnclosurePeers,
        solidObstacles: _solidObstacles,
      );
    }
  }

  /// Updates proximity reactions for every animal relative to the player.
  void updatePlayerProximity(Vector2 playerPosition) {
    for (final comp in _components.values) {
      comp.updatePlayerProximity(playerPosition);
    }
  }

  static const Map<AnimalType, List<String>> _compatibleFeeds = {
    AnimalType.chicken: [
      'feed_poultry',
      'animal_feed',
      'seed_turnip',
      'seed_carrot',
      'seed_tomato',
      'seed_potato',
      'seed_strawberry',
    ],
    AnimalType.rooster: [
      'feed_poultry',
      'animal_feed',
      'seed_turnip',
      'seed_carrot',
      'seed_tomato',
    ],
    AnimalType.chick: [
      'feed_poultry',
      'animal_feed',
      'seed_turnip',
      'seed_carrot',
    ],
    AnimalType.cow: [
      'feed_cattle',
      'feed_hay',
      'material_fiber',
      'animal_feed',
    ],
    AnimalType.sheep: ['feed_hay', 'material_fiber', 'animal_feed'],
    AnimalType.goat: ['feed_goat', 'feed_hay', 'material_fiber', 'animal_feed'],
    AnimalType.duck: [
      'feed_duck',
      'feed_poultry',
      'animal_feed',
      'seed_turnip',
      'seed_carrot',
    ],
    AnimalType.rabbit: [
      'feed_rabbit',
      'carrot',
      'turnip',
      'tomato',
      'animal_feed',
    ],
    AnimalType.dog: [
      'food_bread',
      'fresh_fish_meal',
      'meal_cheese_toast',
      'meal_fish_platter',
    ],
    AnimalType.cat: [
      'food_bread',
      'fresh_fish_meal',
      'meal_cheese_toast',
      'meal_fish_platter',
      'fish_minnow',
      'fish_carp',
      'fish_sunfish',
      'fish_trout',
      'fish_bass',
      'fish_catfish',
      'animal_product_milk',
    ],
  };

  /// Returns the compatible feed item IDs for [type].
  List<String> compatibleFeedsFor(AnimalType type) =>
      List.unmodifiable(_compatibleFeeds[type] ?? const <String>[]);

  /// Returns whether [feedItemId] is a valid food for [type].
  bool acceptsFeedFor(AnimalType type, String feedItemId) {
    final data = _registry.dataFor(type);
    if (data == null) return false;
    return _acceptsFeed(data, feedItemId);
  }

  bool _acceptsFeed(AnimalData data, String feedItemId) {
    if (feedItemId == data.feedItemId) return true;
    final list = _compatibleFeeds[data.type];
    return list != null && list.contains(feedItemId);
  }

  /// Adds feed to an enclosure's feeding station and triggers eating.
  FeedResult feedEnclosure(String enclosureId, String feedItemId) {
    final enclosure = _enclosures.byId(enclosureId);
    final station = _feedingStations[enclosureId];
    if (enclosure == null || station == null) {
      return const FeedResult(
        success: false,
        message: 'Feeding station not found.',
        producedItemId: null,
      );
    }
    final data = _registry.dataFor(enclosure.animalType);
    if (data == null || !_acceptsFeed(data, feedItemId)) {
      return const FeedResult(
        success: false,
        message: 'That feed cannot be placed here.',
        producedItemId: null,
      );
    }

    station.foodCharges += 2;
    for (final entry in _states.entries) {
      final state = entry.value;
      final animalData = _registry.dataFor(state.type);
      if (state.enclosureId == enclosureId &&
          station.hasFood &&
          (state.careState == AnimalCareState.hungry ||
              (animalData != null &&
                  animalData.produces &&
                  state.productionState ==
                      AnimalProductionState.needsFeeding))) {
        station.foodCharges--;
        final canProduce = animalData?.produces ?? false;
        final updated = state.copyWith(
          careState: AnimalCareState.happy,
          productionState: canProduce
              ? (state.productionState == AnimalProductionState.productReady
                    ? AnimalProductionState.productReady
                    : AnimalProductionState.readyToProduce)
              : state.productionState,
          secondsSinceFed: 0,
          lastFedAt: DateTime.now(),
        );
        _states[entry.key] = updated;
        _components[entry.key]?.state = updated;
        _components[entry.key]?.sendToEat();
      }
    }

    return FeedResult(
      success: true,
      message: 'Added feed to ${enclosure.name}!',
      producedItemId: null,
    );
  }

  @override
  FeedResult feedAnimal(
    String id,
    String feedItemId, {
    Vector2? walkToFoodSpot,
    ui.VoidCallback? onArrivedAtFood,
  }) {
    final state = _states[id];
    if (state == null) {
      return const FeedResult(
        success: false,
        message: 'No such animal.',
        producedItemId: null,
      );
    }

    final data = _registry.dataFor(state.type);
    if (data == null) {
      return const FeedResult(
        success: false,
        message: 'Unknown animal type.',
        producedItemId: null,
      );
    }

    if (!_acceptsFeed(data, feedItemId)) {
      return FeedResult(
        success: false,
        message: '${data.name} does not eat that.',
        producedItemId: null,
      );
    }

    final newState = state.copyWith(
      careState: AnimalCareState.happy,
      productionState: data.produces
          ? (state.productionState == AnimalProductionState.productReady
                ? AnimalProductionState.productReady
                : AnimalProductionState.readyToProduce)
          : AnimalProductionState.pet,
      secondsSinceFed: 0,
      lastFedAt: DateTime.now(),
    );
    _states[id] = newState;
    final comp = _components[id];
    if (comp != null) {
      comp.state = newState;
      if (walkToFoodSpot != null) {
        comp.walkToFoodAndEat(walkToFoodSpot, onArrived: onArrivedAtFood);
      } else {
        comp.triggerEating();
      }
    }

    return FeedResult(
      success: true,
      message: walkToFoodSpot != null
          ? '${data.name} walks over to eat!'
          : '${data.name} is happily eating!',
      producedItemId: null,
    );
  }

  @override
  CollectResult collectProduct(String id) {
    final state = _states[id];
    if (state == null) {
      return const CollectResult(
        success: false,
        itemId: '',
        quantity: 0,
        message: 'No such animal.',
      );
    }

    final data = _registry.dataFor(state.type);
    if (data == null) {
      return const CollectResult(
        success: false,
        itemId: '',
        quantity: 0,
        message: 'Unknown animal type.',
      );
    }

    if (!data.produces) {
      return CollectResult(
        success: false,
        itemId: '',
        quantity: 0,
        message: '${data.name} is a pet and does not produce items.',
      );
    }

    if (state.productionState != AnimalProductionState.productReady) {
      return CollectResult(
        success: false,
        itemId: '',
        quantity: 0,
        message: '${data.name} needs feeding or more time first.',
      );
    }

    final newState = state.copyWith(
      productionState: AnimalProductionState.needsFeeding,
      secondsSinceProduced: 0,
      lastProducedAt: DateTime.now(),
    );
    _states[id] = newState;
    final comp = _components[id];
    if (comp != null) {
      comp.state = newState;
      comp.triggerHappyReaction();
    }

    final label = _productLabel(data.produceItemId);
    return CollectResult(
      success: true,
      itemId: data.produceItemId,
      quantity: 1,
      message: 'You collected a $label!',
    );
  }

  static String _productLabel(String itemId) {
    return switch (itemId) {
      'animal_product_egg' => 'Fresh Egg',
      'animal_product_duck_egg' => 'Duck Egg',
      'animal_product_milk' => 'Fresh Milk',
      'animal_product_goat_milk' => 'Goat Milk',
      'animal_product_wool' => 'Raw Wool',
      'animal_product_rabbit_wool' => 'Angora Wool',
      _ => itemId,
    };
  }

  @override
  void togglePetFollow(String id, Vector2 playerPosition) {
    final comp = _components[id];
    if (comp == null || !comp.isPet) return;

    final state = _states[id];
    if (state == null) return;

    if (state.isFollowingPlayer) {
      comp.setFollowTarget(null);
      _states[id] = state.copyWith(isFollowingPlayer: false);
    } else {
      comp.setFollowTarget(playerPosition);
      comp.triggerHappyReaction();
      _states[id] = state.copyWith(isFollowingPlayer: true);
    }
  }

  /// Exports non-zero feeding trough charges per enclosure for save persistence.
  Map<String, int> feedingStationChargesToJson() {
    final result = <String, int>{};
    for (final entry in _feedingStations.entries) {
      if (entry.value.foodCharges > 0) {
        result[entry.key] = entry.value.foodCharges;
      }
    }
    return result;
  }

  /// Restores persisted feeding trough charges onto active enclosure stations.
  void feedingStationChargesFromJson(Map<String, int> charges) {
    for (final station in _feedingStations.values) {
      station.foodCharges = 0;
    }
    for (final entry in charges.entries) {
      final station = _feedingStations[entry.key];
      if (station != null && entry.value > 0) {
        station.foodCharges = entry.value.clamp(0, 6);
      }
    }
  }

  @override
  List<Map<String, dynamic>> animalStatesToJson() {
    for (final comp in _components.values) {
      final current = _states[comp.id];
      if (current != null) {
        _states[comp.id] = current.copyWith(position: comp.position.clone());
      }
    }
    return _states.values.map((s) => s.toJson()).toList();
  }

  bool _isInsideAnyEnclosure(Vector2 pos) {
    final offset = ui.Offset(pos.x, pos.y);
    for (final enc in _enclosures.all) {
      if (enc.bounds.inflate(8.0).contains(offset)) {
        return true;
      }
    }
    return false;
  }

  @override
  void animalStatesFromJson(List<Map<String, dynamic>> json) {
    if (json.isEmpty) return;
    _states.clear();
    for (final comp in _components.values) {
      comp.removeFromParent();
    }
    _components.clear();
    for (final entry in json) {
      try {
        final parsed = AnimalState.fromJson(entry);
        final data =
            _registry.dataFor(parsed.type) ??
            createDefaultAnimalRegistry().dataFor(parsed.type);
        if (data == null) continue;

        final enclosure = _resolveEnclosure(
          parsed.type,
          parsed.enclosureId ?? data.enclosureId,
        );
        final pad = switch (parsed.type) {
          AnimalType.cow => 8.0,
          AnimalType.sheep => 6.0,
          AnimalType.chicken => 4.0,
          _ => 3.0,
        };
        var safePos = enclosure != null
            ? enclosure.clampToWalkable(parsed.position, padding: pad)
            : parsed.position;
        if (enclosure == null && _isInsideAnyEnclosure(safePos)) {
          safePos = data.homeLocation.clone();
        }
        final safeHome = enclosure != null
            ? enclosure.clampToWalkable(
                parsed.homeLocation ?? data.homeLocation,
                padding: pad,
              )
            : (parsed.homeLocation ?? data.homeLocation);

        final state = parsed.copyWith(
          position: safePos,
          homeLocation: safeHome,
          enclosureId: enclosure?.id,
        );
        _states[state.id] = state;
        final comp = AnimalComponent(
          animalData: data,
          state: state,
          enclosure: enclosure,
        )..position.setValues(safePos.x, safePos.y);
        _components[state.id] = comp;
      } on AppException {
        // Skip malformed entries safely.
      }
    }
  }
}
