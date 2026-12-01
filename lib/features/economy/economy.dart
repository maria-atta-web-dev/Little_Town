library;

import 'transaction.dart';

export 'economy_impl.dart';
export 'transaction.dart';

/// Result of an economy operation.
enum EconomyResult {
  success,
  insufficientFunds,
  itemNotAvailable,
  invalidQuantity,
  transactionFailed,
}

/// Error details for a failed economy operation.
class EconomyError {
  const EconomyError({required this.result, required this.message});

  final EconomyResult result;
  final String message;
}

/// Contract of the economy feature module.
///
/// Manages the player's coin balance, buy/sell transactions, and
/// transaction history. All currency calculations are centralized here
/// to avoid scattering economy logic throughout the UI.
abstract class EconomyFeature {
  /// Current coin balance.
  int get coins;

  /// Whether the player can afford [amount] coins.
  bool canAfford(int amount);

  /// Returns all recorded transactions.
  List<Transaction> get transactions;

  /// Adds [amount] coins to the player's balance.
  ///
  /// Returns [EconomyResult] and the new balance.
  ({EconomyResult result, int newBalance}) addCoins(int amount);

  /// Removes [amount] coins from the player's balance.
  ///
  /// Returns [EconomyResult] and the new balance, or insufficient funds.
  ({EconomyResult result, int newBalance}) removeCoins(int amount);

  /// Buys [quantity] of [itemId] at [unitPrice] each.
  ///
  /// Validates sufficient funds before deducting. Records the transaction.
  ({EconomyResult result, int totalCost, int newBalance}) buyItem(
    String itemId,
    int quantity,
    int unitPrice,
  );

  /// Sells [quantity] of [itemId] at [unitPrice] each.
  ///
  /// Adds coins to the player's balance. Records the transaction.
  ({EconomyResult result, int totalEarnings, int newBalance}) sellItem(
    String itemId,
    int quantity,
    int unitPrice,
  );

  /// Sets the coin balance directly (used for save/load).
  void setCoins(int amount);

  /// Clears all transaction history.
  void clearTransactions();
}
