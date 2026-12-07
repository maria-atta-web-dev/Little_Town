import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/inventory/item.dart';

/// Market Stall screen where the player sells crops, animal products, fish,
/// and crafted goods with quantity selection and confirmation.
class MarketScreen extends StatefulWidget {
  const MarketScreen({
    super.key,
    required this.economy,
    required this.selling,
    required this.onSold,
    required this.onClose,
  });

  final EconomyFeature economy;
  final SellingFeature selling;
  final void Function(String itemId, int quantity, int earnings) onSold;
  final VoidCallback onClose;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final Map<String, int> _selectedQuantities = <String, int>{};
  String? _status;
  bool _sellingNow = false;

  int _qtyFor(SellableItem item) {
    return (_selectedQuantities[item.itemId] ?? 1).clamp(1, item.quantity);
  }

  Future<void> _confirmAndSell(SellableItem item) async {
    if (_sellingNow) return;
    _sellingNow = true;
    try {
      final qty = _qtyFor(item);
      final total = item.sellPrice * qty;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Market Sale'),
          content: Text(
            'Sell $qty x ${item.itemName} for $total coins?',
            style: const TextStyle(color: CozyPalette.inkDark),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm Sale'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      final res = widget.selling.sell(item.itemId, qty);
      if (res.result == SellResult.success) {
        widget.onSold(item.itemId, qty, res.totalEarnings);
        setState(() {
          _selectedQuantities.remove(item.itemId);
          _status =
              'Sold $qty x ${item.itemName} for +${res.totalEarnings} coins!';
        });
      } else {
        setState(() => _status = 'Could not sell ${item.itemName}.');
      }
    } finally {
      _sellingNow = false;
    }
  }

  IconData _iconForItem(SellableItem item) {
    if (item.itemId.startsWith('animal_product_') ||
        item.itemId == 'packaged_wool') {
      return Icons.egg_outlined;
    }
    if (item.itemId.startsWith('fish_')) {
      return Icons.set_meal_outlined;
    }
    if (item.itemId.startsWith('fruit_') || item.itemId == 'food_apple') {
      return Icons.local_florist_outlined;
    }
    switch (item.itemCategory) {
      case ItemCategory.crop:
        return Icons.eco_outlined;
      case ItemCategory.food:
        return Icons.restaurant_outlined;
      case ItemCategory.crafting:
        return Icons.handyman_outlined;
      case ItemCategory.material:
        return Icons.inventory_2_outlined;
      case ItemCategory.seed:
      case ItemCategory.tool:
      case ItemCategory.special:
        return Icons.sell_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.selling.sellableItems;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Town Market Stall'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: AppTheme.cozyCard(radius: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on,
                  color: CozyPalette.honeyGold,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  '${widget.economy.coins}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: CozyPalette.inkDark,
                  ),
                ),
              ],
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
              child: items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          "You don't have any sellable products yet. Harvest crops or collect animal products first!",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: CozyPalette.inkMuted),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final qty = _qtyFor(item);
                        final earnings = qty * item.sellPrice;
                        final badgeColor = item.iconColor != null
                            ? Color(item.iconColor!)
                            : CozyPalette.meadowGreen;
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: AppTheme.cozyCard(radius: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: badgeColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white70,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Icon(
                                      _iconForItem(item),
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.itemName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: CozyPalette.inkDark,
                                          ),
                                        ),
                                        Text(
                                          'Available: ${item.quantity} • ${item.sellPrice} c each',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: CozyPalette.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'Total: $earnings c',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: CozyPalette.honeyGold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 4,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                alignment: WrapAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                        ),
                                        onPressed: !_sellingNow && qty > 1
                                            ? () => setState(
                                                () =>
                                                    _selectedQuantities[item
                                                            .itemId] =
                                                        qty - 1,
                                              )
                                            : null,
                                      ),
                                      Text(
                                        '$qty',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                        onPressed:
                                            !_sellingNow && qty < item.quantity
                                            ? () => setState(
                                                () =>
                                                    _selectedQuantities[item
                                                            .itemId] =
                                                        qty + 1,
                                              )
                                            : null,
                                      ),
                                      TextButton(
                                        onPressed: !_sellingNow
                                            ? () => setState(
                                                () =>
                                                    _selectedQuantities[item
                                                            .itemId] =
                                                        item.quantity,
                                              )
                                            : null,
                                        child: const Text('Max'),
                                      ),
                                    ],
                                  ),
                                  ElevatedButton(
                                    onPressed: _sellingNow
                                        ? null
                                        : () => _confirmAndSell(item),
                                    child: Text('Sell $qty (+$earnings c)'),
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
