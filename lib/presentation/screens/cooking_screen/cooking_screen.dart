import 'package:flutter/material.dart';

import 'package:my_little_town/features/cooking/cooking.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Cooking screen showing available recipes and cooking actions.
///
/// Displays all unlocked cooking recipes with their required ingredients
/// and energy restoration values. Players can cook food when they have
/// sufficient ingredients.
class CookingScreen extends StatefulWidget {
  const CookingScreen({
    super.key,
    required this.cookingFeature,
    required this.inventory,
    required this.onClose,
  });

  final CookingFeatureImpl cookingFeature;
  final InventoryFeature inventory;
  final VoidCallback onClose;

  @override
  State<CookingScreen> createState() => _CookingScreenState();
}

class _CookingScreenState extends State<CookingScreen> {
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
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Available Recipes',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          ...widget.cookingFeature.unlockedRecipes.map((recipe) {
            return _buildRecipeCard(recipe);
          }),
        ],
      ),
    );
  }

  Widget _buildRecipeCard(CookingRecipeData recipe) {
    final state = widget.cookingFeature.stateFor(recipe.id);
    final canCook = widget.cookingFeature.canCook(recipe.id);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        title: Text(recipe.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(recipe.description),
            const SizedBox(height: 8),
            ...recipe.ingredients.map((ingredient) {
              return Text(
                '${ingredient.itemId} x${ingredient.quantity}',
                style: Theme.of(context).textTheme.bodySmall,
              );
            }).toList(),
            const SizedBox(height: 8),
            Text(
              'Output: ${recipe.outputItemId} x${recipe.outputQuantity}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Colors.green),
            ),
            Text(
              'Restores ${recipe.energyRestored} energy',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Colors.orange),
            ),
            if (recipe.cookDurationSeconds > 0)
              Text(
                'Cook time: ${recipe.cookDurationSeconds}s',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        trailing: _buildCookButton(recipe, state, canCook),
      ),
    );
  }

  Widget? _buildCookButton(
    CookingRecipeData recipe,
    CookingRecipeState state,
    bool canCook,
  ) {
    if (!state.unlocked) {
      return const Text('Locked', style: TextStyle(color: Colors.grey));
    }

    if (!canCook) {
      return const Text(
        'Missing ingredients',
        style: TextStyle(color: Colors.orange, fontSize: 12),
      );
    }

    return ElevatedButton(
      onPressed: () {
        final result = widget.cookingFeature.cook(recipe.id);
        if (result.success) {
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
      },
      child: const Text('Cook'),
    );
  }
}
