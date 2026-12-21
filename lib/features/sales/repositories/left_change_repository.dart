import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../models/left_change_model.dart';
import '../../../core/utils/logger.dart';
import '../../../core/exceptions/app_exceptions.dart';

/// Repository for managing left change transactions
class LeftChangeRepository {
  static const String tableName = 'left_change';

  final Database db;

  LeftChangeRepository(this.db);

  /// Record customer change transaction (all types)
  Future<String> recordLeftChange({
    required String saleId,
    required double totalChangeNeeded,
    required double changeGiven,
    required double changePending,
    required ChangeType changeType,
    required ChangeStatus status,
    String? notes,
    String? cashierId,
  }) async {
    try {
      final id = const Uuid().v4();
      final now = DateTime.now();

      await db.insert(
        tableName,
        {
          'id': id,
          'sale_id': saleId,
          'amount_left': totalChangeNeeded,
          'change_given': changeGiven,
          'change_pending': changePending,
          'change_type': changeType.value,
          'notes': notes,
          'status': status.value,
          'cashier_id': cashierId,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      AppLogger.info(
          'Change recorded: $id for sale $saleId (Total: \$$totalChangeNeeded, Given: \$$changeGiven, Pending: \$$changePending)');
      return id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to record change', e, stackTrace);
      rethrow;
    }
  }

  /// Get left change by ID
  Future<LeftChange?> getById(String id) async {
    try {
      final results = await db.query(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
      );

      if (results.isEmpty) {
        return null;
      }

      return LeftChange.fromMap(results.first);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get left change by ID', e, stackTrace);
      rethrow;
    }
  }

  /// Get left change by sale ID
  Future<LeftChange?> getBySaleId(String saleId) async {
    try {
      final results = await db.query(
        tableName,
        where: 'sale_id = ?',
        whereArgs: [saleId],
      );

      if (results.isEmpty) {
        return null;
      }

      return LeftChange.fromMap(results.first);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get left change by sale ID', e, stackTrace);
      rethrow;
    }
  }

  /// Get all pending left changes (includes partial)
  Future<List<LeftChange>> getPendingChanges() async {
    try {
      final results = await db.query(
        tableName,
        where: 'status = ? OR status = ?',
        whereArgs: ['pending', 'partial'],
        orderBy: 'created_at DESC',
      );

      return results.map((map) => LeftChange.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get pending changes', e, stackTrace);
      rethrow;
    }
  }

  /// Get all settled left changes (includes completed and customer declined)
  Future<List<LeftChange>> getSettledChanges() async {
    try {
      final results = await db.query(
        tableName,
        where: 'status = ? OR status = ? OR status = ?',
        whereArgs: ['settled', 'completed', 'declined'],
        orderBy: 'created_at DESC',
      );

      return results.map((map) => LeftChange.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get settled changes', e, stackTrace);
      rethrow;
    }
  }

  /// Get all left changes (pending and settled)
  Future<List<LeftChange>> getAllChanges() async {
    try {
      final results = await db.query(
        tableName,
        orderBy: 'created_at DESC',
      );

      return results.map((map) => LeftChange.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get all changes', e, stackTrace);
      rethrow;
    }
  }

  /// Get today's left changes
  Future<List<LeftChange>> getTodayChanges() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay =
          DateTime(today.year, today.month, today.day, 23, 59, 59);

      final results = await db.query(
        tableName,
        where:
            'created_at >= ? AND created_at <= ?',
        whereArgs: [
          startOfDay.toIso8601String(),
          endOfDay.toIso8601String(),
        ],
        orderBy: 'created_at DESC',
      );

      return results.map((map) => LeftChange.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get today changes', e, stackTrace);
      rethrow;
    }
  }

  /// Get left changes for date range
  Future<List<LeftChange>> getChangesByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final results = await db.query(
        tableName,
        where:
            'created_at >= ? AND created_at <= ?',
        whereArgs: [
          startDate.toIso8601String(),
          endDate.toIso8601String(),
        ],
        orderBy: 'created_at DESC',
      );

      return results.map((map) => LeftChange.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get changes by date range', e, stackTrace);
      rethrow;
    }
  }

  /// Mark change as settled
  Future<void> markAsSettled(String id) async {
    try {
      final change = await getById(id);
      if (change == null) {
        throw Exception('Left change not found: $id');
      }

      final updatedChange = change.copyWith(
        status: ChangeStatus.settled,
        updatedAt: DateTime.now(),
      );

      await db.update(
        tableName,
        updatedChange.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );

      AppLogger.info('Left change marked as settled: $id');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to mark change as settled', e, stackTrace);
      rethrow;
    }
  }

  /// Mark change as pending
  Future<void> markAsPending(String id) async {
    try {
      final change = await getById(id);
      if (change == null) {
        throw Exception('Left change not found: $id');
      }

      final updatedChange = change.copyWith(
        status: ChangeStatus.pending,
        updatedAt: DateTime.now(),
      );

      await db.update(
        tableName,
        updatedChange.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );

      AppLogger.info('Left change marked as pending: $id');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to mark change as pending', e, stackTrace);
      rethrow;
    }
  }

  /// Update notes for left change
  Future<void> updateNotes(String id, String notes) async {
    try {
      await db.update(
        tableName,
        {
          'notes': notes,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      AppLogger.info('Left change notes updated: $id');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update change notes', e, stackTrace);
      rethrow;
    }
  }

  /// Get total pending change amount
  /// Get total pending change amount (includes partial)
  Future<double> getTotalPendingAmount() async {
    try {
      final results = await db.rawQuery(
        'SELECT SUM(change_pending) as total FROM $tableName WHERE status = "pending" OR status = "partial"',
      );

      if (results.isEmpty || results.first['total'] == null) {
        return 0.0;
      }

      return (results.first['total'] as num).toDouble();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get total pending amount', e, stackTrace);
      return 0.0;
    }
  }

  /// Get today's total change amount
  Future<double> getTodayTotalAmount() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay =
          DateTime(today.year, today.month, today.day, 23, 59, 59);

      final results = await db.rawQuery(
        'SELECT SUM(amount_left) as total FROM $tableName '
        'WHERE created_at >= ? AND created_at <= ?',
        [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
      );

      if (results.isEmpty || results.first['total'] == null) {
        return 0.0;
      }

      return (results.first['total'] as num).toDouble();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get today total amount', e, stackTrace);
      return 0.0;
    }
  }

  /// Get count of pending changes (includes partial)
  Future<int> getPendingCount() async {
    try {
      final results = await db.rawQuery(
        'SELECT COUNT(*) as count FROM $tableName WHERE status = "pending" OR status = "partial"',
      );

      if (results.isEmpty) {
        return 0;
      }

      return (results.first['count'] as int?) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get pending count', e, stackTrace);
      return 0;
    }
  }

  /// Delete left change record
  Future<void> delete(String id) async {
    try {
      await db.delete(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
      );

      AppLogger.info('Left change deleted: $id');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete left change', e, stackTrace);
      rethrow;
    }
  }
}
