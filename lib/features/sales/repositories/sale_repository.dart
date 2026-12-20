import 'package:uuid/uuid.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/database_service.dart';
import '../../../core/exceptions/app_exceptions.dart' as app_ex;
import '../../../core/utils/logger.dart';
import '../models/sale_model.dart';
import '../models/sale_reversal_model.dart';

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

  /// Today's stats: {count, revenue, grossProfit, totalExpenses, netProfit}
  /// Uses SQLite strftime for reliable date filtering
  Future<Map<String, dynamic>> getTodayStats() async {
    final now = DateTime.now();
    // Get today's date in YYYY-MM-DD format
    final todayDate = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    // Count sales for today using strftime
    final count = await _service.rawQuery(
      'SELECT COUNT(*) as c FROM ${DatabaseConstants.tableSales} '
      'WHERE strftime(\'%Y-%m-%d\', created_at) = ?',
      [todayDate],
    );

    // Revenue for today using strftime
    final revenue = await _service.rawQuery(
      'SELECT SUM(total_amount) as total FROM ${DatabaseConstants.tableSales} '
      'WHERE strftime(\'%Y-%m-%d\', created_at) = ?',
      [todayDate],
    );

    // Calculate COGS (Cost of Goods Sold) for today using strftime
    final cogs = await _service.rawQuery(
      'SELECT SUM(si.quantity * si.cost_price_at_sale) as total '
      'FROM ${DatabaseConstants.tableSaleItems} si '
      'JOIN ${DatabaseConstants.tableSales} s ON si.sale_id = s.id '
      'WHERE strftime(\'%Y-%m-%d\', s.created_at) = ?',
      [todayDate],
    );

    // Calculate total expenses for today using strftime
    final expenses = await _service.rawQuery(
      'SELECT SUM(amount) as total FROM ${DatabaseConstants.tableExpenses} '
      'WHERE strftime(\'%Y-%m-%d\', expense_date) = ?',
      [todayDate],
    );

    final totalRevenue = (revenue.first['total'] as num?)?.toDouble() ?? 0.0;
    final totalCogs = (cogs.first['total'] as num?)?.toDouble() ?? 0.0;
    final totalExpenses = (expenses.first['total'] as num?)?.toDouble() ?? 0.0;
    final grossProfit = totalRevenue - totalCogs;
    final netProfit = grossProfit - totalExpenses;

    AppLogger.info('Today stats (${DateTime.now().toString()}): revenue=$totalRevenue, cogs=$totalCogs, expenses=$totalExpenses, grossProfit=$grossProfit, netProfit=$netProfit');

    return {
      'count': (count.first['c'] as int?) ?? 0,
      'revenue': totalRevenue,
      'grossProfit': grossProfit,
      'totalExpenses': totalExpenses,
      'netProfit': netProfit,
    };
  }

  // ==============================================================================
  // FILTERING & SORTING
  // ==============================================================================

  /// Get sales filtered by date range
  Future<List<Sale>> getSalesByDateRange(
    DateTime start,
    DateTime end, {
    int limit = 100,
  }) async {
    final rows = await _service.query(
      DatabaseConstants.tableSales,
      where: 'created_at >= ? AND created_at <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((m) => Sale.fromMap(m)).toList();
  }

  /// Get sales by payment method
  Future<List<Sale>> getSalesByPaymentMethod(
    String paymentMethod, {
    int limit = 100,
  }) async {
    final rows = await _service.query(
      DatabaseConstants.tableSales,
      where: 'payment_method = ?',
      whereArgs: [paymentMethod],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((m) => Sale.fromMap(m)).toList();
  }

  /// Get sales within a value range
  Future<List<Sale>> getSalesByValueRange(
    double minAmount,
    double maxAmount, {
    int limit = 100,
  }) async {
    final rows = await _service.query(
      DatabaseConstants.tableSales,
      where: 'total_amount >= ? AND total_amount <= ?',
      whereArgs: [minAmount, maxAmount],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((m) => Sale.fromMap(m)).toList();
  }

  /// Get all non-reversed sales
  Future<List<Sale>> getAllActiveSales({int limit = 100}) async {
    final rows = await _service.rawQuery(
      'SELECT s.* FROM ${DatabaseConstants.tableSales} s '
      'WHERE NOT EXISTS ('
      'SELECT 1 FROM ${DatabaseConstants.tableSaleReversals} sr WHERE sr.sale_id = s.id'
      ') '
      'ORDER BY s.created_at DESC '
      'LIMIT ?',
      [limit],
    );
    return rows.map((m) => Sale.fromMap(m)).toList();
  }

  /// Get all reversed sales (audit trail)
  Future<List<Sale>> getAllReversedSales({int limit = 100}) async {
    final rows = await _service.rawQuery(
      'SELECT s.* FROM ${DatabaseConstants.tableSales} s '
      'WHERE EXISTS ('
      'SELECT 1 FROM ${DatabaseConstants.tableSaleReversals} sr WHERE sr.sale_id = s.id'
      ') '
      'ORDER BY s.created_at DESC '
      'LIMIT ?',
      [limit],
    );
    return rows.map((m) => Sale.fromMap(m)).toList();
  }

  /// Check if a sale has been reversed
  Future<bool> isSaleReversed(String saleId) async {
    final rows = await _service.query(
      DatabaseConstants.tableSaleReversals,
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    return rows.isNotEmpty;
  }

  /// Get the reversal record for a sale (if exists)
  Future<SaleReversal?> getReversalBySaleId(String saleId) async {
    final rows = await _service.query(
      DatabaseConstants.tableSaleReversals,
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    if (rows.isEmpty) return null;
    return SaleReversal.fromMap(rows.first);
  }

  // ==============================================================================
  // TRANSACTION REVERSAL
  // ==============================================================================

  /// Reverse (void/cancel) a sale with full refund and stock restoration
  /// All operations happen within a single transaction for atomicity.
  /// 
  /// [saleId] - The sale to reverse
  /// [reversedBy] - User ID of the person performing the reversal
  /// [reason] - Optional reason for reversal
  /// [notes] - Optional additional notes
  /// 
  /// Throws: [SaleNotFoundException] if sale not found
  /// Throws: [AppException] if sale already reversed
  Future<String> reverseSale({
    required String saleId,
    required String reversedBy,
    String? reason,
    String? notes,
  }) async {
    try {
      final reversal = SaleReversal.create(
        saleId: saleId,
        reversedBy: reversedBy,
        reason: reason,
        notes: notes,
      );

      await _service.transaction<void>((txn) async {
        // Verify sale exists
        final saleRows = await txn.query(
          DatabaseConstants.tableSales,
          where: '${DatabaseConstants.columnId} = ?',
          whereArgs: [saleId],
        );
        if (saleRows.isEmpty) {
          throw app_ex.SaleNotFoundException('Sale not found: $saleId');
        }

        // Check if already reversed
        final reversalRows = await txn.query(
          DatabaseConstants.tableSaleReversals,
          where: 'sale_id = ?',
          whereArgs: [saleId],
        );
        if (reversalRows.isNotEmpty) {
          throw app_ex.ValidationException('Sale $saleId is already reversed');
        }

        // Get all sale items
        final itemRows = await txn.query(
          DatabaseConstants.tableSaleItems,
          where: 'sale_id = ?',
          whereArgs: [saleId],
        );

        // Restore stock for each item
        for (final row in itemRows) {
          final productId = row['product_id'] as String;
          final quantity = (row['quantity'] as num).toDouble();

          // Get current stock
          final productRows = await txn.query(
            DatabaseConstants.tableProducts,
            columns: [DatabaseConstants.columnProductsQuantity],
            where: '${DatabaseConstants.columnId} = ?',
            whereArgs: [productId],
          );
          if (productRows.isNotEmpty) {
            final currentQty =
                (productRows.first[DatabaseConstants.columnProductsQuantity]
                        as num)
                    .toDouble();
            final newQty = currentQty + quantity;

            // Update stock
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

            // Record stock movement (reversal)
            await txn.insert(
              DatabaseConstants.tableStockMovements,
              {
                'id': const Uuid().v4(),
                'product_id': productId,
                'previous_quantity': currentQty,
                'new_quantity': newQty,
                'reason': 'reversal',
                'user_id': reversedBy,
                'created_at': DateTime.now().toIso8601String(),
              },
            );
          }
        }

        // Create reversal record
        await txn.insert(
          DatabaseConstants.tableSaleReversals,
          reversal.toMap(),
        );

        AppLogger.info('Sale reversed: $saleId by $reversedBy (${reversal.id})');
      });

      return reversal.id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to reverse sale', e, stackTrace);
      rethrow;
    }
  }

  /// Get all reversals (paginated)
  Future<List<SaleReversal>> getAllReversals({int limit = 100}) async {
    final rows = await _service.query(
      DatabaseConstants.tableSaleReversals,
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(SaleReversal.fromMap).toList();
  }

  /// Get reversals within a date range
  Future<List<SaleReversal>> getReversalsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final rows = await _service.query(
      DatabaseConstants.tableSaleReversals,
      where: 'created_at >= ? AND created_at <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
    );
    return rows.map(SaleReversal.fromMap).toList();
  }

  /// Count total reversals
  Future<int> getReversalCount() async {
    final rows = await _service.rawQuery(
      'SELECT COUNT(*) as c FROM ${DatabaseConstants.tableSaleReversals}',
    );
    return (rows.first['c'] as int?) ?? 0;
  }
}
