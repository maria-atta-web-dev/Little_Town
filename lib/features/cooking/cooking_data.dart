library;

/// A cooking ingredient requirement.
class CookingIngredient {
  const CookingIngredient({required this.itemId, required this.quantity});

  final String itemId;
  final int quantity;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'itemId': itemId, 'quantity': quantity};
  }

  factory CookingIngredient.fromJson(Map<String, dynamic> json) {
    return CookingIngredient(
      itemId: json['itemId'] as String,
      quantity: json['quantity'] as int,
    );
  }
}

/// Static data definition for a cooking recipe.
class CookingRecipeData {
  const CookingRecipeData({
    required this.id,
    required this.name,
    required this.description,
    required this.ingredients,
    required this.outputItemId,
    required this.outputQuantity,
    required this.energyRestored,
    this.cookDurationSeconds = 3,
    this.unlockedByDefault = true,
  });

  final String id;
  final String name;
  final String description;
  final List<CookingIngredient> ingredients;
  final String outputItemId;
  final int outputQuantity;
  final int energyRestored;
  final int cookDurationSeconds;
  final bool unlockedByDefault;

  /// Whether the player has all ingredients to cook this recipe.
  bool canCook(Map<String, int> inventory) {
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
      'energyRestored': energyRestored,
      'cookDurationSeconds': cookDurationSeconds,
      'unlockedByDefault': unlockedByDefault,
    };
  }

  factory CookingRecipeData.fromJson(Map<String, dynamic> json) {
    return CookingRecipeData(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      ingredients:
          (json['ingredients'] as List?)
              ?.map(
                (i) => CookingIngredient.fromJson(i as Map<String, dynamic>),
              )
              .toList() ??
          const <CookingIngredient>[],
      outputItemId: json['outputItemId'] as String,
      outputQuantity: json['outputQuantity'] as int,
      energyRestored: json['energyRestored'] as int,
      cookDurationSeconds: json['cookDurationSeconds'] as int? ?? 3,
      unlockedByDefault: json['unlockedByDefault'] as bool? ?? true,
    );
  }
}

/// Runtime state of a cooking recipe (whether it has been unlocked/discovered).
class CookingRecipeState {
  const CookingRecipeState({
    required this.recipeId,
    this.unlocked = true,
    this.timesCooked = 0,
  });

  final String recipeId;
  final bool unlocked;
  final int timesCooked;

  CookingRecipeState copyWith({
    String? recipeId,
    bool? unlocked,
    int? timesCooked,
  }) {
    return CookingRecipeState(
      recipeId: recipeId ?? this.recipeId,
      unlocked: unlocked ?? this.unlocked,
      timesCooked: timesCooked ?? this.timesCooked,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'recipeId': recipeId,
      'unlocked': unlocked,
      'timesCooked': timesCooked,
    };
  }

  factory CookingRecipeState.fromJson(Map<String, dynamic> json) {
    return CookingRecipeState(
      recipeId: json['recipeId'] as String,
      unlocked: json['unlocked'] as bool? ?? true,
      timesCooked: json['timesCooked'] as int? ?? 0,
    );
  }
}

/// Registry of all cooking recipes.
class CookingRecipeRegistry {
  CookingRecipeRegistry();

  final Map<String, CookingRecipeData> _recipesById =
      <String, CookingRecipeData>{};

  void register(CookingRecipeData recipe) {
    _recipesById[recipe.id] = recipe;
  }

  CookingRecipeData? recipeById(String id) => _recipesById[id];

  List<CookingRecipeData> get allRecipes =>
      List.unmodifiable(_recipesById.values);

  List<CookingRecipeData> get unlockedRecipes =>
      List.unmodifiable(_recipesById.values.where((r) => r.unlockedByDefault));
}

/// Creates the default cooking recipe registry with sample recipes.
CookingRecipeRegistry createDefaultCookingRecipeRegistry() {
  final registry = CookingRecipeRegistry();

  registry.register(
    CookingRecipeData(
      id: 'recipe_vegetable_soup',
      name: 'Vegetable Soup',
      description: 'A warm soup made from fresh vegetables.',
      ingredients: [
        CookingIngredient(itemId: 'turnip', quantity: 1),
        CookingIngredient(itemId: 'carrot', quantity: 1),
      ],
      outputItemId: 'vegetable_soup',
      outputQuantity: 1,
      energyRestored: 25,
      cookDurationSeconds: 4,
    ),
  );

  registry.register(
    CookingRecipeData(
      id: 'recipe_berry_pie',
      name: 'Berry Pie',
      description: 'A sweet pie made from strawberries.',
      ingredients: [
        CookingIngredient(itemId: 'strawberry', quantity: 2),
        CookingIngredient(itemId: 'wheat', quantity: 1),
      ],
      outputItemId: 'berry_pie',
      outputQuantity: 1,
      energyRestored: 40,
      cookDurationSeconds: 6,
    ),
  );

  registry.register(
    CookingRecipeData(
      id: 'recipe_tomato_salad',
      name: 'Tomato Salad',
      description: 'A fresh salad of ripe tomatoes.',
      ingredients: [CookingIngredient(itemId: 'tomato', quantity: 2)],
      outputItemId: 'tomato_salad',
      outputQuantity: 1,
      energyRestored: 15,
      cookDurationSeconds: 2,
    ),
  );

  registry.register(
    CookingRecipeData(
      id: 'recipe_roasted_vegetables',
      name: 'Roasted Vegetables',
      description: 'Hearty roasted root vegetables.',
      ingredients: [
        CookingIngredient(itemId: 'potato', quantity: 1),
        CookingIngredient(itemId: 'carrot', quantity: 1),
      ],
      outputItemId: 'roasted_vegetables',
      outputQuantity: 1,
      energyRestored: 30,
      cookDurationSeconds: 5,
    ),
  );

  registry.register(
    CookingRecipeData(
      id: 'recipe_fresh_fish_meal',
      name: 'Fresh Fish Meal',
      description: 'A nutritious meal made from freshly caught fish.',
      ingredients: [
        CookingIngredient(itemId: 'fish_minnow', quantity: 1),
        CookingIngredient(itemId: 'tomato', quantity: 1),
      ],
      outputItemId: 'fresh_fish_meal',
      outputQuantity: 1,
      energyRestored: 35,
      cookDurationSeconds: 5,
    ),
  );

  return registry;
}
