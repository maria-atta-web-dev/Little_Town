library;

import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/features/cooking/cooking_data.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Result of a cooking operation.
class CookResult {
  const CookResult({
    required this.success,
    required this.message,
    this.outputItemId,
    this.outputQuantity = 0,
    this.energyRestored = 0,
  });

  final bool success;
  final String message;
  final String? outputItemId;
  final int outputQuantity;
  final int energyRestored;
}

/// Contract of the cooking feature module.
abstract class CookingFeature {
  /// The cooking recipe registry containing all recipe definitions.
  CookingRecipeRegistry get registry;

  /// All recipe states tracked by the player.
  List<CookingRecipeState> get states;

  /// Returns the [CookingRecipeState] for [recipeId], creating a default if absent.
  CookingRecipeState stateFor(String recipeId);

  /// Returns the [CookingRecipeData] for [recipeId], or null if not registered.
  CookingRecipeData? dataFor(String recipeId);

  /// Returns all unlocked recipes.
  List<CookingRecipeData> get unlockedRecipes;

  /// Checks whether [recipeId] can be cooked with current inventory.
  bool canCook(String recipeId);

  /// Cooks [recipeId], consuming ingredients and adding output to inventory.
  CookResult cook(String recipeId);

  /// Serializes all recipe states to JSON-compatible maps.
  List<Map<String, dynamic>> recipeStatesToJson();

  /// Restores recipe states from JSON-compatible maps.
  void recipeStatesFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [CookingFeature].
class CookingFeatureImpl implements CookingFeature {
  CookingFeatureImpl({
    required this._registry,
    required this._inventory,
    required EconomyFeature economy,
  });

  final CookingRecipeRegistry _registry;
  final InventoryFeature _inventory;

  final Map<String, CookingRecipeState> _states =
      <String, CookingRecipeState>{};

  @override
  CookingRecipeRegistry get registry => _registry;

  @override
  List<CookingRecipeState> get states => List.unmodifiable(_states.values);

  @override
  CookingRecipeState stateFor(String recipeId) {
    return _states.putIfAbsent(recipeId, () {
      final data = _registry.recipeById(recipeId);
      return CookingRecipeState(
        recipeId: recipeId,
        unlocked: data?.unlockedByDefault ?? false,
      );
    });
  }

  @override
  CookingRecipeData? dataFor(String recipeId) => _registry.recipeById(recipeId);

  @override
  List<CookingRecipeData> get unlockedRecipes => List.unmodifiable(
    _registry.allRecipes.where((r) {
      final state = stateFor(r.id);
      return state.unlocked;
    }),
  );

  @override
  bool canCook(String recipeId) {
    final data = _registry.recipeById(recipeId);
    if (data == null) {
      return false;
    }

    final state = stateFor(recipeId);
    if (!state.unlocked) {
      return false;
    }

    final inventory = <String, int>{};
    for (final slot in _inventory.slots) {
      inventory[slot.itemId] = (inventory[slot.itemId] ?? 0) + slot.quantity;
    }

    return data.canCook(inventory);
  }

  @override
  CookResult cook(String recipeId) {
    final data = _registry.recipeById(recipeId);
    if (data == null) {
      return const CookResult(success: false, message: 'Recipe not found.');
    }

    final state = stateFor(recipeId);
    if (!state.unlocked) {
      return const CookResult(
        success: false,
        message: 'Recipe is not unlocked.',
      );
    }

    // Check ingredients
    final inventory = <String, int>{};
    for (final slot in _inventory.slots) {
      inventory[slot.itemId] = (inventory[slot.itemId] ?? 0) + slot.quantity;
    }

    for (final ingredient in data.ingredients) {
      final available = inventory[ingredient.itemId] ?? 0;
      if (available < ingredient.quantity) {
        return CookResult(
          success: false,
          message: 'Not enough ${ingredient.itemId}.',
        );
      }
    }

    final invImpl = _inventory;
    final outputDef = _inventory.itemDefinition(data.outputItemId);
    if (invImpl is InventoryFeatureImpl) {
      if (!invImpl.canFitAll(
        data.outputItemId,
        data.outputQuantity,
        outputDef,
      )) {
        return const CookResult(
          success: false,
          message: 'Your Bag is full! Make space before cooking.',
        );
      }
    } else if (_inventory.quantityOf(data.outputItemId) == 0 &&
        _inventory.isFull) {
      return const CookResult(
        success: false,
        message: 'Your Bag is full! Make space before cooking.',
      );
    }

    // Consume ingredients
    for (final ingredient in data.ingredients) {
      _inventory.remove(ingredient.itemId, ingredient.quantity);
    }

    // Add output
    _inventory.add(data.outputItemId, data.outputQuantity, outputDef);

    // Update state
    _states[recipeId] = state.copyWith(timesCooked: state.timesCooked + 1);

    return CookResult(
      success: true,
      message: 'Cooked ${data.name}.',
      outputItemId: data.outputItemId,
      outputQuantity: data.outputQuantity,
      energyRestored: data.energyRestored,
    );
  }

  @override
  List<Map<String, dynamic>> recipeStatesToJson() {
    return _states.values.map((s) => s.toJson()).toList();
  }

  @override
  void recipeStatesFromJson(List<Map<String, dynamic>> json) {
    _states.clear();
    for (final entry in json) {
      try {
        final state = CookingRecipeState.fromJson(entry);
        _states[state.recipeId] = state;
      } on AppException {
        // Skip malformed entries safely.
      }
    }
  }
}
