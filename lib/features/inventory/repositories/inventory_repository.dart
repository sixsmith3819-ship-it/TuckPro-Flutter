import 'package:sqflite/sqflite.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/base_repository.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/stock_movement_model.dart';

/// Inventory repository for stock management and history
class InventoryRepository extends BaseRepository<StockMovement> {
  InventoryRepository(Database db)
      : super(
          db: db,
          tableName: DatabaseConstants.tableStockMovements,
        );

  @override
  StockMovement fromMap(Map<String, dynamic> map) => StockMovement.fromMap(map);

  @override
  Map<String, dynamic> toMap(StockMovement item) => item.toMap();

  /// Get current stock level for a product
  Future<double> getProductQuantity(String productId) async {
    try {
      final result = await db.query(
        DatabaseConstants.tableProducts,
        columns: [DatabaseConstants.columnProductsQuantity],
        where: '${DatabaseConstants.columnId} = ?',
        whereArgs: [productId],
      );

      if (result.isEmpty) {
        throw ProductNotFoundException('Product not found: $productId');
      }

      return (result.first[DatabaseConstants.columnProductsQuantity] as num)
          .toDouble();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get product quantity', e, stackTrace);
      rethrow;
    }
  }

  /// Get available stock for a product (quantity - reserved)
  /// For now, available = current quantity
  Future<double> getAvailableStock(String productId) async {
    try {
      return await getProductQuantity(productId);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get available stock', e, stackTrace);
      rethrow;
    }
  }

  /// Adjust stock level (add or remove)
  /// Returns new quantity after adjustment
  Future<double> adjustStock({
    required String productId,
    required double quantityChange,
    required StockMovementReason reason,
    required String userId,
    String? notes,
  }) async {
    try {
      AppLogger.info('Adjusting stock for product $productId: $quantityChange');

      // Get current quantity
      final currentQuantity = await getProductQuantity(productId);
      final newQuantity = currentQuantity + quantityChange;

      // Validate new quantity is not negative
      if (newQuantity < 0) {
        throw ValidationException(
          'Cannot adjust stock below zero (current: $currentQuantity, change: $quantityChange)',
        );
      }

      // Start transaction
      await db.transaction((txn) async {
        // Update product quantity
        await txn.update(
          DatabaseConstants.tableProducts,
          {
            DatabaseConstants.columnProductsQuantity: newQuantity,
            DatabaseConstants.columnUpdatedAt:
                DateTime.now().toIso8601String(),
          },
          where: '${DatabaseConstants.columnId} = ?',
          whereArgs: [productId],
        );

        // Record stock movement
        final movement = StockMovement.create(
          productId: productId,
          previousQuantity: currentQuantity,
          newQuantity: newQuantity,
          reason: reason,
          userId: userId,
          notes: notes,
        );

        await txn.insert(
          DatabaseConstants.tableStockMovements,
          movement.toMap(),
        );
      });

      AppLogger.info(
          'Stock adjusted successfully: $currentQuantity → $newQuantity');
      return newQuantity;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to adjust stock', e, stackTrace);
      rethrow;
    }
  }

