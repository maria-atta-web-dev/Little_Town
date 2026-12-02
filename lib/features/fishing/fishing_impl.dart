library;

import 'dart:math';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/fishing/fishing_data.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// State of the fishing minigame.
enum FishingState { idle, casting, waiting, bite, catching }

/// Contract of the fishing feature module.
abstract class FishingFeature {
  /// The fishing registry containing all fish and location definitions.
  FishingRegistry get registry;

  /// Current fishing state.
  FishingState get state;

  /// Currently selected fishing location, or null.
  String? get currentLocationId;

  /// Currently hooked fish, or null.
  FishData? get hookedFish;

  /// Total number of fish caught in this session.
  int get fishCaughtCount;

  /// Whether the player is currently fishing.
  bool get isFishing => state != FishingState.idle;

  /// Selects [locationId] as the current fishing location.
  void selectLocation(String locationId);

  /// Starts casting at the current location.
  void cast();

  /// Updates the fishing simulation by [dt] seconds.
  /// Returns true when the state changes (e.g., bite occurs).
  bool update(double dt);

  /// Attempts to catch the hooked fish. Returns the result.
  FishCatchResult attemptCatch();

  /// Cancels the current fishing attempt.
  void cancel();

  /// Adds a caught fish to inventory.
  void addCatch(FishData fish);

  /// Serializes fishing progress to JSON.
  List<Map<String, dynamic>> fishingProgressToJson();

  /// Restores fishing progress from JSON.
  void fishingProgressFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [FishingFeature].
class FishingFeatureImpl implements FishingFeature {
  FishingFeatureImpl({
    required FishingRegistry registry,
    required InventoryFeature inventory,
    required EconomyFeature economy,
  }) : _registry = registry,
       _inventory = inventory,
       _economy = economy;

  final FishingRegistry _registry;
  final InventoryFeature _inventory;
  final EconomyFeature _economy;

  FishingState _state = FishingState.idle;
  String? _currentLocationId;
  FishData? _hookedFish;
  double _waitTimer = 0.0;
  double _biteWindowTimer = 0.0;
  final Random _random = Random();

  int _fishCaughtCount = 0;

  @override
  FishingRegistry get registry => _registry;

  @override
  FishingState get state => _state;

  @override
  bool get isFishing => _state != FishingState.idle;

  @override
  int get fishCaughtCount => _fishCaughtCount;

  @override
  String? get currentLocationId => _currentLocationId;

  @override
  FishData? get hookedFish => _hookedFish;

  @override
  void selectLocation(String locationId) {
    final location = _registry.locationById(locationId);
    if (location == null) {
      return;
    }
    _currentLocationId = locationId;
  }

  @override
  void cast() {
    if (_currentLocationId == null) {
      return;
    }
    if (_state != FishingState.idle) {
      return;
    }

    _state = FishingState.casting;
    _waitTimer = 0.0;
  }

  @override
  bool update(double dt) {
    if (_state == FishingState.idle || _state == FishingState.catching) {
      return false;
    }

    if (_state == FishingState.casting) {
      _waitTimer += dt;
      if (_waitTimer >= 1.5) {
        // Casting complete, enter waiting state
        _state = FishingState.waiting;
        _waitTimer = 0.0;
        _biteWindowTimer = 0.0;
        return true;
      }
      return true;
    }

    if (_state == FishingState.waiting) {
      _waitTimer += dt;
      _biteWindowTimer += dt;

      // Check for bite based on difficulty and time waited
      final fishList = _registry.fishAvailableAt(
        _currentLocationId!,
        hourOfDay: DateTime.now().hour,
        seasonId: 'spring',
        weatherId: 'sunny',
      );

      if (fishList.isNotEmpty) {
        final avgDifficulty =
            fishList.map((f) => f.catchDifficulty).reduce((a, b) => a + b) /
            fishList.length;
        final biteProbability = dt * (2.0 - avgDifficulty) * 0.5;

        if (_random.nextDouble() < biteProbability) {
          // Select a fish based on rarity weights
          _hookedFish = _selectFish(fishList);
          _state = FishingState.bite;
          _biteWindowTimer = 0.0;
          return true;
        }
      }

      // If waiting too long without a bite, reset
      if (_waitTimer > 15.0) {
        _state = FishingState.idle;
        _hookedFish = null;
        return true;
      }
    }

    if (_state == FishingState.bite) {
      _biteWindowTimer += dt;
      if (_biteWindowTimer > 5.0) {
        // Bite window expired, fish got away
        _state = FishingState.idle;
        _hookedFish = null;
        return true;
      }
    }

    return false;
  }

  FishData _selectFish(List<FishData> candidates) {
    // Weighted selection: common fish are more likely
    final weights = <double>[];
    for (final fish in candidates) {
      switch (fish.rarity) {
        case 'common':
          weights.add(0.6);
        case 'uncommon':
          weights.add(0.25);
        case 'rare':
          weights.add(0.12);
        case 'legendary':
          weights.add(0.03);
        default:
          weights.add(0.5);
      }
    }

    final totalWeight = weights.reduce((a, b) => a + b);
    final randomValue = _random.nextDouble() * totalWeight;
    var cumulative = 0.0;

    for (var i = 0; i < candidates.length; i++) {
      cumulative += weights[i];
      if (randomValue <= cumulative) {
        return candidates[i];
      }
    }

    return candidates.last;
  }

  @override
  FishCatchResult attemptCatch() {
    if (_state != FishingState.bite || _hookedFish == null) {
      return const FishCatchResult(
        success: false,
        fishData: null,
        message: 'No fish to catch.',
      );
    }

    final fish = _hookedFish!;
    final success = _random.nextDouble() > fish.catchDifficulty * 0.3;

    _state = FishingState.idle;
    _hookedFish = null;

    if (success) {
      _fishCaughtCount++;
      addCatch(fish);
      return FishCatchResult(
        success: true,
        fishData: fish,
        message: 'Caught a ${fish.name}!',
      );
    } else {
      return const FishCatchResult(
        success: false,
        fishData: null,
        message: 'The fish got away.',
      );
    }
  }

  @override
  void cancel() {
    _state = FishingState.idle;
    _hookedFish = null;
    _waitTimer = 0.0;
    _biteWindowTimer = 0.0;
  }

  @override
  void addCatch(FishData fish) {
    _fishCaughtCount++;
    _inventory.add(fish.id, 1);
    _economy.addCoins(fish.sellValue);
  }

  @override
  List<Map<String, dynamic>> fishingProgressToJson() {
    return [
      <String, dynamic>{'fishCaughtCount': _fishCaughtCount},
    ];
  }

  @override
  void fishingProgressFromJson(List<Map<String, dynamic>> json) {
    _fishCaughtCount = 0;
    if (json.isNotEmpty) {
      _fishCaughtCount = json[0]['fishCaughtCount'] as int? ?? 0;
    }
  }
}
