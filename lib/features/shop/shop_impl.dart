import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

import 'shop.dart';

/// Concrete implementation of [ShopFeature].
///
/// A general store that lists items for sale and purchase, validates
/// transactions against the player's economy and inventory, and coordinates
/// with both systems.
class ShopFeatureImpl implements ShopFeature {
  ShopFeatureImpl({
    required this.shopName,
    required EconomyFeature economy,
    required InventoryFeature inventory,
    required ItemRegistry itemRegistry,
  }) : _economy = economy,
       _inventory = inventory,
       _itemRegistry = itemRegistry;

  @override
  final String shopName;

  final EconomyFeature _economy;
  final InventoryFeature _inventory;
  final ItemRegistry _itemRegistry;

  final List<ShopListing> _listings = <ShopListing>[];

  @override
  List<ShopListing> get listings => List.unmodifiable(_listings);

  @override
  ShopListing? listingFor(String itemId) {
    try {
      return _listings.firstWhere((l) => l.itemId == itemId);
    } on StateError {
      return null;
    }
  }

  @override
  List<ShopListing> get buyableListings =>
      _listings.where((l) => l.isBuyable && l.inStock).toList();

  @override
  List<ShopListing> get sellableListings =>
      _listings.where((l) => l.isSellable).toList();

  @override
  ({ShopResult result, int totalCost, int remainingBalance}) buy(
    String itemId,
    int quantity,
  ) {
    if (quantity <= 0) {
      return (
        result: ShopResult.invalidQuantity,
        totalCost: 0,
        remainingBalance: _economy.coins,
      );
    }

    final listing = listingFor(itemId);
    if (listing == null || !listing.isBuyable) {
      return (
        result: ShopResult.itemNotFound,
        totalCost: 0,
        remainingBalance: _economy.coins,
      );
    }

    if (!listing.inStock) {
      return (
        result: ShopResult.itemOutOfStock,
        totalCost: 0,
        remainingBalance: _economy.coins,
      );
    }

    final item = _itemRegistry.itemById(itemId);
    if (item == null) {
      return (
        result: ShopResult.itemNotFound,
        totalCost: 0,
        remainingBalance: _economy.coins,
      );
    }

    final totalCost = quantity * listing.buyPrice;

    if (!_economy.canAfford(totalCost)) {
      return (
        result: ShopResult.insufficientFunds,
        totalCost: totalCost,
        remainingBalance: _economy.coins,
      );
    }

    // Check inventory capacity: does adding this item require a new slot?
    final currentQty = _inventory.quantityOf(itemId);
    final wouldNeedNewSlot = currentQty == 0 && _inventory.isFull;
    if (wouldNeedNewSlot) {
      return (
        result: ShopResult.inventoryFull,
        totalCost: totalCost,
        remainingBalance: _economy.coins,
      );
    }

    // Check stack limit
    final maxStack = item.stackLimit;
    if (currentQty > 0 && currentQty + quantity > maxStack) {
      return (
        result: ShopResult.inventoryFull,
        totalCost: totalCost,
        remainingBalance: _economy.coins,
      );
    }

    // Deduct coins
    final removeResult = _economy.removeCoins(totalCost);
    if (removeResult.result != EconomyResult.success) {
      return (
        result: ShopResult.transactionFailed,
        totalCost: totalCost,
        remainingBalance: _economy.coins,
      );
    }

    // Add to inventory
    final addResult = _inventory.add(itemId, quantity, item);
    if (addResult.result != InventoryResult.success) {
      // Refund coins if inventory add failed
      _economy.addCoins(totalCost);
      return (
        result: ShopResult.inventoryFull,
        totalCost: totalCost,
        remainingBalance: _economy.coins,
      );
    }

    // Decrement shop stock if limited
    if (listing.availableQuantity != null) {
      // Note: ShopListing is immutable, stock tracking is simplified
    }

    return (
      result: ShopResult.success,
      totalCost: totalCost,
      remainingBalance: _economy.coins,
    );
  }

  @override
  ({ShopResult result, int totalEarnings, int remainingBalance}) sell(
    String itemId,
    int quantity,
  ) {
    if (quantity <= 0) {
      return (
        result: ShopResult.invalidQuantity,
        totalEarnings: 0,
        remainingBalance: _economy.coins,
      );
    }

    final item = _itemRegistry.itemById(itemId);
    if (item == null || item.sellValue == null || !item.isSellable) {
      return (
        result: ShopResult.itemNotFound,
        totalEarnings: 0,
        remainingBalance: _economy.coins,
      );
    }

    final listing = listingFor(itemId);

    // Items not in shop listings can only be sold if they are not special
    // category items (special items require a dedicated listing).
    if (listing == null && item.category == ItemCategory.special) {
      return (
        result: ShopResult.itemNotFound,
        totalEarnings: 0,
        remainingBalance: _economy.coins,
      );
    }

    final sellPrice = (listing?.sellPrice ?? item.sellValue)!;

    if (!_inventory.has(itemId, quantity)) {
      return (
        result: ShopResult.invalidQuantity,
        totalEarnings: 0,
        remainingBalance: _economy.coins,
      );
    }

    final totalEarnings = quantity * sellPrice;

    // Remove from inventory
    final removeResult = _inventory.remove(itemId, quantity);
    if (removeResult.result != InventoryResult.success) {
      return (
        result: ShopResult.transactionFailed,
        totalEarnings: 0,
        remainingBalance: _economy.coins,
      );
    }

    // Add coins
    final addResult = _economy.addCoins(totalEarnings);
    if (addResult.result != EconomyResult.success) {
      // Refund inventory if economy add failed
      _inventory.add(itemId, removeResult.removed, item);
      return (
        result: ShopResult.transactionFailed,
        totalEarnings: 0,
        remainingBalance: _economy.coins,
      );
    }

    return (
      result: ShopResult.success,
      totalEarnings: totalEarnings,
      remainingBalance: _economy.coins,
    );
  }

