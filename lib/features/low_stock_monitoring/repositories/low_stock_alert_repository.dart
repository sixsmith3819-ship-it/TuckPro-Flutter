import 'package:tuckpro_app/core/database/database_service.dart';
import 'package:tuckpro_app/core/constants/database_constants.dart';
import 'package:tuckpro_app/core/exceptions/app_exceptions.dart' as app_ex;
import 'package:tuckpro_app/core/utils/logger.dart';
import 'package:tuckpro_app/features/products/models/product_model.dart';
import 'package:uuid/uuid.dart';
import '../models/low_stock_alert_model.dart';
import '../models/stock_status_model.dart';

/// Repository for managing low stock alerts
class LowStockAlertRepository {
  final DatabaseService _database;

  LowStockAlertRepository({required DatabaseService database})
      : _database = database;

  // ---- CRUD ----

  Future<LowStockAlert> createAlert(LowStockAlert alert) async {
    try {
      await _database.insert(DatabaseConstants.tableLowStockAlerts, alert.toMap());
      return alert;
    } catch (e) {
      throw app_ex.DatabaseException('Failed to create low stock alert: $e');
    }
  }

  Future<LowStockAlert?> getAlertById(String id) async {
    try {
      final rows = await _database.query(
        DatabaseConstants.tableLowStockAlerts,
        where: 'id = ?',
        whereArgs: [id],
      );
      return rows.isEmpty ? null : LowStockAlert.fromMap(rows.first);
    } catch (e) {
      throw app_ex.DatabaseException('Failed to get alert by id: $e');
    }
  }

  Future<LowStockAlert?> getAlertByProductId(String productId) async {
    try {
      final rows = await _database.query(
        DatabaseConstants.tableLowStockAlerts,
        where: 'product_id = ?',
        whereArgs: [productId],
      );
      return rows.isEmpty ? null : LowStockAlert.fromMap(rows.first);
    } catch (e) {
      throw app_ex.DatabaseException('Failed to get alert by product id: $e');
    }
  }

  Future<List<LowStockAlert>> getAllAlerts() async {
    try {
      final rows = await _database.query(
        DatabaseConstants.tableLowStockAlerts,
        orderBy: 'created_at DESC',
      );
      final alerts = rows.map(LowStockAlert.fromMap).toList();
      // Populate product relationship
      for (final alert in alerts) {
        final productRows = await _database.query(
          DatabaseConstants.tableProducts,
          where: 'id = ?',
          whereArgs: [alert.productId],
        );
        if (productRows.isNotEmpty) {
          alert.product = Product.fromMap(productRows.first);
        }
      }
      return alerts;
    } catch (e) {
      throw app_ex.DatabaseException('Failed to get all alerts: $e');
    }
  }

  Future<void> updateAlert(LowStockAlert alert) async {
    try {
      final map = alert.toMap();
      map['updated_at'] = DateTime.now().toIso8601String();
      await _database.update(
        DatabaseConstants.tableLowStockAlerts,
        map,
        where: 'id = ?',
        whereArgs: [alert.id],
      );
    } catch (e) {
      throw app_ex.DatabaseException('Failed to update alert: $e');
    }
  }

