/// A single buy or sell transaction recorded in the player's history.
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    required this.balanceAfter,
    required this.timestamp,
  });

  /// Unique transaction identifier.
  final String id;

  /// Whether this was a purchase or sale.
  final TransactionType type;

  /// The item id involved in the transaction.
  final String itemId;

  /// The item name at the time of the transaction.
  final String itemName;

  /// The quantity bought or sold.
  final int quantity;

  /// The price per unit.
  final int unitPrice;

  /// The total amount (quantity * unitPrice).
  final int totalAmount;

  /// The player's coin balance after this transaction.
  final int balanceAfter;

  /// When the transaction occurred.
  final DateTime timestamp;

  /// Serializes this transaction to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': type.name,
      'itemId': itemId,
      'itemName': itemName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalAmount': totalAmount,
      'balanceAfter': balanceAfter,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Deserializes a transaction from a JSON-compatible map.
  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String? ?? '',
      type: _parseTransactionType(json['type'] as String?),
      itemId: json['itemId'] as String? ?? '',
      itemName: json['itemName'] as String? ?? '',
      quantity: _readInt(json, 'quantity') ?? 0,
      unitPrice: _readInt(json, 'unitPrice') ?? 0,
      totalAmount: _readInt(json, 'totalAmount') ?? 0,
      balanceAfter: _readInt(json, 'balanceAfter') ?? 0,
      timestamp: _readDateTime(json, 'timestamp') ?? DateTime.now(),
    );
  }

  static TransactionType _parseTransactionType(String? value) {
    switch (value) {
      case 'buy':
        return TransactionType.buy;
      case 'sell':
        return TransactionType.sell;
      default:
        return TransactionType.buy;
    }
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

  static DateTime? _readDateTime(Map<String, dynamic> json, String key) {
    final dynamic value = json[key];
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// The type of a transaction.
enum TransactionType { buy, sell }
