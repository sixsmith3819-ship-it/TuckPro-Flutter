import 'package:uuid/uuid.dart';

/// Payment methods supported by the POS
enum PaymentMethod {
  cash,
  card,
  mobileMoney;

  String get displayName {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.card:
        return 'Card';
      case PaymentMethod.mobileMoney:
        return 'Mobile Money';
    }
  }

  String get toDBString => name;

  static PaymentMethod fromDBString(String value) {
    return PaymentMethod.values.firstWhere(
      (m) => m.toDBString == value,
      orElse: () => PaymentMethod.cash,
    );
  }
}

/// A single sale transaction header
class Sale {
  final String id;
  final String userId;      // FK: users.id (seller)
  final double totalAmount;
  final PaymentMethod paymentMethod;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Line items (populated when loaded with items)
  final List<SaleItem> items;

  const Sale({
    required this.id,
    required this.userId,
    required this.totalAmount,
    required this.paymentMethod,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
    this.items = const [],
  });

  int get itemCount =>
      items.fold(0, (sum, item) => sum + (item.quantity > 0 ? 1 : 0));

  Sale copyWith({
    String? id,
    String? userId,
    double? totalAmount,
    PaymentMethod? paymentMethod,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<SaleItem>? items,
  }) {
    return Sale(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'total_amount': totalAmount,
      'payment_method': paymentMethod.toDBString,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map, {List<SaleItem> items = const []}) {
    return Sale(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: PaymentMethod.fromDBString(map['payment_method'] as String? ?? 'cash'),
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      items: items,
    );
  }

  /// Create a new sale header with generated ID
  static Sale create({
    required String userId,
    required double totalAmount,
    required PaymentMethod paymentMethod,
    String? notes,
  }) {
    final now = DateTime.now();
    return Sale(
      id: const Uuid().v4(),
      userId: userId,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
  }
}

/// A line item within a sale
class SaleItem {
  final String id;
  final String saleId;     // FK: sales.id
  final String productId;  // FK: products.id
  final double quantity;
  final double unitPrice;     // Selling price at time of sale
  final double subtotal;      // quantity * unitPrice
  final double costPriceAtSale;
  final DateTime createdAt;

  const SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    required this.costPriceAtSale,
    required this.createdAt,
  });

  double get total => subtotal;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
      'cost_price_at_sale': costPriceAtSale,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id'] as String,
      saleId: map['sale_id'] as String,
      productId: map['product_id'] as String,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      costPriceAtSale: (map['cost_price_at_sale'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
