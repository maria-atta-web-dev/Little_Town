import 'package:flutter/material.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Inventory screen showing items in a grid with details and actions.
///
/// Displays all inventory items as slots with icons, quantities, and
/// descriptions. Supports category filtering, item selection, and selling.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({
    super.key,
    required this.inventory,
    required this.itemRegistry,
    required this.economy,
    required this.selling,
    required this.onClose,
  });

  final InventoryFeature inventory;
  final ItemRegistry itemRegistry;
  final EconomyFeature economy;
  final SellingFeature selling;
  final VoidCallback onClose;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  ItemCategory? _selectedCategory;
  String? _selectedItemId;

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

    final quantity = sellable.quantity;
    final result = widget.selling.sell(_selectedItemId!, quantity);

    setState(() {
      switch (result.result) {
        case SellResult.success:
          _selectedItemId = null;
        case SellResult.insufficientQuantity:
        case SellResult.itemNotSellable:
        case SellResult.itemNotFound:
        case SellResult.invalidQuantity:
          break;
      }
    });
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

  @override
  Widget build(BuildContext context) {
    final slots = _filteredSlots;
    final selectedItem = _selectedItemId != null
        ? widget.itemRegistry.itemById(_selectedItemId!)
        : null;
    final selectedSlot = selectedItem != null
        ? slots.firstWhere(
            (s) => s.itemId == selectedItem.id,
            orElse: () => throw StateError('not found'),
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.monetization_on, color: Colors.amber),
                const SizedBox(width: 6),
                Text(
                  '${widget.economy.coins}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildCategoryFilter(),
          Expanded(child: _buildInventoryGrid(slots)),
          _buildDetailsPanel(selectedItem, selectedSlot),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(selectedItem, selectedSlot),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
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
        backgroundColor: Colors.black.withValues(alpha: 0.2),
        selectedColor: Colors.green.withValues(alpha: 0.4),
        checkmarkColor: Colors.white,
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
              Icons.inventory_outlined,
              size: 64,
              color: Colors.grey.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'Inventory is empty',
              style: TextStyle(
                color: Colors.grey.withValues(alpha: 0.6),
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 0.85,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: slots.length,
      itemBuilder: (context, index) {
        final slot = slots[index];
        final item = widget.itemRegistry.itemById(slot.itemId);
        final isSelected = _selectedItemId == slot.itemId;

        return GestureDetector(
          onTap: () => _selectItem(item != null ? slot.itemId : null),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.green.withValues(alpha: 0.3)
                  : Colors.black.withValues(alpha: 0.3),
              border: Border.all(
                color: isSelected
                    ? Colors.green
                    : Colors.white.withValues(alpha: 0.3),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: (item?.iconColor ?? Colors.white).withValues(
                          alpha: 0.8,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _iconForCategory(
                          item?.category ?? ItemCategory.special,
                        ),
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item?.name ?? slot.itemId,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (slot.quantity > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${slot.quantity}',
                      style: const TextStyle(
                        color: Colors.amber,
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
  }

  Widget _buildDetailsPanel(Item? item, InventorySlot? slot) {
    if (item == null) {
      return Container(
        height: 140,
        color: Colors.black.withValues(alpha: 0.1),
        child: const Center(
          child: Text(
            'Select an item to view details',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ),
      );
    }

    final isSellable = item.isSellable && item.sellValue != null;
    final quantity = slot?.quantity ?? 0;

    return Container(
      height: 140,
      color: Colors.black.withValues(alpha: 0.2),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: item.iconColor.withValues(alpha: 0.8),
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
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_categoryLabel(item.category)}  •  Qty: $quantity',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (isSellable) ...[
              const SizedBox(height: 8),
              Text(
                'Sell price: ${item.sellValue} coins each',
                style: const TextStyle(
                  color: Colors.amber,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(Item? item, InventorySlot? slot) {
    if (item == null || slot == null) {
      return const SizedBox.shrink();
    }

    final isSellable = item.isSellable && item.sellValue != null;

    return Container(
      height: 56,
      color: Colors.black.withValues(alpha: 0.3),
      child: Row(
        children: [
          if (isSellable) ...[
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.sell, size: 20),
                label: const Text('Sell All'),
                onPressed: _sellSelected,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.black,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
