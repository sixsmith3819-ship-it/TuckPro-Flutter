import 'package:sqflite/sqflite.dart' hide DatabaseException;
import 'package:uuid/uuid.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/base_repository.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/purchase_model.dart';

/// Purchase repository for managing purchases
class PurchaseRepository extends BaseRepository<Purchase> {
  PurchaseRepository(Database db)
      : super(
          db: db,
          tableName: DatabaseConstants.tablePurchases,
        );

  @override
  Purchase fromMap(Map<String, dynamic> map) => Purchase.fromMap(map);

  @override
  Map<String, dynamic> toMap(Purchase item) => item.toMap();

  /// Create purchase with items and auto-increase stock
  Future<String> createPurchase({
    required String userId,
    required String supplierId,
    required List<Map<String, dynamic>> items, // [{productId, quantity, unitPrice}, ...]
    required double totalAmount,
    DateTime? purchaseDate,
    String? notes,
  }) async {
    try {
      AppLogger.info('Creating purchase for supplier: $supplierId');

      if (items.isEmpty) {
        throw ValidationException('Purchase must have at least one item');
      }

      if (totalAmount <= 0) {
        throw ValidationException('Total amount must be positive');
      }

      // Create purchase header
      final purchase = Purchase.create(
        userId: userId,
        supplierId: supplierId,
        totalAmount: totalAmount,
        purchaseDate: purchaseDate,
        notes: notes,
      );

      // Start transaction
      final purchaseId = await db.transaction<String>((txn) async {
        // Insert purchase header
        await txn.insert(
          DatabaseConstants.tablePurchases,
          purchase.toMap(),
        );

        // Insert purchase items and increase stock
        for (final item in items) {
          final productId = item['productId'] as String;
          final quantity = (item['quantity'] as num).toDouble();
          final unitPrice = (item['unitPrice'] as num).toDouble();

          if (quantity <= 0 || unitPrice <= 0) {
            throw ValidationException(
              'Invalid quantity or price for product $productId',
            );
          }

          // Insert purchase item
          final purchaseItem = PurchaseItem.create(
            purchaseId: purchase.id,
            productId: productId,
            quantity: quantity,
            unitPurchasePrice: unitPrice,
          );

          await txn.insert(
            DatabaseConstants.tablePurchaseItems,
            purchaseItem.toMap(),
          );

          // Increase stock via transaction
          final currentQty = await _getProductQuantity(txn, productId);
          final newQty = currentQty + quantity;

          // Update product quantity
          await txn.update(
            DatabaseConstants.tableProducts,
            {
              DatabaseConstants.columnProductsQuantity: newQty,
              DatabaseConstants.columnUpdatedAt:
                  DateTime.now().toIso8601String(),
            },
            where: '${DatabaseConstants.columnId} = ?',
            whereArgs: [productId],
          );

          // Record stock movement
          final movement = {
            'id': const Uuid().v4(),
            'product_id': productId,
            'previous_quantity': currentQty,
            'new_quantity': newQty,
            'reason': 'purchase',
            'user_id': userId,
            'created_at': DateTime.now().toIso8601String(),
          };

          await txn.insert(
            DatabaseConstants.tableStockMovements,
            movement,
          );
        }

        return purchase.id;
      });

      AppLogger.info('Purchase created successfully: $purchaseId');
      return purchaseId;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create purchase', e, stackTrace);
      rethrow;
    }
  }

  /// Get purchase by ID with items
  Future<Purchase?> getPurchaseWithItems(String purchaseId) async {
    try {
      final purchase = await read(purchaseId);
      if (purchase == null) return null;

      // Get purchase items
      final itemMaps = await db.query(
        DatabaseConstants.tablePurchaseItems,
        where: 'purchase_id = ?',
        whereArgs: [purchaseId],
        orderBy: '${DatabaseConstants.columnCreatedAt} ASC',
      );

      final items = itemMaps.map((m) => PurchaseItem.fromMap(m)).toList();
      return purchase.copyWith(items: items);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get purchase with items', e, stackTrace);
      rethrow;
    }
  }

