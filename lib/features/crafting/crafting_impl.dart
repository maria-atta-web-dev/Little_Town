library;

import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/features/crafting/crafting_data.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Result of a crafting operation.
class CraftResult {
  const CraftResult({
    required this.success,
    required this.message,
    this.outputItemId,
    this.outputQuantity = 0,
  });

  final bool success;
  final String message;
  final String? outputItemId;
  final int outputQuantity;
}

/// Contract of the crafting feature module.
abstract class CraftingFeature {
  /// The recipe registry containing all crafting definitions.
  CraftingRegistry get registry;

  /// All recipe states tracked by the player.
  List<RecipeState> get states;

  /// Returns the [RecipeState] for [recipeId], creating a default if absent.
  RecipeState stateFor(String recipeId);

  /// Returns the [RecipeData] for [recipeId], or null if not registered.
  RecipeData? dataFor(String recipeId);

  /// Returns all unlocked recipes.
  List<RecipeData> get unlockedRecipes;

  /// Checks whether [recipeId] can be crafted with current inventory.
  bool canCraft(String recipeId);

  /// Crafts [recipeId], consuming ingredients and adding output to inventory.
  CraftResult craft(String recipeId);

  /// Serializes all recipe states to JSON-compatible maps.
  List<Map<String, dynamic>> recipeStatesToJson();

  /// Restores recipe states from JSON-compatible maps.
  void recipeStatesFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [CraftingFeature].
class CraftingFeatureImpl implements CraftingFeature {
  CraftingFeatureImpl({
    required CraftingRegistry registry,
    required InventoryFeature inventory,
  }) : _registry = registry,
       _inventory = inventory;

  final CraftingRegistry _registry;
  final InventoryFeature _inventory;

  final Map<String, RecipeState> _states = <String, RecipeState>{};

  @override
  CraftingRegistry get registry => _registry;

  @override
  List<RecipeState> get states => List.unmodifiable(_states.values);

  @override
  RecipeState stateFor(String recipeId) {
    return _states.putIfAbsent(recipeId, () {
      final data = _registry.recipeById(recipeId);
      return RecipeState(
        recipeId: recipeId,
        unlocked: data?.unlockedByDefault ?? false,
      );
    });
  }

  @override
  RecipeData? dataFor(String recipeId) => _registry.recipeById(recipeId);

  @override
  List<RecipeData> get unlockedRecipes => List.unmodifiable(
    _registry.allRecipes.where((r) {
      final state = stateFor(r.id);
      return state.unlocked;
    }),
  );

  @override
  bool canCraft(String recipeId) {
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

    return data.canCraft(inventory);
  }

  @override
  CraftResult craft(String recipeId) {
    final data = _registry.recipeById(recipeId);
    if (data == null) {
      return const CraftResult(success: false, message: 'Recipe not found.');
    }

    final state = stateFor(recipeId);
    if (!state.unlocked) {
      return const CraftResult(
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
        return CraftResult(
          success: false,
          message: 'Not enough ${ingredient.itemId}.',
        );
      }
    }

    // Consume ingredients
    for (final ingredient in data.ingredients) {
      _inventory.remove(ingredient.itemId, ingredient.quantity);
    }

    // Add output
    _inventory.add(data.outputItemId, data.outputQuantity);

    // Update state
    _states[recipeId] = state.copyWith(timesCrafted: state.timesCrafted + 1);

    return CraftResult(
      success: true,
      message: 'Crafted ${data.name}.',
      outputItemId: data.outputItemId,
      outputQuantity: data.outputQuantity,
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
        final state = RecipeState.fromJson(entry);
        _states[state.recipeId] = state;
      } on AppException {
        // Skip malformed entries safely.
      }
    }
  }
}