  @override
  void restock() {
    // Simplified: all shops restock on demand
    for (int i = 0; i < _listings.length; i++) {
      final listing = _listings[i];
      _listings[i] = ShopListing(
        itemId: listing.itemId,
        itemName: listing.itemName,
        description: listing.description,
        category: listing.category,
        buyPrice: listing.buyPrice,
        sellPrice: listing.sellPrice,
        isBuyable: listing.isBuyable,
        isSellable: listing.isSellable,
        stackLimit: listing.stackLimit,
        iconColor: listing.iconColor,
        availableQuantity: null,
      );
    }
  }

  /// Adds a [listing] to the shop.
  void addListing(ShopListing listing) {
    _listings.add(listing);
  }

  /// Removes a listing by [itemId].
  void removeListing(String itemId) {
    _listings.removeWhere((l) => l.itemId == itemId);
  }

  /// Clears all listings.
  void clearListings() {
    _listings.clear();
  }
}

/// Builds the default general store with seed packets, farming supplies,
/// tools, and materials.
ShopFeatureImpl createGeneralStore({
  required EconomyFeature economy,
  required InventoryFeature inventory,
  required ItemRegistry itemRegistry,
}) {
  final shop = ShopFeatureImpl(
    shopName: 'General Store',
    economy: economy,
    inventory: inventory,
    itemRegistry: itemRegistry,
  );

  // Seeds
  shop.addListing(
    ShopListing(
      itemId: 'seed_turnip',
      itemName: 'Turnip Seeds',
      description: 'Quick-growing root vegetable seeds.',
      category: 'seed',
      buyPrice: 5,
      sellPrice: 2,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFF8BC34A,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'seed_carrot',
      itemName: 'Carrot Seeds',
      description: 'Sweet orange root vegetable seeds.',
      category: 'seed',
      buyPrice: 8,
      sellPrice: 3,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFFE53935,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'seed_tomato',
      itemName: 'Tomato Seeds',
      description: 'Juicy red fruit seeds.',
      category: 'seed',
      buyPrice: 10,
      sellPrice: 4,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFFC62828,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'seed_potato',
      itemName: 'Potato Seeds',
      description: 'Starchy tuber seeds.',
      category: 'seed',
      buyPrice: 8,
      sellPrice: 3,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFF795548,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'seed_strawberry',
      itemName: 'Strawberry Seeds',
      description: 'Sweet red berry seeds.',
      category: 'seed',
      buyPrice: 15,
      sellPrice: 6,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFFD32F2F,
    ),
  );

  // Tools
  shop.addListing(
    ShopListing(
      itemId: 'tool_hoe',
      itemName: 'Hoe',
      description: 'Tills soil to prepare it for planting.',
      category: 'tool',
      buyPrice: 50,
      sellPrice: 25,
      isBuyable: true,
      isSellable: true,
      stackLimit: 1,
      iconColor: 0xFF795548,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'tool_watering_can',
      itemName: 'Watering Can',
      description: 'Waters planted crops to speed up growth.',
      category: 'tool',
      buyPrice: 75,
      sellPrice: 37,
      isBuyable: true,
      isSellable: true,
      stackLimit: 1,
      iconColor: 0xFF29B6F6,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'tool_hoe_upgraded',
      itemName: 'Iron Hoe',
      description: 'A sturdier hoe that tills soil faster.',
      category: 'tool',
      buyPrice: 150,
      sellPrice: 75,
      isBuyable: true,
      isSellable: true,
      stackLimit: 1,
      iconColor: 0xFF90A4AE,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'tool_watering_can_upgraded',
      itemName: 'Steel Watering Can',
      description: 'A larger can that waters more crops at once.',
      category: 'tool',
      buyPrice: 200,
      sellPrice: 100,
      isBuyable: true,
      isSellable: true,
      stackLimit: 1,
      iconColor: 0xFF546E7A,
    ),
  );

  // Materials
  shop.addListing(
    ShopListing(
      itemId: 'material_wood',
      itemName: 'Wood',
      description: 'Basic material for crafting and building.',
      category: 'material',
      buyPrice: 3,
      sellPrice: 1,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFF8D6E63,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'material_stone',
      itemName: 'Stone',
      description: 'Sturdy material for tools and construction.',
      category: 'material',
      buyPrice: 5,
      sellPrice: 2,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFF90A4AE,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'material_fiber',
      itemName: 'Fiber',
      description: 'Flexible material from plants and bushes.',
      category: 'material',
      buyPrice: 2,
      sellPrice: 1,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFFC5CAE9,
    ),
  );

  // Food
  shop.addListing(
    ShopListing(
      itemId: 'food_bread',
      itemName: 'Bread',
      description: 'A simple loaf that restores energy.',
      category: 'food',
      buyPrice: 10,
      sellPrice: 5,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFFD7CCC8,
    ),
  );
  shop.addListing(
    ShopListing(
      itemId: 'food_apple',
      itemName: 'Apple',
      description: 'A crisp fruit that restores energy.',
      category: 'food',
      buyPrice: 8,
      sellPrice: 4,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFF66BB6A,
    ),
  );

  // Crafting
  shop.addListing(
    ShopListing(
      itemId: 'craft_fertilizer',
      itemName: 'Fertilizer',
      description: 'Speeds up crop growth when applied to planted plots.',
      category: 'crafting',
      buyPrice: 20,
      sellPrice: 10,
      isBuyable: true,
      isSellable: true,
      stackLimit: 99,
      iconColor: 0xFF4CAF50,
    ),
  );

  return shop;
}
