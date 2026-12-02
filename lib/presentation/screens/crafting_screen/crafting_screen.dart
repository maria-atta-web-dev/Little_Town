import 'package:flutter/material.dart';

import 'package:my_little_town/features/crafting/crafting.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Crafting screen showing available recipes and crafting actions.
///
/// Displays all unlocked recipes with their required ingredients.
/// Players can craft items when they have sufficient materials.
class CraftingScreen extends StatefulWidget {
  const CraftingScreen({
    super.key,
    required this.craftingFeature,
    required this.inventory,
    required this.onClose,
  });

  final CraftingFeatureImpl craftingFeature;
  final InventoryFeature inventory;
  final VoidCallback onClose;

  @override
  State<CraftingScreen> createState() => _CraftingScreenState();
}

class _CraftingScreenState extends State<CraftingScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crafting'),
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
          ...widget.craftingFeature.unlockedRecipes.map((recipe) {
            return _buildRecipeCard(recipe);
          }),
        ],
      ),
    );
  }

  Widget _buildRecipeCard(RecipeData recipe) {
    final state = widget.craftingFeature.stateFor(recipe.id);
    final canCraft = widget.craftingFeature.canCraft(recipe.id);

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
            if (recipe.craftDurationSeconds > 0)
              Text(
                'Craft time: ${recipe.craftDurationSeconds}s',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        trailing: _buildCraftButton(recipe, state, canCraft),
      ),
    );
  }

  Widget? _buildCraftButton(
    RecipeData recipe,
    RecipeState state,
    bool canCraft,
  ) {
    if (!state.unlocked) {
      return const Text('Locked', style: TextStyle(color: Colors.grey));
    }

    if (!canCraft) {
      return const Text(
        'Missing materials',
        style: TextStyle(color: Colors.orange, fontSize: 12),
      );
    }

    return ElevatedButton(
      onPressed: () {
        final result = widget.craftingFeature.craft(recipe.id);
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
      child: const Text('Craft'),
    );
  }
}
