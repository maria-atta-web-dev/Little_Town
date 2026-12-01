import 'dart:ui' as ui;

import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/core/utils/result.dart';
import 'package:vector_math/vector_math.dart';

import 'animal_component.dart';
import 'animal_data.dart';

/// Result of feeding an animal.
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
///
/// Phase 5 implements farm animals (chickens, cows, sheep) and pets (dog,
/// cat) with feeding, care states, product production, and collection,
/// integrated with the existing inventory and economy systems.
abstract class AnimalsFeature {
  /// The animal registry containing all animal type definitions.
  AnimalRegistry get registry;

  /// All active animal components in the world.
  List<AnimalComponent> get components;

  /// Returns the animal component for [id], or null if not spawned.
  AnimalComponent? componentFor(String id);

  /// Returns the animal state for [id], or null if not tracked.
  AnimalState? stateFor(String id);

  /// Returns the animal data for [type], or null if not registered.
  AnimalData? dataFor(AnimalType type);

  /// Returns all farm animals.
  List<AnimalComponent> get farmAnimals;

  /// Returns all pets.
  List<AnimalComponent> get pets;

  /// Spawns an animal of [type] at [position] with [id].
  void spawnAnimal({
    required String id,
    required AnimalType type,
    required Vector2 position,
  });

  /// Spawns the default set of farm animals and pets.
  void spawnDefaultAnimals();

  /// Removes the animal with [id].
  void despawnAnimal(String id);

  /// Updates all animal care states and production timers by [dt] seconds.
  void updateCare(double dt);

  /// Updates wandering behavior for all animals.
  void updateWandering(double dt);

  /// Feeds the animal with [id] using [feedItemId]. Returns a [FeedResult].
  FeedResult feedAnimal(String id, String feedItemId);

  /// Collects the product from the animal with [id]. Returns a
  /// [CollectResult].
  CollectResult collectProduct(String id);

  /// Makes the pet with [id] follow or stop following the player.
  void togglePetFollow(String id, Vector2 playerPosition);

  /// Serializes all animal states to JSON-compatible maps.
  List<Map<String, dynamic>> animalStatesToJson();

  /// Restores animal states from JSON-compatible maps.
  void animalStatesFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [AnimalsFeature].
class AnimalsFeatureImpl implements AnimalsFeature {
  AnimalsFeatureImpl({required AnimalRegistry registry}) : _registry = registry;

  final AnimalRegistry _registry;

  final Map<String, AnimalComponent> _components = <String, AnimalComponent>{};
  final Map<String, AnimalState> _states = <String, AnimalState>{};

  @override
  AnimalRegistry get registry => _registry;

  @override
  List<AnimalComponent> get components => List.unmodifiable(_components.values);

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

  @override
  void spawnAnimal({
    required String id,
    required AnimalType type,
    required Vector2 position,
  }) {
    if (_components.containsKey(id)) return;
    final data = _registry.dataFor(type);
    if (data == null) return;

    final home = data.homeLocation;
    final state = AnimalState(
      id: id,
      type: type,
      position: position.clone(),
      homeLocation: home.clone(),
    );

    final comp = AnimalComponent(animalData: data, state: state)
      ..position.setValues(position.x, position.y);

    _components[id] = comp;
    _states[id] = state;
  }

  @override
  void spawnDefaultAnimals() {
    // Chickens near the barn
    spawnAnimal(
      id: 'animal_chicken_1',
      type: AnimalType.chicken,
      position: Vector2(220, 560),
    );
    spawnAnimal(
      id: 'animal_chicken_2',
      type: AnimalType.chicken,
      position: Vector2(260, 560),
    );

    // Cow
    spawnAnimal(
      id: 'animal_cow_1',
      type: AnimalType.cow,
      position: Vector2(340, 560),
    );

    // Sheep
    spawnAnimal(
      id: 'animal_sheep_1',
      type: AnimalType.sheep,
      position: Vector2(460, 560),
    );

    // Dog
    spawnAnimal(
      id: 'animal_dog_1',
      type: AnimalType.dog,
      position: Vector2(300, 490),
    );

    // Cat
    spawnAnimal(
      id: 'animal_cat_1',
      type: AnimalType.cat,
      position: Vector2(380, 490),
    );
  }

