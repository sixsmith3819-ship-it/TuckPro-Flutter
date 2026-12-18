import 'package:uuid/uuid.dart';

/// Product model for TuckPro
/// Represents a product that can be sold
class Product {
  final String id;
  final String name;
  final String categoryId;
  final double sellingPrice;
  final double costPrice;
  final double quantity;
  final double minStockLevel;
  final bool isActive;
  final String? imagePath; // Local file path to product image
  final DateTime createdAt;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.sellingPrice,
    required this.costPrice,
    required this.quantity,
    required this.minStockLevel,
    required this.isActive,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from map (database retrieval)
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      categoryId: map['category_id'] as String,
      sellingPrice: (map['selling_price'] as num?)?.toDouble() ?? 0,
      costPrice: (map['cost_price'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      minStockLevel: (map['min_stock_level'] as num?)?.toDouble() ?? 0,
      isActive: (map['is_active'] as int?) == 1,
      imagePath: map['image_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Convert to map (database storage)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category_id': categoryId,
      'selling_price': sellingPrice,
      'cost_price': costPrice,
      'quantity': quantity,
      'min_stock_level': minStockLevel,
      'is_active': isActive ? 1 : 0,
      'image_path': imagePath,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  Product copyWith({
    String? id,
    String? name,
    String? categoryId,
    double? sellingPrice,
    double? costPrice,
    double? quantity,
    double? minStockLevel,
    bool? isActive,
    String? imagePath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      costPrice: costPrice ?? this.costPrice,
      quantity: quantity ?? this.quantity,
      minStockLevel: minStockLevel ?? this.minStockLevel,
      isActive: isActive ?? this.isActive,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Create a new product with generated ID
  static Product create({
    required String name,
    required String categoryId,
    required double sellingPrice,
    required double costPrice,
    required double minStockLevel,
    required double quantity,
    String? imagePath,
  }) {
    final now = DateTime.now();
    return Product(
      id: const Uuid().v4(),
      name: name,
      categoryId: categoryId,
      sellingPrice: sellingPrice,
      costPrice: costPrice,
      quantity: quantity,
      minStockLevel: minStockLevel,
      imagePath: imagePath,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Check if product is low on stock
  bool get isLowStock => quantity < minStockLevel;

  /// Check if product is out of stock
  bool get isOutOfStock => quantity == 0;

  /// Calculate profit per unit
  double get profitPerUnit => sellingPrice - costPrice;

  /// Calculate profit margin percentage
  double get profitMargin => sellingPrice > 0
      ? ((sellingPrice - costPrice) / sellingPrice) * 100
      : 0;

  /// Calculate total profit for current stock
  double get totalProfit => profitPerUnit * quantity;

  /// Calculate total stock value at selling price
  double get totalStockValue => sellingPrice * quantity;

  /// Calculate total stock cost
  double get totalStockCost => costPrice * quantity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Product(id: $id, name: $name, quantity: $quantity)';
}
