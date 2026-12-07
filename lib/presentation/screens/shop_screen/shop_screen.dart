import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/shop/shop.dart';

/// General store screen with high-contrast cards, responsive purchase panel,
/// and buy/sell validation.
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
    if (listing == null) return;
    final maxQty = listing.availableQuantity ?? 99;
    setState(() {
      _buyQuantity = (_buyQuantity + 1).clamp(1, maxQty);
    });
  }

  void _decreaseQuantity() {
    setState(() {
      _buyQuantity = (_buyQuantity - 1).clamp(1, 99);
    });
  }

  void _buySelected() {
    final listing = _selectedListing;
    if (listing == null) return;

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
    if (listing == null || !listing.isSellable) return;

    final quantity = widget.inventory.quantityOf(listing.itemId);
    if (quantity <= 0) {
      setState(() {
        _message = 'You do not have any ${listing.itemName} to sell.';
      });
      return;
    }

    final result = widget.shop.sell(listing.itemId, quantity);

    setState(() {
      if (result.result == ShopResult.success) {
        _message =
            'Sold ${quantity}x ${listing.itemName} for ${result.totalEarnings} coins.';
        _selectedListingId = null;
      } else {
        _message = 'Sell failed.';
      }
    });
  }

  Widget _buildListingItem(ShopListing listing) {
    final item = widget.itemRegistry.itemById(listing.itemId);
    final isSelected = _selectedListingId == listing.itemId;
    final quantityOwned = widget.inventory.quantityOf(listing.itemId);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      decoration: AppTheme.cozyCard(selected: isSelected, radius: 12),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: item != null ? item.iconColor : Colors.grey,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Icon(_iconForListing(listing), color: Colors.white, size: 20),
        ),
        title: Text(
          listing.itemName,
          style: const TextStyle(
            color: CozyPalette.inkDark,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              listing.description,
              style: const TextStyle(color: CozyPalette.inkMuted, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 10,
              children: [
                Text(
                  'Buy: ${listing.buyPrice} coins',
                  style: const TextStyle(
                    color: CozyPalette.honeyGold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (listing.isSellable &&
                    listing.sellPrice > 0 &&
                    (item == null || item.canSell))
                  Text(
                    'Sell: ${listing.sellPrice}',
                    style: const TextStyle(
                      color: CozyPalette.forestGreen,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (quantityOwned > 0)
                  Text(
                    'Owned: $quantityOwned',
                    style: const TextStyle(
                      color: CozyPalette.timberBrown,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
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
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: CozyPalette.cardCream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CozyPalette.sandBorder),
            ),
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
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: widget.shop.listings.length,
                itemBuilder: (context, index) {
                  return _buildListingItem(widget.shop.listings[index]);
                },
              ),
            ),
            if (listing != null) _buildPurchasePanel(listing),
          ],
        ),
      ),
    );
  }

  Widget _buildPurchasePanel(ShopListing listing) {
    final quantityOwned = widget.inventory.quantityOf(listing.itemId);
    final totalCost = listing.buyPrice * _buyQuantity;
    final canAfford = widget.economy.canAfford(totalCost);
    final item = widget.itemRegistry.itemById(listing.itemId);
    final canSell =
        listing.isSellable &&
        (item == null || item.canSell) &&
        quantityOwned > 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: CozyPalette.cardCream,
        border: Border(top: BorderSide(color: CozyPalette.sandBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            listing.itemName,
            style: const TextStyle(
              color: CozyPalette.inkDark,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (listing.isBuyable)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  icon: const Icon(Icons.remove, color: CozyPalette.inkDark),
                  onPressed: _buyQuantity > 1 ? _decreaseQuantity : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '$_buyQuantity',
                    style: const TextStyle(
                      color: CozyPalette.inkDark,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  icon: const Icon(Icons.add, color: CozyPalette.inkDark),
                  onPressed: () {
                    final maxQty = listing.availableQuantity ?? 99;
                    if (_buyQuantity < maxQty) {
                      _increaseQuantity();
                    }
                  },
                ),
                const SizedBox(width: 12),
                Text(
                  'Total: $totalCost coins',
                  style: TextStyle(
                    color: canAfford
                        ? CozyPalette.honeyGold
                        : const Color(0xFFC62828),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (listing.isBuyable)
                Expanded(
                  child: ElevatedButton(
                    onPressed: canAfford ? _buySelected : null,
                    child: const Text('Buy'),
                  ),
                ),
              if (canSell) ...[
                if (listing.isBuyable) const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _sellSelected,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CozyPalette.honeyGold,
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
            Text(
              _message,
              style: const TextStyle(color: CozyPalette.inkMuted, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
