import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Cozy Bistro / Restaurant menu screen allowing players to buy meals to eat
/// immediately for energy or pack into their Bag.
class RestaurantScreen extends StatefulWidget {
  const RestaurantScreen({
    super.key,
    required this.economy,
    required this.inventory,
    required this.itemRegistry,
    required this.energy,
    required this.onRestoreEnergy,
    required this.onChanged,
    required this.onClose,
    this.onRestoreHunger,
  });

  final EconomyFeature economy;
  final InventoryFeature inventory;
  final ItemRegistry itemRegistry;
  final int energy;
  final void Function(int amount) onRestoreEnergy;
  final void Function(int amount)? onRestoreHunger;
  final VoidCallback onChanged;
  final VoidCallback onClose;

  @override
  State<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends State<RestaurantScreen> {
  static const List<String> _menuIds = [
    'meal_cheese_toast',
    'meal_pancakes',
    'vegetable_soup',
    'meal_fish_platter',
    'fresh_fish_meal',
    'fruit_salad',
    'food_cherry_tart',
    'food_peach_cobbler',
    'food_mango_smoothie',
  ];

  late int _currentEnergy;
  String? _status;
  bool _ordering = false;

  @override
  void initState() {
    super.initState();
    _currentEnergy = widget.energy;
  }

  void _orderMeal(String itemId, {required bool eatNow}) {
    if (_ordering) return;
    final item = widget.itemRegistry.itemById(itemId);
    if (item == null) return;
    final price = item.buyValue ?? 20;
    if (!widget.economy.canAfford(price)) {
      setState(() => _status = 'Not enough coins ($price c needed).');
      return;
    }

    _ordering = true;
    try {
      if (!eatNow) {
        final owned = widget.inventory.quantityOf(itemId);
        if ((owned == 0 && widget.inventory.isFull) ||
            owned + 1 > item.stackLimit) {
          setState(() => _status = 'Your Bag is full!');
          return;
        }
        widget.economy.removeCoins(price);
        widget.inventory.add(itemId, 1, item);
        setState(() => _status = 'Packed ${item.name} into your Bag!');
      } else {
        if (_currentEnergy >= 100) {
          setState(
            () => _status =
                'Energy is already 100%! Pack this dish to your Bag instead.',
          );
          return;
        }
        final gain = energyRestoreForItem(itemId);
        final hGain = hungerRestoreForItem(itemId);
        widget.economy.removeCoins(price);
        widget.onRestoreEnergy(gain);
        if (hGain > 0) {
          widget.onRestoreHunger?.call(hGain);
        }
        _currentEnergy = (_currentEnergy + gain).clamp(0, 100);
        setState(
          () => _status =
              'Enjoyed ${item.name}! (+$gain% Energy${hGain > 0 ? ', +$hGain% Hunger' : ''})',
        );
      }
      widget.onChanged();
    } finally {
      _ordering = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cozy Bistro Menu'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: AppTheme.cozyCard(radius: 16),
            child: Text(
              '⚡ $_currentEnergy%',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: CozyPalette.forestGreen,
                fontSize: 12,
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: AppTheme.cozyCard(radius: 16),
            child: Text(
              '${widget.economy.coins} c',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: CozyPalette.inkDark,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_status != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: AppTheme.cozyCard(radius: 10),
                  child: Text(
                    _status!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: CozyPalette.forestGreen,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _menuIds.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = widget.itemRegistry.itemById(_menuIds[index]);
                  if (item == null) return const SizedBox.shrink();
                  final price = item.buyValue ?? 20;
                  final gain = energyRestoreForItem(item.id);
                  final canAfford = widget.economy.canAfford(price);
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: AppTheme.cozyCard(radius: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: item.iconColor,
                              child: const Icon(
                                Icons.restaurant_menu,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: CozyPalette.inkDark,
                                ),
                              ),
                            ),
                            Text(
                              '$price c • +$gain⚡',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: CozyPalette.honeyGold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: CozyPalette.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: canAfford
                                  ? () => _orderMeal(item.id, eatNow: false)
                                  : null,
                              child: const Text('Pack'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: canAfford
                                  ? () => _orderMeal(item.id, eatNow: true)
                                  : null,
                              child: const Text('Eat Now'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