  /// Get all purchases
  Future<List<Purchase>> getAllPurchases({
    int limit = 100,
    int offset = 0,
  }) async {
    try {
      return await readAll(
        orderBy: '${DatabaseConstants.columnPurchasesPurchaseDate} DESC',
        limit: limit,
        offset: offset,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get all purchases', e, stackTrace);
      rethrow;
    }
  }

  /// Get purchases by supplier
  Future<List<Purchase>> getPurchasesBySupplier(
    String supplierId, {
    int limit = 50,
  }) async {
    try {
      return await readWhere(
        where:
            '${DatabaseConstants.columnPurchasesSupplierId} = ? ORDER BY ${DatabaseConstants.columnPurchasesPurchaseDate} DESC',
        whereArgs: [supplierId],
        orderBy: null,
        limit: limit,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get purchases by supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Get purchases by user
  Future<List<Purchase>> getPurchasesByUser(
    String userId, {
    int limit = 50,
  }) async {
    try {
      return await readWhere(
        where:
            '${DatabaseConstants.columnPurchasesUserId} = ? ORDER BY ${DatabaseConstants.columnPurchasesPurchaseDate} DESC',
        whereArgs: [userId],
        orderBy: null,
        limit: limit,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get purchases by user', e, stackTrace);
      rethrow;
    }
  }

  /// Get purchases by date range
  Future<List<Purchase>> getPurchasesByDateRange(
    DateTime startDate,
    DateTime endDate, {
    int limit = 100,
  }) async {
    try {
      return await readWhere(
        where:
            '${DatabaseConstants.columnPurchasesPurchaseDate} >= ? AND ${DatabaseConstants.columnPurchasesPurchaseDate} <= ? ORDER BY ${DatabaseConstants.columnPurchasesPurchaseDate} DESC',
        whereArgs: [
          startDate.toIso8601String(),
          endDate.toIso8601String(),
        ],
        orderBy: null,
        limit: limit,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get purchases by date range', e, stackTrace);
      rethrow;
    }
  }

  /// Get purchase statistics
  Future<Map<String, dynamic>> getPurchaseStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query =
          'SELECT COUNT(*) as purchase_count, SUM(${DatabaseConstants.columnPurchasesTotalAmount}) as total_spent, '
          'AVG(${DatabaseConstants.columnPurchasesTotalAmount}) as avg_purchase FROM ${DatabaseConstants.tablePurchases}';

      var args = <dynamic>[];

      if (startDate != null && endDate != null) {
        query +=
            ' WHERE ${DatabaseConstants.columnPurchasesPurchaseDate} >= ? AND ${DatabaseConstants.columnPurchasesPurchaseDate} <= ?';
        args.addAll([startDate.toIso8601String(), endDate.toIso8601String()]);
      }

      final result = await db.rawQuery(query, args);
      if (result.isEmpty) {
        return {
          'purchase_count': 0,
          'total_spent': 0.0,
          'avg_purchase': 0.0,
        };
      }

      return {
        'purchase_count': result.first['purchase_count'] as int? ?? 0,
        'total_spent': (result.first['total_spent'] as num?)?.toDouble() ?? 0.0,
        'avg_purchase': (result.first['avg_purchase'] as num?)?.toDouble() ?? 0.0,
      };
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get purchase stats', e, stackTrace);
      rethrow;
    }
  }

  /// Get items in a purchase
  Future<List<PurchaseItem>> getPurchaseItems(String purchaseId) async {
    try {
      final itemMaps = await db.query(
        DatabaseConstants.tablePurchaseItems,
        where: 'purchase_id = ?',
        whereArgs: [purchaseId],
      );

      return itemMaps.map((m) => PurchaseItem.fromMap(m)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get purchase items', e, stackTrace);
      rethrow;
    }
  }

  /// Get purchase count
  Future<int> getPurchaseCount() async {
    try {
      return await count();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get purchase count', e, stackTrace);
      rethrow;
    }
  }

  /// Get total spent (all time)
  Future<double> getTotalSpent() async {
    try {
      final result = await db.rawQuery(
        'SELECT SUM(${DatabaseConstants.columnPurchasesTotalAmount}) as total FROM ${DatabaseConstants.tablePurchases}',
      );

      if (result.isEmpty || result.first['total'] == null) {
        return 0.0;
      }

      return (result.first['total'] as num).toDouble();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get total spent', e, stackTrace);
      rethrow;
    }
  }

  /// Helper: Get product quantity from transaction
  Future<double> _getProductQuantity(
    DatabaseExecutor txn,
    String productId,
  ) async {
    final result = await txn.query(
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
  }
}

/// Custom exception
class ProductNotFoundException extends AppException {
  ProductNotFoundException(String message) : super(message);
}
