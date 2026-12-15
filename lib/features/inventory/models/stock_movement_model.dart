import 'package:intl/intl.dart';

/// Stock movement reasons (audit trail)
enum StockMovementReason {
  initialStock,          // Initial stock entry
  purchase,              // Stock received from purchase
  sale,                  // Stock sold to customer
  adjustment,            // Manual adjustment
  damage,                // Damaged/defective stock
  loss,                  // Lost or missing stock
  expiry,                // Expired stock
  transfer,              // Transfer from another location
  audit,                 // Inventory audit correction
  returnVal,             // Customer return (renamed from 'return')
  other,                 // Other reason
}

/// Extension to convert enum to string
extension StockMovementReasonExt on StockMovementReason {
  String get displayName {
    switch (this) {
      case StockMovementReason.initialStock:
        return 'Initial Stock';
      case StockMovementReason.purchase:
        return 'Purchase';
      case StockMovementReason.sale:
        return 'Sale';
      case StockMovementReason.adjustment:
        return 'Adjustment';
      case StockMovementReason.damage:
        return 'Damage';
      case StockMovementReason.loss:
        return 'Loss';
      case StockMovementReason.expiry:
        return 'Expiry';
      case StockMovementReason.transfer:
        return 'Transfer';
      case StockMovementReason.audit:
        return 'Audit';
      case StockMovementReason.returnVal:
        return 'Return';
      case StockMovementReason.other:
        return 'Other';
    }
  }

  static StockMovementReason fromString(String value) {
    return StockMovementReason.values.firstWhere(
      (reason) => reason.toString() == 'StockMovementReason.$value',
      orElse: () => StockMovementReason.other,
    );
  }
}

/// Stock movement record (immutable)
class StockMovement {
  final String id;
  final String productId;
  final double previousQuantity;
  final double newQuantity;
  final StockMovementReason reason;
  final String userId;
  final DateTime createdAt;
  final String? notes;

  /// Constructor
  const StockMovement({
    required this.id,
    required this.productId,
    required this.previousQuantity,
    required this.newQuantity,
    required this.reason,
    required this.userId,
    required this.createdAt,
    this.notes,
  });

  /// Factory constructor from map (database)
  factory StockMovement.fromMap(Map<String, dynamic> map) {
    return StockMovement(
      id: map['id'] as String,
      productId: map['product_id'] as String,
      previousQuantity: (map['previous_quantity'] as num).toDouble(),
      newQuantity: (map['new_quantity'] as num).toDouble(),
      reason: StockMovementReasonExt.fromString(map['reason'] as String),
      userId: map['user_id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      notes: map['notes'] as String?,
    );
  }

  /// Convert to map (database)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'previous_quantity': previousQuantity,
      'new_quantity': newQuantity,
      'reason': reason.toString().split('.').last,
      'user_id': userId,
      'created_at': createdAt.toIso8601String(),
      'notes': notes,
    };
  }

  /// Create a new stock movement record
  factory StockMovement.create({
    required String productId,
    required double previousQuantity,
    required double newQuantity,
    required StockMovementReason reason,
    required String userId,
    String? notes,
  }) {
    return StockMovement(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      productId: productId,
      previousQuantity: previousQuantity,
      newQuantity: newQuantity,
      reason: reason,
      userId: userId,
      createdAt: DateTime.now(),
      notes: notes,
    );
  }

  /// Get quantity change (positive = increase, negative = decrease)
  double get quantityChange => newQuantity - previousQuantity;

  /// Format for display
  String get formattedChange {
    final change = quantityChange;
    if (change > 0) {
      return '+$change';
    } else {
      return '$change';
    }
  }

  /// Get formatted date
  String get formattedDate {
    return DateFormat('MMM dd, yyyy HH:mm').format(createdAt);
  }

  /// Get formatted short date (time only)
  String get formattedTime {
    return DateFormat('HH:mm').format(createdAt);
  }

  /// Immutable copy with modifications
  StockMovement copyWith({
    String? id,
    String? productId,
    double? previousQuantity,
    double? newQuantity,
    StockMovementReason? reason,
    String? userId,
    DateTime? createdAt,
    String? notes,
  }) {
    return StockMovement(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      previousQuantity: previousQuantity ?? this.previousQuantity,
      newQuantity: newQuantity ?? this.newQuantity,
      reason: reason ?? this.reason,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      notes: notes ?? this.notes,
    );
  }

  @override
  String toString() =>
      'StockMovement(id: $id, productId: $productId, change: $quantityChange, reason: ${reason.displayName})';
}

/// Inventory status summary
class InventoryStatus {
  final String productId;
  final String productName;
  final double currentQuantity;
  final double minStockLevel;
  final double sellingPrice;
  final double costPrice;
  final double inventoryValue; // currentQuantity * costPrice
  final String status; // 'in_stock', 'low_stock', 'out_of_stock'

  const InventoryStatus({
    required this.productId,
    required this.productName,
    required this.currentQuantity,
    required this.minStockLevel,
    required this.sellingPrice,
    required this.costPrice,
    required this.inventoryValue,
    required this.status,
  });

  /// Check if in stock
  bool get isInStock => currentQuantity > minStockLevel;

  /// Check if low stock
  bool get isLowStock => currentQuantity <= minStockLevel && currentQuantity > 0;

  /// Check if out of stock
  bool get isOutOfStock => currentQuantity == 0;

  /// Days until stock runs out (estimate)
  /// Assumes average daily sales rate
  int get estimatedDaysUntilStockout {
    // This is a placeholder - in real implementation,
    // would calculate from sales history
    if (currentQuantity <= 0) return 0;
    return (currentQuantity / 1.0).toInt(); // 1 unit per day assumption
  }

  /// Get stock status badge text
  String get statusBadgeText {
    if (isOutOfStock) return 'OUT OF STOCK';
    if (isLowStock) return 'LOW STOCK';
    return 'IN STOCK';
  }
}
