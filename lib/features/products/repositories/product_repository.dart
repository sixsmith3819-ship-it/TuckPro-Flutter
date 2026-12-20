import 'package:sqflite/sqflite.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/base_repository.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/product_model.dart';

/// Product repository for CRUD operations
class ProductRepository extends BaseRepository<Product> {
  ProductRepository(Database db)
      : super(
          db: db,
          tableName: DatabaseConstants.tableProducts,
        );

  @override
  Product fromMap(Map<String, dynamic> map) => Product.fromMap(map);

  @override
  Map<String, dynamic> toMap(Product item) => item.toMap();

  /// Create a new product
  Future<String> createProduct({
    required String name,
    required String categoryId,
    required double sellingPrice,
    required double costPrice,
    required double minStockLevel,
    required double quantity,
    String? imagePath,
  }) async {
    try {
      AppLogger.info('Creating new product: $name with quantity: $quantity');

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('Product name cannot be empty');
      }
      if (name.length > 255) {
        throw ValidationException('Product name too long');
      }
      if (sellingPrice < 0) {
        throw ValidationException('Selling price cannot be negative');
      }
      if (costPrice < 0) {
        throw ValidationException('Cost price cannot be negative');
      }
      if (minStockLevel < 0) {
        throw ValidationException('Minimum stock level cannot be negative');
      }
      if (quantity < 0) {
        throw ValidationException('Quantity cannot be negative');
      }

      final product = Product.create(
        name: name.trim(),
        categoryId: categoryId,
        sellingPrice: sellingPrice,
        costPrice: costPrice,
        minStockLevel: minStockLevel,
        quantity: quantity,
        imagePath: imagePath,
      );

      final id = await super.create(product);
      AppLogger.info('Product created successfully: $id');
      return id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create product', e, stackTrace);
      rethrow;
    }
  }

  /// Update an existing product
  Future<void> updateProduct({
    required String productId,
    required String name,
    required String categoryId,
    required double sellingPrice,
    required double costPrice,
    required double minStockLevel,
    required double quantity,
    String? imagePath,
  }) async {
    try {
      AppLogger.info('Updating product: $productId');

      // Get existing product
      final product = await read(productId);
      if (product == null) {
        throw ProductNotFoundException('Product not found');
      }

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('Product name cannot be empty');
      }
      if (sellingPrice < 0) {
        throw ValidationException('Selling price cannot be negative');
      }
      if (costPrice < 0) {
        throw ValidationException('Cost price cannot be negative');
      }
      if (minStockLevel < 0) {
        throw ValidationException('Minimum stock level cannot be negative');
      }
      if (quantity < 0) {
        throw ValidationException('Quantity cannot be negative');
      }

      // Update product
      final updated = product.copyWith(
        name: name.trim(),
        categoryId: categoryId,
        sellingPrice: sellingPrice,
        costPrice: costPrice,
        minStockLevel: minStockLevel,
        quantity: quantity,
        imagePath: imagePath,
        updatedAt: DateTime.now(),
      );

      await super.update(updated);
      AppLogger.info('Product updated successfully: $productId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update product', e, stackTrace);
      rethrow;
    }
  }

  /// Get product by ID
  Future<Product?> getProduct(String productId) async {
    try {
      return await read(productId);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get product', e, stackTrace);
      rethrow;
    }
  }

  /// Get all active products
  Future<List<Product>> getAllActiveProducts({
    String? orderBy,
  }) async {
    try {
      AppLogger.info('Fetching all active products from database');
      final results = await readWhere(
        where: '${DatabaseConstants.columnProductsActive} = ?',
        whereArgs: [1],
        orderBy: orderBy ?? '${DatabaseConstants.columnProductsName} ASC',
      );
      AppLogger.info('Found ${results.length} active products');
      return results;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get active products', e, stackTrace);
      rethrow;
    }
  }

  /// Get products by category
  Future<List<Product>> getProductsByCategory(String categoryId) async {
    try {
      return await readWhere(
        where:
            '${DatabaseConstants.columnProductsCategoryId} = ? AND ${DatabaseConstants.columnProductsActive} = ?',
        whereArgs: [categoryId, 1],
        orderBy: '${DatabaseConstants.columnProductsName} ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get products by category', e, stackTrace);
      rethrow;
    }
  }

  /// Get low stock products
  Future<List<Product>> getLowStockProducts() async {
    try {
      return await readWhere(
        where:
            '${DatabaseConstants.columnProductsActive} = ? AND ${DatabaseConstants.columnProductsQuantity} < ${DatabaseConstants.columnProductsMinStock}',
        whereArgs: [1],
        orderBy:
            '${DatabaseConstants.columnProductsQuantity} ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get low stock products', e, stackTrace);
      rethrow;
    }
  }

  /// Get out of stock products
  Future<List<Product>> getOutOfStockProducts() async {
    try {
      return await readWhere(
        where:
            '${DatabaseConstants.columnProductsActive} = ? AND ${DatabaseConstants.columnProductsQuantity} = 0',
        whereArgs: [1],
        orderBy: '${DatabaseConstants.columnProductsName} ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get out of stock products', e, stackTrace);
      rethrow;
    }
  }

  /// Search products by name
  Future<List<Product>> searchProducts(String query) async {
    try {
      AppLogger.info('Searching products with query: "$query"');
      if (query.trim().isEmpty) {
        return await getAllActiveProducts();
      }

      final searchTerm = '%${query.trim()}%';
      final results = await readWhere(
        where:
            '${DatabaseConstants.columnProductsActive} = ? AND ${DatabaseConstants.columnProductsName} LIKE ?',
        whereArgs: [1, searchTerm],
        orderBy: '${DatabaseConstants.columnProductsName} ASC',
      );
      AppLogger.info('Found ${results.length} products matching query');
      return results;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to search products', e, stackTrace);
      rethrow;
    }
  }

  /// Update product quantity
  Future<void> updateQuantity(String productId, double newQuantity) async {
    try {
      AppLogger.info('Updating quantity for product: $productId');

      if (newQuantity < 0) {
        throw ValidationException('Quantity cannot be negative');
      }

      final product = await read(productId);
      if (product == null) {
        throw ProductNotFoundException('Product not found');
      }

      final updated = product.copyWith(
        quantity: newQuantity,
        updatedAt: DateTime.now(),
      );

      await super.update(updated);
      AppLogger.info('Quantity updated: $productId -> $newQuantity');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update quantity', e, stackTrace);
      rethrow;
    }
  }

  /// Deactivate product
  Future<void> deactivateProduct(String productId) async {
    try {
      AppLogger.info('Deactivating product: $productId');

      final product = await read(productId);
      if (product == null) {
        throw ProductNotFoundException('Product not found');
      }

      final updated = product.copyWith(
        isActive: false,
        updatedAt: DateTime.now(),
      );

      await super.update(updated);
      AppLogger.info('Product deactivated: $productId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to deactivate product', e, stackTrace);
      rethrow;
    }
  }

  /// Reactivate product
  Future<void> reactivateProduct(String productId) async {
    try {
      AppLogger.info('Reactivating product: $productId');

      final product = await read(productId);
      if (product == null) {
        throw ProductNotFoundException('Product not found');
      }

      final updated = product.copyWith(
        isActive: true,
        updatedAt: DateTime.now(),
      );

      await super.update(updated);
      AppLogger.info('Product reactivated: $productId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to reactivate product', e, stackTrace);
      rethrow;
    }
  }

  /// Get total products count
  Future<int> getProductCount({bool activeOnly = true}) async {
    try {
      if (activeOnly) {
        return await count(
          where: '${DatabaseConstants.columnProductsActive} = ?',
          whereArgs: [1],
        );
      }
      return await count();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get product count', e, stackTrace);
      rethrow;
    }
  }

  /// Get total inventory value at selling price
  Future<double> getTotalInventoryValue() async {
    try {
      final result = await db.rawQuery(
        'SELECT SUM(${DatabaseConstants.columnProductsSellingPrice} * ${DatabaseConstants.columnProductsQuantity}) as total '
        'FROM ${DatabaseConstants.tableProducts} '
        'WHERE ${DatabaseConstants.columnProductsActive} = 1',
      );

      if (result.isNotEmpty && result.first['total'] != null) {
        return (result.first['total'] as num?)?.toDouble() ?? 0;
      }
      return 0;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get total inventory value', e, stackTrace);
      return 0;
    }
  }

  /// Get total inventory cost
  Future<double> getTotalInventoryCost() async {
    try {
      final result = await db.rawQuery(
        'SELECT SUM(${DatabaseConstants.columnProductsCostPrice} * ${DatabaseConstants.columnProductsQuantity}) as total '
        'FROM ${DatabaseConstants.tableProducts} '
        'WHERE ${DatabaseConstants.columnProductsActive} = 1',
      );

      if (result.isNotEmpty && result.first['total'] != null) {
        return (result.first['total'] as num?)?.toDouble() ?? 0;
      }
      return 0;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get total inventory cost', e, stackTrace);
      return 0;
    }
  }
}

/// Custom exceptions
class ProductNotFoundException extends AppException {
  ProductNotFoundException(String message) : super(message);
}
