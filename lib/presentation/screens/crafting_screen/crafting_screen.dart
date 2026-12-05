import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/crafting/crafting.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Crafting screen showing available recipes and crafting actions.
class CraftingScreen extends StatefulWidget {
  const CraftingScreen({
    super.key,
    required this.craftingFeature,
    required this.inventory,
    required this.onClose,
    this.onItemCrafted,
  });

  final CraftingFeatureImpl craftingFeature;
  final InventoryFeature inventory;
  final VoidCallback onClose;
  final void Function(String itemId, int quantity)? onItemCrafted;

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
            ...widget.craftingFeature.unlockedRecipes.map(_buildRecipeCard),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipeCard(RecipeData recipe) {
    final state = widget.craftingFeature.stateFor(recipe.id);
    final canCraft = widget.craftingFeature.canCraft(recipe.id);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cozyCard(selected: canCraft, radius: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: canCraft ? const Color(0xFFE7F2DD) : CozyPalette.warmSand,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.build_rounded,
              color: canCraft
                  ? CozyPalette.forestGreen
                  : CozyPalette.timberBrown,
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
                Text(
                  'Makes: ${AppTheme.formatDisplayId(recipe.outputItemId)} x${recipe.outputQuantity}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.forestGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildCraftButton(recipe, state, canCraft),
        ],
      ),
    );
  }

  Widget _buildCraftButton(
    RecipeData recipe,
    RecipeState state,
    bool canCraft,
  ) {
    if (!state.unlocked) {
      return const Text(
        'Locked',
        style: TextStyle(color: CozyPalette.inkMuted),
      );
    }

    if (!canCraft) {
      return const Text(
        'Missing\nmaterials',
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
        final result = widget.craftingFeature.craft(recipe.id);
        if (result.success) {
          widget.onItemCrafted?.call(
            result.outputItemId ?? recipe.outputItemId,
            result.outputQuantity,
          );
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
