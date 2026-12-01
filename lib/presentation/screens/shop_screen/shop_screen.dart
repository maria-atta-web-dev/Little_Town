import 'package:flutter/material.dart';

import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/shop/shop.dart';

/// Shop screen showing items for sale and purchase.
///
/// Displays shop listings with item names, descriptions, prices, and buy/sell
/// buttons. Supports buying with quantity confirmation and selling from
/// inventory.
class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.shop,
    required this.inventory,
    required this.itemRegistry,
    required this.economy,
    required this.onClose,
  });

  final ShopFeature shop;
  final InventoryFeature inventory;
  final ItemRegistry itemRegistry;
  final EconomyFeature economy;
  final VoidCallback onClose;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String? _selectedListingId;
  int _buyQuantity = 1;
  String _message = '';

  ShopListing? get _selectedListing {
    if (_selectedListingId == null) {
      return null;
    }
    return widget.shop.listingFor(_selectedListingId!);
  }

  void _selectListing(String? itemId) {
    setState(() {
      _selectedListingId = itemId;
      _buyQuantity = 1;
      _message = '';
    });
  }

  void _increaseQuantity() {
    final listing = _selectedListing;
    if (listing == null) {
      return;
    }
    final maxQty = listing.availableQuantity ?? 99;
    final newQty = (_buyQuantity + 1).clamp(1, maxQty);
    setState(() {
      _buyQuantity = newQty;
    });
  }

  void _decreaseQuantity() {
    setState(() {
      _buyQuantity = (_buyQuantity - 1).clamp(1, 99);
    });
  }

  void _buySelected() {
    final listing = _selectedListing;
    if (listing == null) {
      return;
    }

    final result = widget.shop.buy(listing.itemId, _buyQuantity);

    setState(() {
      switch (result.result) {
        case ShopResult.success:
          _message =
              'Bought ${_buyQuantity}x ${listing.itemName} for ${result.totalCost} coins.';
          _selectedListingId = null;
        case ShopResult.insufficientFunds:
          _message =
              'Not enough coins. Need ${result.totalCost}, have ${widget.economy.coins}.';
        case ShopResult.inventoryFull:
          _message = 'Inventory is full.';
        case ShopResult.itemOutOfStock:
          _message = 'Item is out of stock.';
        case ShopResult.invalidQuantity:
          _message = 'Invalid quantity.';
        case ShopResult.itemNotFound:
          _message = 'Item not found.';
        case ShopResult.transactionFailed:
          _message = 'Transaction failed.';
      }
    });
  }

  void _sellSelected() {
    final listing = _selectedListing;
    if (listing == null || !listing.isSellable) {
      return;
    }

    final item = widget.itemRegistry.itemById(listing.itemId);
    if (item == null) {
      return;
    }

    final quantity = widget.inventory.quantityOf(listing.itemId);
    if (quantity <= 0) {
      setState(() {
        _message = 'You do not have any ${listing.itemName} to sell.';
      });
      return;
    }

    final result = widget.shop.sell(listing.itemId, quantity);

    setState(() {
      switch (result.result) {
        case ShopResult.success:
          _message =
              'Sold ${quantity}x ${listing.itemName} for ${result.totalEarnings} coins.';
          _selectedListingId = null;
        case ShopResult.insufficientFunds:
        case ShopResult.inventoryFull:
        case ShopResult.itemOutOfStock:
        case ShopResult.invalidQuantity:
        case ShopResult.itemNotFound:
        case ShopResult.transactionFailed:
          _message = 'Sell failed.';
      }
    });
  }

  Widget _buildListingItem(ShopListing listing) {
    final item = widget.itemRegistry.itemById(listing.itemId);
    final isSelected = _selectedListingId == listing.itemId;
    final quantityOwned = widget.inventory.quantityOf(listing.itemId);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? Colors.green.withValues(alpha: 0.2)
            : Colors.black.withValues(alpha: 0.2),
        border: Border.all(
          color: isSelected
              ? Colors.green
              : Colors.white.withValues(alpha: 0.3),
          width: 2,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: (item != null ? item.iconColor : Colors.white).withValues(
              alpha: 0.8,
            ),
            shape: BoxShape.circle,
          ),
          child: Icon(_iconForListing(listing), color: Colors.white, size: 20),
        ),
        title: Text(
          listing.itemName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              listing.description,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                Text(
                  '${listing.buyPrice} coins',
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (listing.sellPrice > 0) ...[
                  const SizedBox(width: 12),
                  Text(
                    'Sell: ${listing.sellPrice}',
                    style: TextStyle(
                      color: Colors.green.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(width: 12),
                if (listing.availableQuantity != null)
                  Text(
                    'Stock: ${listing.availableQuantity}',
                    style: TextStyle(
                      color: listing.inStock
                          ? Colors.white.withValues(alpha: 0.6)
                          : Colors.red,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
            if (quantityOwned > 0)
              Text(
                'Owned: $quantityOwned',
                style: TextStyle(
                  color: Colors.cyan.withValues(alpha: 0.8),
                  fontSize: 11,
                ),
              ),
          ],
        ),
        onTap: () => _selectListing(listing.itemId),
      ),
    );
  }

  IconData _iconForListing(ShopListing listing) {
    switch (listing.category) {
      case 'seed':
        return Icons.grass;
      case 'tool':
        return Icons.build;
      case 'material':
        return Icons.inventory_2;
      case 'food':
        return Icons.restaurant;
      case 'crafting':
        return Icons.settings;
      default:
        return Icons.inventory;
    }
  }

  @override
  Widget build(BuildContext context) {
    final listing = _selectedListing;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.shop.shopName),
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
          Expanded(
            child: ListView.builder(
              itemCount: widget.shop.listings.length,
              itemBuilder: (context, index) {
                return _buildListingItem(widget.shop.listings[index]);
              },
            ),
          ),
          if (listing != null) _buildPurchasePanel(listing),
        ],
      ),
    );
  }

  Widget _buildPurchasePanel(ShopListing listing) {
    final quantityOwned = widget.inventory.quantityOf(listing.itemId);
    final totalCost = listing.buyPrice * _buyQuantity;
    final canAfford = widget.economy.canAfford(totalCost);
    final canSell = listing.isSellable && quantityOwned > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.black.withValues(alpha: 0.2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            listing.itemName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            listing.description,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (listing.isBuyable) ...[
                IconButton(
                  icon: const Icon(Icons.remove, color: Colors.white),
                  onPressed: _buyQuantity > 1 ? _decreaseQuantity : null,
                ),
                Text(
                  '$_buyQuantity',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, color: Colors.white),
                  onPressed: () {
                    final maxQty = listing.availableQuantity ?? 99;
                    if (_buyQuantity < maxQty) {
                      _increaseQuantity();
                    }
                  },
                ),
                const SizedBox(width: 16),
                Text(
                  'Total: $totalCost coins',
                  style: TextStyle(
                    color: canAfford ? Colors.amber : Colors.red,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (listing.isBuyable) ...[
                Expanded(
                  child: ElevatedButton(
                    onPressed: canAfford ? _buySelected : null,
                    child: const Text('Buy'),
                  ),
                ),
              ],
              if (canSell) ...[
                if (listing.isBuyable) const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _sellSelected,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Sell All'),
                  ),
                ),
              ],
            ],
          ),
          if (_message.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _message,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
