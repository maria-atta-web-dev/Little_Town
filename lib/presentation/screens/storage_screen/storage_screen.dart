import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/storage/storage.dart';

/// Cozy farm storage screen for transferring items between the Farm Chest and
/// the player's bag, including items deposited by hired workers.
class StorageScreen extends StatefulWidget {
  const StorageScreen({
    super.key,
    required this.storage,
    required this.inventory,
    required this.itemRegistry,
    required this.onChanged,
    required this.onClose,
  });

  final FarmStorageFeature storage;
  final InventoryFeature inventory;
  final ItemRegistry itemRegistry;
  final VoidCallback onChanged;
  final VoidCallback onClose;

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  bool _viewingStorage = true;
  ItemCategory? _selectedCategory;
  String? _statusMessage;

  List<({String itemId, int quantity})> get _visibleItems {
    final raw = _viewingStorage
        ? widget.storage.items.entries
              .map((e) => (itemId: e.key, quantity: e.value))
              .toList()
        : widget.inventory.slots
              .map((s) => (itemId: s.itemId, quantity: s.quantity))
              .toList();
    raw.sort((a, b) => a.itemId.compareTo(b.itemId));
    if (_selectedCategory == null) return raw;
    return raw.where((entry) {
      final def = widget.itemRegistry.itemById(entry.itemId);
      return def != null && def.category == _selectedCategory;
    }).toList();
  }

  void _transfer(String itemId, int quantity) {
    final result = _viewingStorage
        ? widget.storage.withdrawToInventory(
            widget.inventory,
            itemId,
            quantity,
            widget.itemRegistry,
          )
        : widget.storage.depositFromInventory(
            widget.inventory,
            itemId,
            quantity,
          );
    final label =
        widget.itemRegistry.itemById(itemId)?.name ??
        AppTheme.formatDisplayId(itemId);
    setState(() {
      _statusMessage = switch (result) {
        StorageTransferResult.success =>
          _viewingStorage
              ? 'Moved $quantity x $label to your Bag.'
              : 'Stored $quantity x $label in Farm Storage.',
        StorageTransferResult.inventoryFull => 'Your Bag is full!',
        StorageTransferResult.insufficientItems => 'Not enough $label.',
        StorageTransferResult.invalidQuantity => 'Invalid quantity.',
      };
    });
    if (result == StorageTransferResult.success) {
      widget.onChanged();
    }
  }

  void _collectAllProducts() {
    final entries = widget.storage.items.entries.toList();
    int movedTypes = 0;
    for (final entry in entries) {
      final res = widget.storage.withdrawToInventory(
        widget.inventory,
        entry.key,
        entry.value,
        widget.itemRegistry,
      );
      if (res == StorageTransferResult.success) {
        movedTypes++;
      }
    }
    setState(() {
      _statusMessage = movedTypes > 0
          ? 'Collected $movedTypes item stack(s) into your Bag.'
          : 'No items moved (storage empty or Bag full).';
    });
    if (movedTypes > 0) {
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = _visibleItems;
    return Scaffold(
      appBar: AppBar(
        title: Text('Farm Storage (${widget.storage.totalItemCount})'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
        actions: [
          if (_viewingStorage && widget.storage.totalItemCount > 0)
            TextButton.icon(
              onPressed: _collectAllProducts,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Take All'),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Text(
                        'In Storage (${widget.storage.totalItemCount})',
                      ),
                      selected: _viewingStorage,
                      onSelected: (_) => setState(() => _viewingStorage = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: Text(
                        'In Bag (${widget.inventory.occupiedSlotCount})',
                      ),
                      selected: !_viewingStorage,
                      onSelected: (_) =>
                          setState(() => _viewingStorage = false),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _categoryChip(null, 'All'),
                  _categoryChip(ItemCategory.crop, 'Crops'),
                  _categoryChip(ItemCategory.food, 'Food'),
                  _categoryChip(ItemCategory.seed, 'Seeds'),
                  _categoryChip(ItemCategory.material, 'Materials'),
                  _categoryChip(ItemCategory.crafting, 'Craft'),
                ],
              ),
            ),
            if (_statusMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: AppTheme.cozyCard(radius: 10),
                  child: Text(
                    _statusMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: CozyPalette.forestGreen,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: entries.isEmpty
                  ? Center(
                      child: Text(
                        _viewingStorage
                            ? 'Farm Storage is empty.\nHired workers deposit harvests here!'
                            : 'No items in your Bag for this category.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CozyPalette.inkMuted,
                          fontSize: 14,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final item = widget.itemRegistry.itemById(entry.itemId);
                        final name =
                            item?.name ??
                            AppTheme.formatDisplayId(entry.itemId);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: AppTheme.cozyCard(radius: 12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor:
                                    item?.iconColor ?? CozyPalette.warmSand,
                                child: Text(
                                  '${entry.quantity}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: CozyPalette.inkDark,
                                      ),
                                    ),
                                    Text(
                                      'Qty: ${entry.quantity}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: CozyPalette.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => _transfer(entry.itemId, 1),
                                child: Text(
                                  _viewingStorage ? 'Take 1' : 'Store 1',
                                ),
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton(
                                onPressed: () =>
                                    _transfer(entry.itemId, entry.quantity),
                                child: const Text('All'),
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

  Widget _categoryChip(ItemCategory? cat, String label) {
    final selected = _selectedCategory == cat;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _selectedCategory = cat),
      ),
    );
  }
}
