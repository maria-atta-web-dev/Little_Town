library;

/// A recipe ingredient requirement.
class RecipeIngredient {
  const RecipeIngredient({required this.itemId, required this.quantity});

  final String itemId;
  final int quantity;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'itemId': itemId, 'quantity': quantity};
  }

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      itemId: json['itemId'] as String,
      quantity: json['quantity'] as int,
    );
  }
}

/// Static data definition for a crafting recipe.
class RecipeData {
  const RecipeData({
    required this.id,
    required this.name,
    required this.description,
    required this.ingredients,
    required this.outputItemId,
    required this.outputQuantity,
    this.craftDurationSeconds = 0,
    this.unlockedByDefault = true,
  });

  final String id;
  final String name;
  final String description;
  final List<RecipeIngredient> ingredients;
  final String outputItemId;
  final int outputQuantity;
  final int craftDurationSeconds;
  final bool unlockedByDefault;

  /// Whether the player has all ingredients to craft this recipe.
  bool canCraft(Map<String, int> inventory) {
    for (final ingredient in ingredients) {
      final available = inventory[ingredient.itemId] ?? 0;
      if (available < ingredient.quantity) {
        return false;
      }
    }
    return true;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'ingredients': ingredients.map((i) => i.toJson()).toList(),
      'outputItemId': outputItemId,
      'outputQuantity': outputQuantity,
      'craftDurationSeconds': craftDurationSeconds,
      'unlockedByDefault': unlockedByDefault,
    };
  }

  factory RecipeData.fromJson(Map<String, dynamic> json) {
    return RecipeData(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      ingredients:
          (json['ingredients'] as List?)
              ?.map((i) => RecipeIngredient.fromJson(i as Map<String, dynamic>))
              .toList() ??
          const <RecipeIngredient>[],
      outputItemId: json['outputItemId'] as String,
      outputQuantity: json['outputQuantity'] as int,
      craftDurationSeconds: json['craftDurationSeconds'] as int? ?? 0,
      unlockedByDefault: json['unlockedByDefault'] as bool? ?? true,
    );
  }
}

/// Runtime state of a crafted recipe (whether it has been unlocked/discovered).
class RecipeState {
  const RecipeState({
    required this.recipeId,
    this.unlocked = true,
    this.timesCrafted = 0,
  });

  final String recipeId;
  final bool unlocked;
  final int timesCrafted;

  RecipeState copyWith({String? recipeId, bool? unlocked, int? timesCrafted}) {
    return RecipeState(
      recipeId: recipeId ?? this.recipeId,
      unlocked: unlocked ?? this.unlocked,
      timesCrafted: timesCrafted ?? this.timesCrafted,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'recipeId': recipeId,
      'unlocked': unlocked,
      'timesCrafted': timesCrafted,
    };
  }

  factory RecipeState.fromJson(Map<String, dynamic> json) {
    return RecipeState(
      recipeId: json['recipeId'] as String,
      unlocked: json['unlocked'] as bool? ?? true,
      timesCrafted: json['timesCrafted'] as int? ?? 0,
    );
  }
}

/// Registry of all crafting recipes.
class CraftingRegistry {
  CraftingRegistry();

  final Map<String, RecipeData> _recipesById = <String, RecipeData>{};

  void register(RecipeData recipe) {
    _recipesById[recipe.id] = recipe;
  }

  RecipeData? recipeById(String id) => _recipesById[id];

  List<RecipeData> get allRecipes => List.unmodifiable(_recipesById.values);

  List<RecipeData> get unlockedRecipes =>
      List.unmodifiable(_recipesById.values.where((r) => r.unlockedByDefault));
}

/// Creates the default crafting registry with sample recipes.
CraftingRegistry createDefaultCraftingRegistry() {
  final registry = CraftingRegistry();

  registry.register(
    RecipeData(
      id: 'wooden_fence',
      name: 'Wooden Fence',
      description: 'A simple fence to protect your crops.',
      ingredients: [
        RecipeIngredient(itemId: 'material_wood', quantity: 5),
        RecipeIngredient(itemId: 'material_fiber', quantity: 2),
      ],
      outputItemId: 'wooden_fence',
      outputQuantity: 1,
      craftDurationSeconds: 5,
    ),
  );

  registry.register(
    RecipeData(
      id: 'flower_pot',
      name: 'Flower Pot',
      description: 'A decorative pot for flowers.',
      ingredients: [
        RecipeIngredient(itemId: 'clay', quantity: 3),
        RecipeIngredient(itemId: 'material_fiber', quantity: 1),
      ],
      outputItemId: 'flower_pot',
      outputQuantity: 1,
      craftDurationSeconds: 3,
    ),
  );

  registry.register(
    RecipeData(
      id: 'basic_scarecrow',
      name: 'Basic Scarecrow',
      description: 'Protects crops from birds.',
      ingredients: [
        RecipeIngredient(itemId: 'material_wood', quantity: 10),
        RecipeIngredient(itemId: 'material_fiber', quantity: 5),
      ],
      outputItemId: 'basic_scarecrow',
      outputQuantity: 1,
      craftDurationSeconds: 8,
    ),
  );

  registry.register(
    RecipeData(
      id: 'storage_box',
      name: 'Storage Box',
      description: 'Extra storage for your items.',
      ingredients: [
        RecipeIngredient(itemId: 'material_wood', quantity: 15),
        RecipeIngredient(itemId: 'material_stone', quantity: 5),
      ],
      outputItemId: 'storage_box',
      outputQuantity: 1,
      craftDurationSeconds: 10,
    ),
  );

  registry.register(
    RecipeData(
      id: 'wooden_sign',
      name: 'Wooden Sign',
      description: 'A simple sign for marking areas.',
      ingredients: [
        RecipeIngredient(itemId: 'material_wood', quantity: 3),
        RecipeIngredient(itemId: 'material_fiber', quantity: 1),
      ],
      outputItemId: 'wooden_sign',
      outputQuantity: 1,
      craftDurationSeconds: 2,
    ),
  );

  return registry;
}
