import 'package:sqflite/sqflite.dart' hide DatabaseException;
import 'package:uuid/uuid.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/database_service.dart';
import '../../../core/exceptions/app_exceptions.dart' as app_ex;
import '../../../core/utils/logger.dart';
import '../models/sale_model.dart';

/// Repository for POS sales: creation with atomic stock deduction,
/// history queries and revenue statistics.
class SaleRepository {
  final DatabaseService _service;

  SaleRepository(this._service);

  /// Create a sale, its items, deduct stock and record stock movements
  /// all inside a single database transaction.
  ///
  /// [items] entries: {productId, quantity, unitPrice, costPrice}
  /// Returns the new sale id.
  Future<String> createSale({
    required String userId,
    required PaymentMethod paymentMethod,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    try {
      if (items.isEmpty) {
        throw app_ex.ValidationException('Sale must contain at least one item');
      }

      // Pre-validate all line items before touching the database
      double total = 0;
      final prepared = <({
        String productId,
        double quantity,
        double unitPrice,
        double costPrice,
        double subtotal,
      })>[];

      for (final item in items) {
        final productId = item['productId'] as String;
        final quantity = (item['quantity'] as num).toDouble();
        final unitPrice = (item['unitPrice'] as num).toDouble();
        final costPrice = (item['costPrice'] as num?)?.toDouble() ?? 0;

        if (quantity <= 0) {
          throw app_ex.ValidationException(
              'Quantity must be greater than zero for product $productId');
        }
        if (unitPrice < 0) {
          throw app_ex.ValidationException(
              'Unit price cannot be negative for product $productId');
        }

        final subtotal = quantity * unitPrice;
        total += subtotal;
        prepared.add((
          productId: productId,
          quantity: quantity,
          unitPrice: unitPrice,
          costPrice: costPrice,
          subtotal: subtotal,
        ));
      }

      if (total <= 0) {
        throw app_ex.ValidationException('Sale total must be positive');
      }

      final sale = Sale.create(
        userId: userId,
        totalAmount: total,
        paymentMethod: paymentMethod,
        notes: notes,
      );

      final saleId = await _service.transaction<String>((txn) async {
        // Insert sale header
        await txn.insert(
          DatabaseConstants.tableSales,
          sale.toMap(),
        );

        for (final line in prepared) {
          // Read current stock inside the transaction
          final rows = await txn.query(
            DatabaseConstants.tableProducts,
            columns: [DatabaseConstants.columnProductsQuantity],
            where: '${DatabaseConstants.columnId} = ?',
            whereArgs: [line.productId],
          );
          if (rows.isEmpty) {
            throw app_ex.ProductNotFoundException(
                'Product not found: ${line.productId}');
          }

          final currentQty =
              (rows.first[DatabaseConstants.columnProductsQuantity] as num)
                  .toDouble();
          if (currentQty < line.quantity) {
            throw app_ex.InsufficientStockException(
              requested: line.quantity,
              available: currentQty,
            );
          }
          final newQty = currentQty - line.quantity;

          // Insert sale line item
          final saleItem = SaleItem(
            id: const Uuid().v4(),
            saleId: sale.id,
            productId: line.productId,
            quantity: line.quantity,
            unitPrice: line.unitPrice,
            subtotal: line.subtotal,
            costPriceAtSale: line.costPrice,
            createdAt: DateTime.now(),
          );
          await txn.insert(
            DatabaseConstants.tableSaleItems,
            saleItem.toMap(),
          );

          // Deduct stock
          await txn.update(
            DatabaseConstants.tableProducts,
            {
              DatabaseConstants.columnProductsQuantity: newQty,
              DatabaseConstants.columnUpdatedAt:
                  DateTime.now().toIso8601String(),
            },
            where: '${DatabaseConstants.columnId} = ?',
            whereArgs: [line.productId],
          );

          // Record stock movement
          await txn.insert(
            DatabaseConstants.tableStockMovements,
            {
              'id': const Uuid().v4(),
              'product_id': line.productId,
              'previous_quantity': currentQty,
              'new_quantity': newQty,
              'reason': 'sale',
              'user_id': userId,
              'created_at': DateTime.now().toIso8601String(),
            },
          );
        }

        return sale.id;
      });

      AppLogger.info('Sale created successfully: $saleId (total: $total)');
      return saleId;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create sale', e, stackTrace);
      rethrow;
    }
  }

  /// Get a sale with its line items
  Future<Sale?> getSaleWithItems(String saleId) async {
    final sales = await _service.query(
      DatabaseConstants.tableSales,
      where: '${DatabaseConstants.columnId} = ?',
      whereArgs: [saleId],
    );
    if (sales.isEmpty) return null;

    final items = await _service.query(
      DatabaseConstants.tableSaleItems,
      where: 'sale_id = ?',
      whereArgs: [saleId],
      orderBy: 'created_at ASC',
    );

    return Sale.fromMap(
      sales.first,
      items: items.map(SaleItem.fromMap).toList(),
    );
  }

  /// All sales, newest first
  Future<List<Sale>> getAllSales({int limit = 100}) async {
    final rows = await _service.query(
      DatabaseConstants.tableSales,
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((m) => Sale.fromMap(m)).toList();
  }

  /// Sales created between two dates (inclusive)
  Future<List<Sale>> getSalesByDateRange(DateTime start, DateTime end) async {
    final rows = await _service.query(
      DatabaseConstants.tableSales,
      where: 'created_at >= ? AND created_at <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
    );
    return rows.map((m) => Sale.fromMap(m)).toList();
  }

  /// Total number of sales
  Future<int> getSalesCount() async {
    final rows = await _service.rawQuery(
      'SELECT COUNT(*) as c FROM ${DatabaseConstants.tableSales}',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Total revenue (all time or within a date range)
  Future<double> getTotalRevenue({DateTime? start, DateTime? end}) async {
    var sql =
        'SELECT SUM(total_amount) as total FROM ${DatabaseConstants.tableSales}';
    final args = <dynamic>[];
    if (start != null && end != null) {
      sql += ' WHERE created_at >= ? AND created_at <= ?';
      args.addAll([start.toIso8601String(), end.toIso8601String()]);
    }
    final rows = await _service.rawQuery(sql, args);
    return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Today's stats: {count, revenue}
  Future<Map<String, dynamic>> getTodayStats() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));

    final count = await _service.rawQuery(
      'SELECT COUNT(*) as c FROM ${DatabaseConstants.tableSales} '
      'WHERE created_at >= ? AND created_at < ?',
      [start.toIso8601String(), end.toIso8601String()],
    );
    final revenue = await _service.rawQuery(
      'SELECT SUM(total_amount) as total FROM ${DatabaseConstants.tableSales} '
      'WHERE created_at >= ? AND created_at < ?',
      [start.toIso8601String(), end.toIso8601String()],
    );

    return {
      'count': (count.first['c'] as int?) ?? 0,
      'revenue': (revenue.first['total'] as num?)?.toDouble() ?? 0.0,
    };
  }
}