  @override
  void despawnAnimal(String id) {
    _components.remove(id);
    _states.remove(id);
  }

  @override
  void updateCare(double dt) {
    final seconds = dt;
    for (final entry in _states.entries) {
      final state = entry.value;
      final data = _registry.dataFor(state.type);
      if (data == null) continue;

      final newSecondsFed = state.secondsSinceFed + seconds.toInt();
      final newSecondsProduced = state.secondsSinceProduced + seconds.toInt();

      var careState = state.careState;
      var productionState = state.productionState;

      // Hunger logic
      if (newSecondsFed >= data.hungerIntervalSeconds) {
        careState = AnimalCareState.hungry;
        if (productionState == AnimalProductionState.readyToProduce) {
          productionState = AnimalProductionState.needsFeeding;
        }
      } else {
        if (careState == AnimalCareState.hungry) {
          careState = AnimalCareState.content;
        }
      }

      // Production logic for farm animals
      if (data.produces && careState != AnimalCareState.hungry) {
        if (newSecondsProduced >= data.produceIntervalSeconds) {
          if (productionState == AnimalProductionState.needsFeeding ||
              productionState == AnimalProductionState.readyToProduce) {
            productionState = AnimalProductionState.productReady;
          }
        }
      }

      _states[entry.key] = state.copyWith(
        careState: careState,
        productionState: productionState,
        secondsSinceFed: careState == AnimalCareState.content
            ? 0
            : newSecondsFed,
        secondsSinceProduced:
            productionState == AnimalProductionState.productReady
            ? 0
            : newSecondsProduced,
      );
    }
  }

  @override
  void updateWandering(double dt) {
    for (final comp in _components.values) {
      final state = _states[comp.id];
      if (state == null) continue;
      final home = state.homeLocation ?? comp.position;
      comp.updateWander(dt, home);
    }
  }

  @override
  FeedResult feedAnimal(String id, String feedItemId) {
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

    if (feedItemId != data.feedItemId) {
      return FeedResult(
        success: false,
        message: '${data.name} does not eat that.',
        producedItemId: null,
      );
    }

    final newState = state.copyWith(
      careState: AnimalCareState.content,
      secondsSinceFed: 0,
      lastFedAt: DateTime.now(),
    );
    _states[id] = newState;

    return FeedResult(
      success: true,
      message: '${data.name} was fed and is happy.',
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
        message: '${data.name} has nothing ready to collect.',
      );
    }

    final newState = state.copyWith(
      productionState: AnimalProductionState.readyToProduce,
      secondsSinceProduced: 0,
      lastProducedAt: DateTime.now(),
    );
    _states[id] = newState;

    return CollectResult(
      success: true,
      itemId: data.produceItemId,
      quantity: 1,
      message: 'Collected ${data.produceItemId} from ${data.name}.',
    );
  }

  @override
  void togglePetFollow(String id, Vector2 playerPosition) {
    final comp = _components[id];
    if (comp == null) return;
    if (!comp.isPet) return;

    final state = _states[id];
    if (state == null) return;

    if (state.isFollowingPlayer) {
      comp.setFollowTarget(null);
    } else {
      comp.setFollowTarget(playerPosition);
    }
  }

  @override
  List<Map<String, dynamic>> animalStatesToJson() {
    return _states.values.map((s) => s.toJson()).toList();
  }

  @override
  void animalStatesFromJson(List<Map<String, dynamic>> json) {
    _states.clear();
    _components.clear();
    for (final entry in json) {
      try {
        final state = AnimalState.fromJson(entry);
        _states[state.id] = state;
        final comp = AnimalComponent(
          animalData:
              _registry.dataFor(state.type) ??
              createDefaultAnimalRegistry().dataFor(state.type)!,
          state: state,
        )..position.setValues(state.position.x, state.position.y);
        _components[state.id] = comp;
      } on AppException {
        // Skip malformed entries safely.
      }
    }
  }
}