  Future<void> deleteAlert(String id) async {
    try {
      await _database.delete(
        DatabaseConstants.tableLowStockAlerts,
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      throw app_ex.DatabaseException('Failed to delete alert: $e');
    }
  }

  // ---- Smart creation ----

  /// Creates an alert for [product] only if one does not already exist as active.
  Future<LowStockAlert?> createAlertIfNeeded(Product product) async {
    try {
      final existing = await getAlertByProductId(product.id);
      if (existing != null && existing.isActive) {
        AppLogger.info('Alert already exists and is active for ${product.name}');
        return null;
      }

      final level = _calculateAlertLevel(product);
      if (level == null) {
        AppLogger.info('No alert needed for ${product.name} (qty: ${product.quantity}, min: ${product.minStockLevel})');
        return null;
      }

      final alert = LowStockAlert(
        id: const Uuid().v4(),
        productId: product.id,
        status: 'active',
        alertLevel: level.toDBString(),
        quantityAtAlert: product.quantity,
        minStockLevel: product.minStockLevel,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      
      AppLogger.info('Creating ${level.displayName} alert for ${product.name} (qty: ${product.quantity})');
      return createAlert(alert);
    } catch (e) {
      throw app_ex.DatabaseException('Failed to create alert if needed: $e');
    }
  }

  // ---- Status transitions ----

  Future<void> resolveAlert(String alertId) async {
    final alert = await getAlertById(alertId);
    if (alert == null) throw Exception('Alert not found: $alertId');
    await updateAlert(alert.copyWith(
      status: 'resolved',
      resolvedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> snoozeAlert(String alertId, Duration duration) async {
    final alert = await getAlertById(alertId);
    if (alert == null) throw Exception('Alert not found: $alertId');
    await updateAlert(alert.copyWith(
      status: 'snoozed',
      snoozedUntil: DateTime.now().add(duration),
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> dismissAlert(String alertId) async {
    final alert = await getAlertById(alertId);
    if (alert == null) throw Exception('Alert not found: $alertId');
    await updateAlert(alert.copyWith(
      status: 'dismissed',
      updatedAt: DateTime.now(),
    ));
  }

  // ---- Filtered queries ----

  Future<List<LowStockAlert>> getActiveAlerts() async {
    try {
      final rows = await _database.rawQuery(
        "SELECT * FROM ${DatabaseConstants.tableLowStockAlerts} "
        "WHERE status = 'active' OR "
        "      (status = 'snoozed' AND snoozed_until < ?) "
        "ORDER BY created_at DESC",
        [DateTime.now().toIso8601String()],
      );
      final alerts = rows.map(LowStockAlert.fromMap).toList();
      // Populate product relationship
      for (final alert in alerts) {
        final productRows = await _database.query(
          DatabaseConstants.tableProducts,
          where: 'id = ?',
          whereArgs: [alert.productId],
        );
        if (productRows.isNotEmpty) {
          alert.product = Product.fromMap(productRows.first);
        }
      }
      return alerts;
    } catch (e) {
      throw app_ex.DatabaseException('Failed to get active alerts: $e');
    }
  }

  Future<List<LowStockAlert>> getAlertsByLevel(AlertLevel level) async {
    try {
      final rows = await _database.query(
        DatabaseConstants.tableLowStockAlerts,
        where: "alert_level = ? AND status = 'active'",
        whereArgs: [level.toDBString()],
        orderBy: 'created_at DESC',
      );
      final alerts = rows.map(LowStockAlert.fromMap).toList();
      // Populate product relationship
      for (final alert in alerts) {
        final productRows = await _database.query(
          DatabaseConstants.tableProducts,
          where: 'id = ?',
          whereArgs: [alert.productId],
        );
        if (productRows.isNotEmpty) {
          alert.product = Product.fromMap(productRows.first);
        }
      }
      return alerts;
    } catch (e) {
      throw app_ex.DatabaseException('Failed to get alerts by level: $e');
    }
  }

  Future<List<LowStockAlert>> searchAlerts(String query) async {
    try {
      final rows = await _database.rawQuery(
        '''
        SELECT a.* FROM ${DatabaseConstants.tableLowStockAlerts} a
        JOIN ${DatabaseConstants.tableProducts} p ON a.product_id = p.id
        WHERE p.name LIKE ?
        ORDER BY a.created_at DESC
        ''',
        ['%$query%'],
      );
      final alerts = rows.map(LowStockAlert.fromMap).toList();
      // Populate product relationship
      for (final alert in alerts) {
        final productRows = await _database.query(
          DatabaseConstants.tableProducts,
          where: 'id = ?',
          whereArgs: [alert.productId],
        );
        if (productRows.isNotEmpty) {
          alert.product = Product.fromMap(productRows.first);
        }
      }
      return alerts;
    } catch (e) {
      throw app_ex.DatabaseException('Failed to search alerts: $e');
    }
  }

  // ---- Statistics ----

  Future<int> getActiveAlertCount() async {
    final rows = await _database.rawQuery(
      "SELECT COUNT(*) as c FROM ${DatabaseConstants.tableLowStockAlerts} "
      "WHERE status = 'active'",
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<int> getCriticalAlertCount() async {
    final rows = await _database.rawQuery(
      "SELECT COUNT(*) as c FROM ${DatabaseConstants.tableLowStockAlerts} "
      "WHERE status = 'active' AND alert_level = 'critical'",
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<int> getOutOfStockCount() async {
    final rows = await _database.rawQuery(
      "SELECT COUNT(*) as c FROM ${DatabaseConstants.tableLowStockAlerts} "
      "WHERE status = 'active' AND alert_level = 'outOfStock'",
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<int> getLowStockCount() async {
    final rows = await _database.rawQuery(
      "SELECT COUNT(*) as c FROM ${DatabaseConstants.tableLowStockAlerts} "
      "WHERE status = 'active' AND alert_level = 'low'",
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<Map<String, int>> getAlertStats() async {
    return {
      'total_active': await getActiveAlertCount(),
      'critical_count': await getCriticalAlertCount(),
      'low_stock_count': await getLowStockCount(),
      'out_of_stock_count': await getOutOfStockCount(),
    };
  }

  // ---- Maintenance ----

  Future<void> removeResolvedAlerts(
      {Duration olderThan = const Duration(days: 30)}) async {
    final cutoff = DateTime.now().subtract(olderThan).toIso8601String();
    await _database.delete(
      DatabaseConstants.tableLowStockAlerts,
      where: "status = 'resolved' AND resolved_at < ?",
      whereArgs: [cutoff],
    );
  }

  Future<void> unsnoozeExpiredAlerts() async {
    await _database.update(
      DatabaseConstants.tableLowStockAlerts,
      {
        'status': 'active',
        'snoozed_until': null,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: "status = 'snoozed' AND snoozed_until < ?",
      whereArgs: [DateTime.now().toIso8601String()],
    );
  }

  // ---- Private helpers ----

  AlertLevel? _calculateAlertLevel(Product product) {
    // Out of stock: quantity is zero or negative
    if (product.quantity <= 0) return AlertLevel.outOfStock;
    // Critical: quantity below 50% of minimum stock level
    if (product.quantity < product.minStockLevel * 0.5) return AlertLevel.critical;
    // Low stock: quantity at or below minimum stock level
    if (product.quantity <= product.minStockLevel) return AlertLevel.low;
    return null;
  }
}
