import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Inventory screen showing items in a grid with high-contrast details and
/// selling actions.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({
    super.key,
    required this.inventory,
    required this.itemRegistry,
    required this.economy,
    required this.selling,
    required this.onClose,
    this.onEatFood,
  });

  final InventoryFeature inventory;
  final ItemRegistry itemRegistry;
  final EconomyFeature economy;
  final SellingFeature selling;
  final VoidCallback onClose;
  final String? Function(String itemId)? onEatFood;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  ItemCategory? _selectedCategory;
  String? _selectedItemId;
  bool _eating = false;

  List<ItemCategory> get _categories => ItemCategory.values;

  List<InventorySlot> get _filteredSlots {
    final slots = widget.inventory.slots;
    if (_selectedCategory == null) {
      return slots;
    }
    return slots.where((slot) {
      final item = widget.itemRegistry.itemById(slot.itemId);
      return item != null && item.category == _selectedCategory;
    }).toList();
  }

  void _selectItem(String? itemId) {
    setState(() {
      _selectedItemId = itemId;
    });
  }

  void _sellSelected() {
    if (_selectedItemId == null) {
      return;
    }

    final sellable = widget.selling.sellableFor(_selectedItemId!);
    if (sellable == null) {
      return;
    }

    final result = widget.selling.sell(_selectedItemId!, sellable.quantity);

    setState(() {
      if (result.result == SellResult.success) {
        _selectedItemId = null;
      }
    });
  }

  void _eatSelected() {
    if (_eating) return;
    final itemId = _selectedItemId;
    if (itemId == null || widget.onEatFood == null) return;
    _eating = true;
    try {
      final msg = widget.onEatFood!(itemId);
      setState(() {
        if (!widget.inventory.has(itemId, 1)) {
          _selectedItemId = null;
        }
      });
      if (msg != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
        );
      }
    } finally {
      _eating = false;
    }
  }

  IconData _iconForCategory(ItemCategory category) {
    switch (category) {
      case ItemCategory.seed:
        return Icons.grass;
      case ItemCategory.crop:
        return Icons.agriculture;
      case ItemCategory.tool:
        return Icons.build;
      case ItemCategory.material:
        return Icons.inventory_2;
      case ItemCategory.food:
        return Icons.restaurant;
      case ItemCategory.crafting:
        return Icons.settings;
      case ItemCategory.special:
        return Icons.star;
    }
  }

  InventorySlot? _findSelectedSlot(List<InventorySlot> slots, Item? item) {
    if (item == null) return null;
    for (final slot in slots) {
      if (slot.itemId == item.id) return slot;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final slots = _filteredSlots;
    final selectedItem = _selectedItemId != null
        ? widget.itemRegistry.itemById(_selectedItemId!)
        : null;
    final selectedSlot = _findSelectedSlot(slots, selectedItem);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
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
                const SizedBox(width: 5),
                Text(
                  '${widget.economy.coins}',
                  style: const TextStyle(
                    fontSize: 15,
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
            _buildCategoryFilter(),
            Expanded(child: _buildInventoryGrid(slots)),
            _buildDetailsPanel(selectedItem, selectedSlot),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(selectedItem, selectedSlot),
    );
  }

  Widget _buildCategoryFilter() {
    return Container(
      height: 52,
      decoration: const BoxDecoration(
        color: CozyPalette.warmSand,
        border: Border(bottom: BorderSide(color: CozyPalette.sandBorder)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        children: [
          _buildCategoryChip(null, 'All'),
          for (final category in _categories)
            _buildCategoryChip(category, _categoryLabel(category)),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(ItemCategory? category, String label) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedCategory = selected ? category : null;
            _selectedItemId = null;
          });
        },
        backgroundColor: CozyPalette.cardCream,
        selectedColor: CozyPalette.meadowGreen,
        checkmarkColor: Colors.white,
        side: BorderSide(
          color: isSelected ? CozyPalette.forestGreen : CozyPalette.sandBorder,
        ),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : CozyPalette.inkDark,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }

  String _categoryLabel(ItemCategory category) {
    switch (category) {
      case ItemCategory.seed:
        return 'Seeds';
      case ItemCategory.crop:
        return 'Crops';
      case ItemCategory.tool:
        return 'Tools';
      case ItemCategory.material:
        return 'Materials';
      case ItemCategory.food:
        return 'Food';
      case ItemCategory.crafting:
        return 'Crafting';
      case ItemCategory.special:
        return 'Special';
    }
  }

  Widget _buildInventoryGrid(List<InventorySlot> slots) {
    if (slots.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: CozyPalette.inkMuted.withValues(alpha: 0.45),
            ),
            const SizedBox(height: 12),
            const Text(
              'Inventory is empty',
              style: TextStyle(
                color: CozyPalette.inkMuted,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560
            ? 5
            : (constraints.maxWidth >= 420 ? 4 : 3);
        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            childAspectRatio: 0.9,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: slots.length,
          itemBuilder: (context, index) {
            final slot = slots[index];
            final item = widget.itemRegistry.itemById(slot.itemId);
            final isSelected = _selectedItemId == slot.itemId;

            return GestureDetector(
              onTap: () => _selectItem(item != null ? slot.itemId : null),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                decoration: AppTheme.cozyCard(selected: isSelected, radius: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: item?.iconColor ?? Colors.grey,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white70,
                              width: 1.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x26000000),
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            _iconForCategory(
                              item?.category ?? ItemCategory.special,
                            ),
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item?.name ?? AppTheme.formatDisplayId(slot.itemId),
                      style: const TextStyle(
                        color: CozyPalette.inkDark,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (slot.quantity > 1)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: CozyPalette.warmSand,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: CozyPalette.sandBorder),
                        ),
                        child: Text(
                          '${slot.quantity}',
                          style: const TextStyle(
                            color: CozyPalette.forestGreen,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailsPanel(Item? item, InventorySlot? slot) {
    if (item == null || slot == null) {
      return Container(
        height: 112,
        width: double.infinity,
        decoration: const BoxDecoration(
          color: CozyPalette.warmSand,
          border: Border(top: BorderSide(color: CozyPalette.sandBorder)),
        ),
        child: const Center(
          child: Text(
            'Select an item to view details',
            style: TextStyle(color: CozyPalette.inkMuted, fontSize: 14),
          ),
        ),
      );
    }

    final isSellable = item.canSell;
    final quantity = slot.quantity;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: CozyPalette.cardCream,
        border: Border(top: BorderSide(color: CozyPalette.sandBorder)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.iconColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _iconForCategory(item.category),
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        color: CozyPalette.inkDark,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_categoryLabel(item.category)}  •  Qty: $quantity',
                      style: const TextStyle(
                        color: CozyPalette.inkMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.description,
            style: const TextStyle(color: CozyPalette.inkMuted, fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (isSellable) ...[
            const SizedBox(height: 6),
            Text(
              'Sell price: ${item.sellValue} coins each',
              style: const TextStyle(
                color: CozyPalette.honeyGold,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomBar(Item? item, InventorySlot? slot) {
    if (item == null || slot == null) {
      return const SizedBox.shrink();
    }

    final isSellable = item.canSell;
    final energyGain = energyRestoreForItem(item.id);
    final canEat = widget.onEatFood != null && energyGain > 0;
    if (!isSellable && !canEat) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      top: false,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        color: CozyPalette.cardCream,
        child: Row(
          children: [
            if (canEat)
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.restaurant, size: 18),
                  label: Text('Eat (+$energyGain)'),
                  onPressed: _eatSelected,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CozyPalette.meadowGreen,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            if (canEat && isSellable) const SizedBox(width: 10),
            if (isSellable)
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.sell, size: 18),
                  label: const Text('Sell All'),
                  onPressed: _sellSelected,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CozyPalette.honeyGold,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
