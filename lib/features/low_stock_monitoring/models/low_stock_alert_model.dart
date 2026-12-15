import 'package:tuckpro_app/features/products/models/product_model.dart';
import 'stock_status_model.dart';

/// Model representing a low stock alert for a product
class LowStockAlert {
  final String id;
  final String productId;        // FK: products.id
  final String status;           // active|resolved|snoozed|dismissed
  final String alertLevel;       // low|critical|outOfStock
  final double quantityAtAlert;  // Qty when alert was created
  final double minStockLevel;    // Min threshold at time of alert
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final DateTime? snoozedUntil;
  final DateTime updatedAt;

  // Relationship (populated after fetch)
  Product? product;

  LowStockAlert({
    required this.id,
    required this.productId,
    required this.status,
    required this.alertLevel,
    required this.quantityAtAlert,
    required this.minStockLevel,
    required this.createdAt,
    required this.updatedAt,
    this.resolvedAt,
    this.snoozedUntil,
    this.product,
  });

  // ---- Computed properties ----

  bool get isActive => status == 'active';
  bool get isResolved => status == 'resolved';
  bool get isDismissed => status == 'dismissed';

  bool get isSnoozed {
    if (status != 'snoozed' || snoozedUntil == null) return false;
    return snoozedUntil!.isAfter(DateTime.now());
  }

  /// Current quantity from the loaded product (falls back to quantityAtAlert)
  double get currentQuantity => product?.quantity ?? quantityAtAlert;

  /// Health as a percentage of the minimum stock level
  double get healthPercentage {
    if (minStockLevel == 0) return 0.0;
    return (currentQuantity / minStockLevel * 100).clamp(0.0, 200.0);
  }

  AlertLevel get alertLevelEnum => AlertLevelExtension.fromDBString(alertLevel);
  AlertStatusEnum get statusEnum => AlertStatusExtensionDB.fromDBString(status);

  // ---- Serialisation ----

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'status': status,
      'alert_level': alertLevel,
      'quantity_at_alert': quantityAtAlert,
      'min_stock_level': minStockLevel,
      'created_at': createdAt.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
      'snoozed_until': snoozedUntil?.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory LowStockAlert.fromMap(Map<String, dynamic> map) {
    return LowStockAlert(
      id: map['id'] as String,
      productId: map['product_id'] as String,
      status: map['status'] as String,
      alertLevel: map['alert_level'] as String,
      quantityAtAlert: (map['quantity_at_alert'] as num).toDouble(),
      minStockLevel: (map['min_stock_level'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
      resolvedAt: map['resolved_at'] != null
          ? DateTime.parse(map['resolved_at'] as String)
          : null,
      snoozedUntil: map['snoozed_until'] != null
          ? DateTime.parse(map['snoozed_until'] as String)
          : null,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  LowStockAlert copyWith({
    String? id,
    String? productId,
    String? status,
    String? alertLevel,
    double? quantityAtAlert,
    double? minStockLevel,
    DateTime? createdAt,
    DateTime? resolvedAt,
    DateTime? snoozedUntil,
    DateTime? updatedAt,
    Product? product,
  }) {
    return LowStockAlert(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      status: status ?? this.status,
      alertLevel: alertLevel ?? this.alertLevel,
      quantityAtAlert: quantityAtAlert ?? this.quantityAtAlert,
      minStockLevel: minStockLevel ?? this.minStockLevel,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      updatedAt: updatedAt ?? this.updatedAt,
      product: product ?? this.product,
    );
  }

  @override
  String toString() =>
      'LowStockAlert(id: $id, product: $productId, level: $alertLevel, '
      'qty: $quantityAtAlert / $minStockLevel, status: $status)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LowStockAlert &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
