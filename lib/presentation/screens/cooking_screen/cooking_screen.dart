import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/cooking/cooking.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Cooking screen showing available recipes and cooking actions.
class CookingScreen extends StatefulWidget {
  const CookingScreen({
    super.key,
    required this.cookingFeature,
    required this.inventory,
    required this.onClose,
    this.onDishCooked,
  });

  final CookingFeatureImpl cookingFeature;
  final InventoryFeature inventory;
  final VoidCallback onClose;
  final void Function(int energyRestored)? onDishCooked;

  @override
  State<CookingScreen> createState() => _CookingScreenState();
}

class _CookingScreenState extends State<CookingScreen> {
  bool _cooking = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cooking'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
      ),
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Available Recipes',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: CozyPalette.forestGreen,
                ),
              ),
            ),
            ...widget.cookingFeature.unlockedRecipes.map(_buildRecipeCard),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipeCard(CookingRecipeData recipe) {
    final state = widget.cookingFeature.stateFor(recipe.id);
    final canCook = widget.cookingFeature.canCook(recipe.id);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cozyCard(selected: canCook, radius: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: canCook ? const Color(0xFFE7F2DD) : CozyPalette.warmSand,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.restaurant_rounded,
              color: canCook ? CozyPalette.forestGreen : CozyPalette.honeyGold,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: CozyPalette.inkDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  recipe.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: CozyPalette.inkMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: recipe.ingredients.map((ingredient) {
                    final owned = widget.inventory.quantityOf(
                      ingredient.itemId,
                    );
                    final hasEnough = owned >= ingredient.quantity;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: hasEnough
                            ? const Color(0xFFE7F2DD)
                            : CozyPalette.warmSand,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${AppTheme.formatDisplayId(ingredient.itemId)}: $owned / ${ingredient.quantity}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: hasEnough
                              ? CozyPalette.forestGreen
                              : CozyPalette.timberBrown,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  children: [
                    Text(
                      'Dish: ${AppTheme.formatDisplayId(recipe.outputItemId)} x${recipe.outputQuantity}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: CozyPalette.forestGreen,
                      ),
                    ),
                    Text(
                      '+${recipe.energyRestored} energy',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: CozyPalette.honeyGold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildCookButton(recipe, state, canCook),
        ],
      ),
    );
  }

  Widget _buildCookButton(
    CookingRecipeData recipe,
    CookingRecipeState state,
    bool canCook,
  ) {
    if (!state.unlocked) {
      return const Text(
        'Locked',
        style: TextStyle(color: CozyPalette.inkMuted),
      );
    }

    if (!canCook) {
      return const Text(
        'Missing\ningredients',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: CozyPalette.honeyGold,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(68, 38),
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
      onPressed: () {
        if (_cooking) return;
        _cooking = true;
        try {
          final result = widget.cookingFeature.cook(recipe.id);
          if (result.success) {
            widget.onDishCooked?.call(result.energyRestored);
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(result.message)));
            setState(() {});
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        } finally {
          _cooking = false;
        }
      },
      child: const Text('Cook'),
    );
  }
}
