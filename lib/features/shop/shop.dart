library;

export 'shop_impl.dart';

/// A single item available for sale in a shop.
class ShopListing {
  const ShopListing({
    required this.itemId,
    required this.itemName,
    required this.description,
    required this.category,
    required this.buyPrice,
    required this.sellPrice,
    required this.isBuyable,
    required this.isSellable,
    this.stackLimit = 99,
    this.iconColor,
    this.availableQuantity,
  });

  /// The item id.
  final String itemId;

  /// The item display name.
  final String itemName;

  /// The item description.
  final String description;

  /// The item category.
  final String category;

  /// Price in coins to buy one unit.
  final int buyPrice;

  /// Price in coins received when selling one unit.
  final int sellPrice;

  /// Whether the player can buy this item.
  final bool isBuyable;

  /// Whether the player can sell this item to the shop.
  final bool isSellable;

  /// Maximum quantity per stack.
  final int stackLimit;

  /// Color used for the item icon.
  final int? iconColor;

  /// Available quantity in the shop, or null for unlimited.
  final int? availableQuantity;

  /// Whether the item is in stock.
  bool get inStock => availableQuantity == null || availableQuantity! > 0;
}

/// Result of a shop operation.
enum ShopResult {
  success,
  insufficientFunds,
  inventoryFull,
  itemOutOfStock,
  invalidQuantity,
  itemNotFound,
  transactionFailed,
}

/// Error details for a failed shop operation.
class ShopError {
  const ShopError({required this.result, required this.message});

  final ShopResult result;
  final String message;
}

/// Contract of the shop feature module.
///
/// Manages shop listings, buying items from the shop, and validating
/// purchases against the player's funds and inventory capacity.
abstract class ShopFeature {
  /// The name of this shop.
  String get shopName;

  /// All items currently listed in the shop.
  List<ShopListing> get listings;

  /// Returns the listing for [itemId], or null if not found.
  ShopListing? listingFor(String itemId);

  /// Returns all buyable listings.
  List<ShopListing> get buyableListings;

  /// Returns all sellable listings.
  List<ShopListing> get sellableListings;

  /// Attempts to buy [quantity] of [itemId] from the shop.
  ///
  /// Validates funds, stock, and inventory capacity before completing.
  ({ShopResult result, int totalCost, int remainingBalance}) buy(
    String itemId,
    int quantity,
  );

  /// Attempts to sell [quantity] of [itemId] to the shop.
  ///
  /// Validates inventory quantity before completing.
  ({ShopResult result, int totalEarnings, int remainingBalance}) sell(
    String itemId,
    int quantity,
  );

  /// Refreshes the shop inventory (restocks items).
  void restock();
}
