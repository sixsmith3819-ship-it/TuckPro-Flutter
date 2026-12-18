import 'package:intl/intl.dart';

/// Purchase order item (line item in purchase)
class PurchaseItem {
  final String id;
  final String purchaseId;
  final String productId;
  final double quantity;
  final double unitPurchasePrice;
  final double subtotal; // quantity * unitPrice
  final DateTime createdAt;

  const PurchaseItem({
    required this.id,
    required this.purchaseId,
    required this.productId,
    required this.quantity,
    required this.unitPurchasePrice,
    required this.subtotal,
    required this.createdAt,
  });

  /// Factory constructor from map
  factory PurchaseItem.fromMap(Map<String, dynamic> map) {
    return PurchaseItem(
      id: map['id'] as String,
      purchaseId: map['purchase_id'] as String,
      productId: map['product_id'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unitPurchasePrice: (map['unit_purchase_price'] as num).toDouble(),
      subtotal: (map['subtotal'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'purchase_id': purchaseId,
      'product_id': productId,
      'quantity': quantity,
      'unit_purchase_price': unitPurchasePrice,
      'subtotal': subtotal,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Create new purchase item
  factory PurchaseItem.create({
    required String purchaseId,
    required String productId,
    required double quantity,
    required double unitPurchasePrice,
  }) {
    final subtotal = quantity * unitPurchasePrice;
    return PurchaseItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      purchaseId: purchaseId,
      productId: productId,
      quantity: quantity,
      unitPurchasePrice: unitPurchasePrice,
      subtotal: subtotal,
      createdAt: DateTime.now(),
    );
  }
}

/// Purchase order (header)
class Purchase {
  final String id;
  final String userId; // Who created the purchase
  final String supplierId; // Which supplier
  final double totalAmount;
  final DateTime purchaseDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PurchaseItem> items; // Line items (optional for some queries)

  const Purchase({
    required this.id,
    required this.userId,
    required this.supplierId,
    required this.totalAmount,
    required this.purchaseDate,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  /// Factory constructor from map (header only)
  factory Purchase.fromMap(Map<String, dynamic> map) {
    return Purchase(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      supplierId: map['supplier_id'] as String,
      totalAmount: (map['total_amount'] as num).toDouble(),
      purchaseDate: DateTime.parse(map['purchase_date'] as String),
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'supplier_id': supplierId,
      'total_amount': totalAmount,
      'purchase_date': purchaseDate.toIso8601String(),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create new purchase
  factory Purchase.create({
    required String userId,
    required String supplierId,
    required double totalAmount,
    DateTime? purchaseDate,
    String? notes,
  }) {
    final now = DateTime.now();
    return Purchase(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      supplierId: supplierId,
      totalAmount: totalAmount,
      purchaseDate: purchaseDate ?? now,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Get formatted date
  String get formattedDate {
    return DateFormat('MMM dd, yyyy').format(purchaseDate);
  }

  /// Get formatted time
  String get formattedTime {
    return DateFormat('HH:mm').format(createdAt);
  }

  /// Get formatted total
  String get formattedTotal {
    return '\$${totalAmount.toStringAsFixed(2)}';
  }

  /// Get item count
  int get itemCount => items.length;

  /// Immutable copy
  Purchase copyWith({
    String? id,
    String? userId,
    String? supplierId,
    double? totalAmount,
    DateTime? purchaseDate,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<PurchaseItem>? items,
  }) {
    return Purchase(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      supplierId: supplierId ?? this.supplierId,
      totalAmount: totalAmount ?? this.totalAmount,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  @override
  String toString() =>
      'Purchase(id: $id, supplier: $supplierId, total: $totalAmount, items: ${items.length})';
}

/// Purchase summary for display
class PurchaseSummary {
  final int totalPurchases;
  final double totalSpent;
  final double averagePurchase;
  final int topSupplierId; // Count of purchases
  final DateTime periodStart;
  final DateTime periodEnd;

  const PurchaseSummary({
    required this.totalPurchases,
    required this.totalSpent,
    required this.averagePurchase,
    required this.topSupplierId,
    required this.periodStart,
    required this.periodEnd,
  });

  /// Get period description
  String get periodDescription {
    final formatter = DateFormat('MMM dd, yyyy');
    return '${formatter.format(periodStart)} - ${formatter.format(periodEnd)}';
  }
}