  /// Set stock to exact amount (useful for inventory audits)
  Future<double> setStockLevel({
    required String productId,
    required double newQuantity,
    required String userId,
    String? notes,
  }) async {
    try {
      if (newQuantity < 0) {
        throw ValidationException('Stock level cannot be negative');
      }

      AppLogger.info('Setting stock for product $productId to $newQuantity');

      final currentQuantity = await getProductQuantity(productId);
      final change = newQuantity - currentQuantity;

      return await adjustStock(
        productId: productId,
        quantityChange: change,
        reason: StockMovementReason.audit,
        userId: userId,
        notes: notes ?? 'Inventory count/audit correction',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set stock level', e, stackTrace);
      rethrow;
    }
  }

  /// Record stock inbound (purchase, return, etc.)
  Future<double> recordInbound({
    required String productId,
    required double quantity,
    required StockMovementReason reason,
    required String userId,
    String? notes,
  }) async {
    try {
      if (quantity <= 0) {
        throw ValidationException('Inbound quantity must be positive');
      }

      AppLogger.info('Recording inbound: $quantity units for product $productId');

      return await adjustStock(
        productId: productId,
        quantityChange: quantity,
        reason: reason,
        userId: userId,
        notes: notes,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to record inbound stock', e, stackTrace);
      rethrow;
    }
  }

  /// Record stock outbound (sale, damage, loss, etc.)
  Future<double> recordOutbound({
    required String productId,
    required double quantity,
    required StockMovementReason reason,
    required String userId,
    String? notes,
  }) async {
    try {
      if (quantity <= 0) {
        throw ValidationException('Outbound quantity must be positive');
      }

      AppLogger.info(
          'Recording outbound: $quantity units for product $productId');

      final availableStock = await getAvailableStock(productId);
      if (quantity > availableStock) {
        throw ValidationException(
          'Insufficient stock: available $availableStock, requested $quantity',
        );
      }

      return await adjustStock(
        productId: productId,
        quantityChange: -quantity,
        reason: reason,
        userId: userId,
        notes: notes,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to record outbound stock', e, stackTrace);
      rethrow;
    }
  }

  /// Get stock movement history for a product
  Future<List<StockMovement>> getProductHistory(
    String productId, {
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      return await readWhere(
        where:
            '${DatabaseConstants.columnStockMovementsProductId} = ? ORDER BY ${DatabaseConstants.columnCreatedAt} DESC',
        whereArgs: [productId],
        orderBy: null, // Already in WHERE clause
        limit: limit,
        offset: offset,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get product history', e, stackTrace);
      rethrow;
    }
  }

  /// Get stock movement history for a date range
  Future<List<StockMovement>> getMovementsByDateRange(
    DateTime startDate,
    DateTime endDate, {
    String? productId,
    StockMovementReason? reason,
    int limit = 100,
  }) async {
    try {
      var whereClause =
          '${DatabaseConstants.columnCreatedAt} >= ? AND ${DatabaseConstants.columnCreatedAt} <= ?';
      var whereArgs = [
        startDate.toIso8601String(),
        endDate.toIso8601String(),
      ];

      if (productId != null) {
        whereClause +=
            ' AND ${DatabaseConstants.columnStockMovementsProductId} = ?';
        whereArgs.add(productId);
      }

      if (reason != null) {
        whereClause +=
            ' AND ${DatabaseConstants.columnStockMovementsReason} = ?';
        whereArgs.add(reason.toString().split('.').last);
      }

      return await readWhere(
        where: '$whereClause ORDER BY ${DatabaseConstants.columnCreatedAt} DESC',
        whereArgs: whereArgs,
        orderBy: null,
        limit: limit,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get movements by date range', e, stackTrace);
      rethrow;
    }
  }

  /// Get movements by reason
  Future<List<StockMovement>> getMovementsByReason(
    StockMovementReason reason, {
    int limit = 100,
  }) async {
    try {
      final reasonStr = reason.toString().split('.').last;
      return await readWhere(
        where:
            '${DatabaseConstants.columnStockMovementsReason} = ? ORDER BY ${DatabaseConstants.columnCreatedAt} DESC',
        whereArgs: [reasonStr],
        orderBy: null,
        limit: limit,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get movements by reason', e, stackTrace);
      rethrow;
    }
  }

  /// Get latest stock movements (across all products)
  Future<List<StockMovement>> getLatestMovements({int limit = 50}) async {
    try {
      return await readAll(
        orderBy:
            '${DatabaseConstants.columnCreatedAt} DESC LIMIT $limit',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get latest movements', e, stackTrace);
      rethrow;
    }
  }

  /// Calculate total value of movements by reason
  Future<double> getTotalMovementValueByReason(
    StockMovementReason reason, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final reasonStr = reason.toString().split('.').last;
      var query =
          'SELECT SUM((sm.${DatabaseConstants.columnStockMovementsNewQuantity} - sm.${DatabaseConstants.columnStockMovementsPreviousQuantity}) * p.${DatabaseConstants.columnProductsCostPrice}) as total_value '
          'FROM ${DatabaseConstants.tableStockMovements} sm '
          'JOIN ${DatabaseConstants.tableProducts} p ON sm.${DatabaseConstants.columnStockMovementsProductId} = p.${DatabaseConstants.columnId} '
          'WHERE sm.${DatabaseConstants.columnStockMovementsReason} = ?';

      var args = [reasonStr];

      if (startDate != null && endDate != null) {
        query +=
            ' AND sm.${DatabaseConstants.columnCreatedAt} >= ? AND sm.${DatabaseConstants.columnCreatedAt} <= ?';
        args.addAll([startDate.toIso8601String(), endDate.toIso8601String()]);
      }

      final result = await db.rawQuery(query, args);
      if (result.isEmpty || result.first['total_value'] == null) {
        return 0.0;
      }

      return (result.first['total_value'] as num).toDouble();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get total movement value', e, stackTrace);
      rethrow;
    }
  }

  /// Get stock movement statistics
  Future<Map<String, dynamic>> getMovementStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query =
          'SELECT sm.${DatabaseConstants.columnStockMovementsReason}, COUNT(*) as count, '
          'SUM(ABS(sm.${DatabaseConstants.columnStockMovementsNewQuantity} - sm.${DatabaseConstants.columnStockMovementsPreviousQuantity})) as total_quantity '
          'FROM ${DatabaseConstants.tableStockMovements} sm '
          'WHERE 1=1';

      var args = <dynamic>[];

      if (startDate != null && endDate != null) {
        query +=
            ' AND sm.${DatabaseConstants.columnCreatedAt} >= ? AND sm.${DatabaseConstants.columnCreatedAt} <= ?';
        args.addAll([startDate.toIso8601String(), endDate.toIso8601String()]);
      }

      query += ' GROUP BY sm.${DatabaseConstants.columnStockMovementsReason}';

      final results = await db.rawQuery(query, args);
      final stats = <String, Map<String, dynamic>>{};

      for (var row in results) {
        final reason = row['reason'] as String;
        stats[reason] = {
          'count': (row['count'] as num).toInt(),
          'total_quantity': (row['total_quantity'] as num).toDouble(),
        };
      }

      return stats;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get movement stats', e, stackTrace);
      rethrow;
    }
  }

  /// Validate inventory (check for discrepancies)
  /// Returns list of products with stock issues
  Future<List<Map<String, dynamic>>> validateInventory() async {
    try {
      final query =
          'SELECT p.${DatabaseConstants.columnId}, p.${DatabaseConstants.columnProductsName}, '
          'p.${DatabaseConstants.columnProductsQuantity}, p.${DatabaseConstants.columnProductsMinStock}, '
          'COUNT(sm.${DatabaseConstants.columnId}) as movement_count '
          'FROM ${DatabaseConstants.tableProducts} p '
          'LEFT JOIN ${DatabaseConstants.tableStockMovements} sm ON p.${DatabaseConstants.columnId} = sm.${DatabaseConstants.columnStockMovementsProductId} '
          'WHERE p.${DatabaseConstants.columnProductsActive} = 1 '
          'GROUP BY p.${DatabaseConstants.columnId}';

      return await db.rawQuery(query);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to validate inventory', e, stackTrace);
      rethrow;
    }
  }
}

/// Custom exception for product not found
class ProductNotFoundException extends AppException {
  ProductNotFoundException(String message) : super(message);
}
