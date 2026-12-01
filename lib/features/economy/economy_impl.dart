import 'economy.dart';

/// Concrete implementation of [EconomyFeature].
///
/// Manages the player's coin balance with centralized buy/sell logic,
/// transaction history, and save/load support.
class EconomyFeatureImpl implements EconomyFeature {
  EconomyFeatureImpl({this.initialCoins = 100});

  final int initialCoins;

  int _coins = 0;
  final List<Transaction> _transactions = <Transaction>[];

  int _transactionCounter = 0;

  @override
  int get coins => _coins;

  @override
  bool canAfford(int amount) => _coins >= amount;

  @override
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  @override
  ({EconomyResult result, int newBalance}) addCoins(int amount) {
    if (amount <= 0) {
      return (result: EconomyResult.invalidQuantity, newBalance: _coins);
    }

    _coins += amount;
    return (result: EconomyResult.success, newBalance: _coins);
  }

  @override
  ({EconomyResult result, int newBalance}) removeCoins(int amount) {
    if (amount <= 0) {
      return (result: EconomyResult.invalidQuantity, newBalance: _coins);
    }

    if (_coins < amount) {
      return (result: EconomyResult.insufficientFunds, newBalance: _coins);
    }

    _coins -= amount;
    return (result: EconomyResult.success, newBalance: _coins);
  }

  @override
  ({EconomyResult result, int totalCost, int newBalance}) buyItem(
    String itemId,
    int quantity,
    int unitPrice,
  ) {
    if (quantity <= 0) {
      return (
        result: EconomyResult.invalidQuantity,
        totalCost: 0,
        newBalance: _coins,
      );
    }

    if (unitPrice < 0) {
      return (
        result: EconomyResult.invalidQuantity,
        totalCost: 0,
        newBalance: _coins,
      );
    }

    final totalCost = quantity * unitPrice;

    if (_coins < totalCost) {
      return (
        result: EconomyResult.insufficientFunds,
        totalCost: totalCost,
        newBalance: _coins,
      );
    }

    _coins -= totalCost;
    _recordTransaction(
      type: TransactionType.buy,
      itemId: itemId,
      quantity: quantity,
      unitPrice: unitPrice,
      totalAmount: totalCost,
    );

    return (
      result: EconomyResult.success,
      totalCost: totalCost,
      newBalance: _coins,
    );
  }

  @override
  ({EconomyResult result, int totalEarnings, int newBalance}) sellItem(
    String itemId,
    int quantity,
    int unitPrice,
  ) {
    if (quantity <= 0) {
      return (
        result: EconomyResult.invalidQuantity,
        totalEarnings: 0,
        newBalance: _coins,
      );
    }

    if (unitPrice < 0) {
      return (
        result: EconomyResult.invalidQuantity,
        totalEarnings: 0,
        newBalance: _coins,
      );
    }

    final totalEarnings = quantity * unitPrice;

    _coins += totalEarnings;
    _recordTransaction(
      type: TransactionType.sell,
      itemId: itemId,
      quantity: quantity,
      unitPrice: unitPrice,
      totalAmount: totalEarnings,
    );

    return (
      result: EconomyResult.success,
      totalEarnings: totalEarnings,
      newBalance: _coins,
    );
  }

  @override
  void setCoins(int amount) {
    _coins = amount < 0 ? 0 : amount;
  }

  @override
  void clearTransactions() {
    _transactions.clear();
    _transactionCounter = 0;
  }

  /// Initializes the economy with the starting coin balance.
  void initialize() {
    _coins = initialCoins;
  }

  /// Serializes the economy state to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'coins': _coins,
      'transactions': _transactions.map((t) => t.toJson()).toList(),
    };
  }

  /// Restores the economy state from a JSON-compatible map.
  void fromJson(Map<String, dynamic> json) {
    _coins = _readInt(json, 'coins') ?? initialCoins;

    final dynamic txList = json['transactions'];
    if (txList is List) {
      _transactions.clear();
      _transactionCounter = 0;
      for (final entry in txList) {
        if (entry is Map<String, dynamic>) {
          final transaction = Transaction.fromJson(entry);
          _transactions.add(transaction);
          final idNum = int.tryParse(transaction.id.replaceAll('tx_', '')) ?? 0;
          if (idNum > _transactionCounter) {
            _transactionCounter = idNum;
          }
        }
      }
    }
  }

  String _nextTransactionId() {
    _transactionCounter++;
    return 'tx_${_transactionCounter.toString().padLeft(6, '0')}';
  }

  void _recordTransaction({
    required TransactionType type,
    required String itemId,
    required int quantity,
    required int unitPrice,
    required int totalAmount,
  }) {
    _transactions.add(
      Transaction(
        id: _nextTransactionId(),
        type: type,
        itemId: itemId,
        itemName: itemId,
        quantity: quantity,
        unitPrice: unitPrice,
        totalAmount: totalAmount,
        balanceAfter: _coins,
        timestamp: DateTime.now(),
      ),
    );
  }

  static int? _readInt(Map<String, dynamic> json, String key) {
    final dynamic value = json[key];
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }
}
