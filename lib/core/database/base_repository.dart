import 'package:sqflite/sqflite.dart' hide DatabaseException;
import '../exceptions/app_exceptions.dart';
import '../utils/logger.dart';
import 'uuid_service.dart';

/// Base repository for all data access operations
/// Provides common CRUD operations and transaction handling
abstract class BaseRepository<T> {
  final Database db;
  final String tableName;

  BaseRepository({
    required this.db,
    required this.tableName,
  });

  /// Convert map to model instance
  T fromMap(Map<String, dynamic> map);

  /// Convert model to map for storage
  Map<String, dynamic> toMap(T item);

  /// Get the primary key field name
  String getPrimaryKeyFieldName() => 'id';

  /// Create a new record
  Future<String> create(T item) async {
    try {
      final map = toMap(item);
      await db.insert(
        tableName,
        map,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      AppLogger.database('Created record in $tableName');
      return map['id'] as String;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create record in $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to create record: $e');
    }
  }

  /// Create multiple records
  Future<List<String>> createBatch(List<T> items) async {
    try {
      final batch = db.batch();
      final ids = <String>[];

      for (final item in items) {
        final map = toMap(item);
        batch.insert(tableName, map, conflictAlgorithm: ConflictAlgorithm.replace);
        ids.add(map['id'] as String);
      }

      await batch.commit();
      AppLogger.database('Created ${items.length} records in $tableName');
      return ids;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create batch in $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to create batch: $e');
    }
  }

  /// Read a record by ID
  Future<T?> read(String id) async {
    try {
      final result = await db.query(
        tableName,
        where: '${getPrimaryKeyFieldName()} = ?',
        whereArgs: [id],
      );

      if (result.isEmpty) return null;
      return fromMap(result.first);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to read from $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to read record: $e');
    }
  }

  /// Read all records
  Future<List<T>> readAll({
    int? limit,
    int? offset,
    String? orderBy,
  }) async {
    try {
      final result = await db.query(
        tableName,
        limit: limit,
        offset: offset,
        orderBy: orderBy ?? 'created_at DESC',
      );

      return result.map((map) => fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to read all from $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to read all records: $e');
    }
  }

  /// Read records with WHERE clause
  Future<List<T>> readWhere({
    required String where,
    List<dynamic>? whereArgs,
    int? limit,
    int? offset,
    String? orderBy,
  }) async {
    try {
      final result = await db.query(
        tableName,
        where: where,
        whereArgs: whereArgs,
        limit: limit,
        offset: offset,
        orderBy: orderBy ?? 'created_at DESC',
      );

      return result.map((map) => fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to read from $tableName with where clause', e, stackTrace);
      throw DatabaseQueryException('Failed to read records: $e');
    }
  }

  /// Update a record
  Future<void> update(T item) async {
    try {
      final map = toMap(item);
      final id = map[getPrimaryKeyFieldName()] as String;

      final rowsAffected = await db.update(
        tableName,
        map,
        where: '${getPrimaryKeyFieldName()} = ?',
        whereArgs: [id],
      );

      if (rowsAffected == 0) {
        throw NotFoundException('Record not found: $id');
      }

      AppLogger.database('Updated record in $tableName: $id');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update record in $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to update record: $e');
    }
  }

  /// Update multiple records
  Future<int> updateBatch(List<T> items) async {
    try {
      final batch = db.batch();

      for (final item in items) {
        final map = toMap(item);
        final id = map[getPrimaryKeyFieldName()] as String;
        batch.update(
          tableName,
          map,
          where: '${getPrimaryKeyFieldName()} = ?',
          whereArgs: [id],
        );
      }

      final results = await batch.commit();
      AppLogger.database('Updated ${items.length} records in $tableName');
      return results.length;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update batch in $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to update batch: $e');
    }
  }

  /// Delete a record
  Future<void> delete(String id) async {
    try {
      final rowsAffected = await db.delete(
        tableName,
        where: '${getPrimaryKeyFieldName()} = ?',
        whereArgs: [id],
      );

      if (rowsAffected == 0) {
        throw NotFoundException('Record not found: $id');
      }

      AppLogger.database('Deleted record from $tableName: $id');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete from $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to delete record: $e');
    }
  }

  /// Delete records with WHERE clause
  Future<int> deleteWhere({
    required String where,
    List<dynamic>? whereArgs,
  }) async {
    try {
      final rowsAffected = await db.delete(
        tableName,
        where: where,
        whereArgs: whereArgs,
      );

      AppLogger.database('Deleted $rowsAffected records from $tableName');
      return rowsAffected;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete from $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to delete records: $e');
    }
  }

  /// Soft delete (mark as inactive)
  /// Override in subclass if needed
  Future<void> softDelete(String id) async {
    try {
      await db.update(
        tableName,
        {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
        where: '${getPrimaryKeyFieldName()} = ?',
        whereArgs: [id],
      );

      AppLogger.database('Soft deleted record from $tableName: $id');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to soft delete from $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to soft delete record: $e');
    }
  }

  /// Check if record exists
  Future<bool> exists(String id) async {
    try {
      final result = await db.query(
        tableName,
        where: '${getPrimaryKeyFieldName()} = ?',
        whereArgs: [id],
      );

      return result.isNotEmpty;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check if record exists in $tableName', e, stackTrace);
      return false;
    }
  }

  /// Get record count
  Future<int> count({String? where, List<dynamic>? whereArgs}) async {
    try {
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM $tableName ${where != null ? "WHERE $where" : ""}',
        whereArgs,
      );

      return result.first['count'] as int;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to count records in $tableName', e, stackTrace);
      return 0;
    }
  }

  /// Execute raw query
  Future<List<Map<String, dynamic>>> rawQuery(
    String query, [
    List<dynamic>? arguments,
  ]) async {
    try {
      return await db.rawQuery(query, arguments);
    } catch (e, stackTrace) {
      AppLogger.error('Raw query failed', e, stackTrace);
      throw DatabaseQueryException('Raw query failed: $e');
    }
  }

  /// Execute transaction
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) operation,
  ) async {
    try {
      return await db.transaction(operation);
    } catch (e, stackTrace) {
      AppLogger.error('Transaction failed', e, stackTrace);
      throw DatabaseQueryException('Transaction failed: $e');
    }
  }

  /// Clear all records from table
  Future<int> clear() async {
    try {
      final count = await db.delete(tableName);
      AppLogger.database('Cleared $count records from $tableName');
      return count;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear table $tableName', e, stackTrace);
      throw DatabaseQueryException('Failed to clear table: $e');
    }
  }
}

/// Exception for not found cases
class NotFoundException extends DatabaseException {
  NotFoundException(String message) : super(message);
}
