import 'package:sqflite/sqflite.dart';
import '../utils/logger.dart';

/// SQL Query builder for TuckPro
/// Provides type-safe, fluent SQL query construction
class QueryBuilder {
  String? _select;
  String? _from;
  String? _where;
  List<dynamic>? _whereArgs;
  String? _orderBy;
  String? _groupBy;
  String? _having;
  int? _limit;
  int? _offset;
  String? _join;

  /// Start a SELECT query
  QueryBuilder select(List<String> columns) {
    _select = 'SELECT ${columns.join(", ")}';
    return this;
  }

  /// Select all columns
  QueryBuilder selectAll() {
    _select = 'SELECT *';
    return this;
  }

  /// Set FROM clause
  QueryBuilder from(String table) {
    _from = 'FROM $table';
    return this;
  }

  /// Add WHERE clause
  QueryBuilder where(String condition, [List<dynamic>? args]) {
    _where = condition;
    _whereArgs = args;
    return this;
  }

  /// Add AND condition to WHERE clause
  QueryBuilder and(String condition) {
    if (_where != null) {
      _where = '($_where) AND ($condition)';
    } else {
      _where = condition;
    }
    return this;
  }

  /// Add OR condition to WHERE clause
  QueryBuilder or(String condition) {
    if (_where != null) {
      _where = '($_where) OR ($condition)';
    } else {
      _where = condition;
    }
    return this;
  }

  /// Add INNER JOIN
  QueryBuilder innerJoin(
    String joinTable,
    String joinCondition,
  ) {
    _join = 'INNER JOIN $joinTable ON $joinCondition';
    return this;
  }

  /// Add LEFT JOIN
  QueryBuilder leftJoin(
    String joinTable,
    String joinCondition,
  ) {
    _join = 'LEFT JOIN $joinTable ON $joinCondition';
    return this;
  }

  /// Add GROUP BY clause
  QueryBuilder groupBy(List<String> columns) {
    _groupBy = 'GROUP BY ${columns.join(", ")}';
    return this;
  }

  /// Add HAVING clause
  QueryBuilder having(String condition) {
    _having = 'HAVING $condition';
    return this;
  }

  /// Add ORDER BY clause
  QueryBuilder orderBy(List<String> columns, {bool ascending = true}) {
    final order = ascending ? 'ASC' : 'DESC';
    _orderBy = 'ORDER BY ${columns.map((c) => '$c $order').join(", ")}';
    return this;
  }

  /// Add LIMIT clause
  QueryBuilder limit(int count) {
    _limit = count;
    return this;
  }

  /// Add OFFSET clause
  QueryBuilder offset(int count) {
    _offset = count;
    return this;
  }

  /// Build the SQL query
  String build() {
    final parts = <String>[];

    if (_select != null) parts.add(_select!);
    if (_from != null) parts.add(_from!);
    if (_join != null) parts.add(_join!);
    if (_where != null) parts.add('WHERE $_where');
    if (_groupBy != null) parts.add(_groupBy!);
    if (_having != null) parts.add(_having!);
    if (_orderBy != null) parts.add(_orderBy!);
    if (_limit != null) parts.add('LIMIT $_limit');
    if (_offset != null) parts.add('OFFSET $_offset');

    return parts.join(' ');
  }

  /// Get query arguments
  List<dynamic>? getArgs() => _whereArgs;

  /// Execute query and return results
  Future<List<Map<String, dynamic>>> execute(Database db) async {
    final query = build();
    final args = getArgs();

    AppLogger.database('Executing query: $query');

    try {
      return await db.rawQuery(query, args);
    } catch (e) {
      AppLogger.error('Query execution failed', e);
      rethrow;
    }
  }
}

/// Database transaction helper
class TransactionHelper {
  /// Execute multiple operations in a transaction
  /// All operations succeed or all fail (atomic)
  static Future<T> runTransaction<T>(
    Database db,
    Future<T> Function(Transaction txn) operation,
  ) async {
    try {
      AppLogger.database('Starting transaction');
      final result = await db.transaction(operation);
      AppLogger.database('Transaction completed successfully');
      return result;
    } catch (e) {
      AppLogger.error('Transaction failed', e);
      rethrow;
    }
  }

  /// Execute batch operations
  /// More efficient for multiple inserts/updates
  static Future<List<Object?>> runBatch(
    Database db,
    void Function(Batch batch) operations,
  ) async {
    try {
      AppLogger.database('Starting batch operation');
      final batch = db.batch();
      operations(batch);
      final results = await batch.commit();
      AppLogger.database('Batch operation completed: ${results.length} items');
      return results;
    } catch (e) {
      AppLogger.error('Batch operation failed', e);
      rethrow;
    }
  }
}

/// Database migration helper
class MigrationHelper {
  /// Add a column to a table
  static Future<void> addColumn(
    Database db,
    String tableName,
    String columnDefinition,
  ) async {
    try {
      final sql = 'ALTER TABLE $tableName ADD COLUMN $columnDefinition';
      await db.execute(sql);
      AppLogger.database('Added column to $tableName');
    } catch (e) {
      AppLogger.error('Failed to add column', e);
      rethrow;
    }
  }

  /// Rename a column (requires recreating table in SQLite)
  static Future<void> renameColumn(
    Database db,
    String tableName,
    String oldName,
    String newName,
  ) async {
    try {
      // SQLite doesn't support direct column rename, requires table recreation
      AppLogger.warning('Column rename requires manual migration for $tableName');
      // This would require complex table recreation logic
      throw UnsupportedError('Use manual migration for column renames');
    } catch (e) {
      AppLogger.error('Failed to rename column', e);
      rethrow;
    }
  }

  /// Create an index
  static Future<void> createIndex(
    Database db,
    String indexName,
    String tableName,
    List<String> columns, {
    bool unique = false,
  }) async {
    try {
      final uniqueStr = unique ? 'UNIQUE' : '';
      final sql =
          'CREATE $uniqueStr INDEX IF NOT EXISTS $indexName ON $tableName (${columns.join(", ")})';
      await db.execute(sql);
      AppLogger.database('Created index: $indexName');
    } catch (e) {
      AppLogger.error('Failed to create index', e);
      rethrow;
    }
  }

  /// Drop an index
  static Future<void> dropIndex(Database db, String indexName) async {
    try {
      await db.execute('DROP INDEX IF EXISTS $indexName');
      AppLogger.database('Dropped index: $indexName');
    } catch (e) {
      AppLogger.error('Failed to drop index', e);
      rethrow;
    }
  }
}

/// Database statistics and analysis helper
class DatabaseStatsHelper {
  /// Get table row count
  static Future<int> getTableRowCount(
    Database db,
    String tableName,
  ) async {
    try {
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
      return result.first['count'] as int;
    } catch (e) {
      AppLogger.error('Failed to get table row count', e);
      return 0;
    }
  }

  /// Get database size
  static Future<int> getDatabaseSize(Database db) async {
    try {
      final result = await db.rawQuery('SELECT page_count * page_size as size FROM pragma_page_count(), pragma_page_size()');
      return result.first['size'] as int;
    } catch (e) {
      AppLogger.error('Failed to get database size', e);
      return 0;
    }
  }

  /// Get all table names
  static Future<List<String>> getAllTableNames(Database db) async {
    try {
      final result = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'");
      return result.map((row) => row['name'] as String).toList();
    } catch (e) {
      AppLogger.error('Failed to get table names', e);
      return [];
    }
  }

  /// Get table info
  static Future<List<Map<String, dynamic>>> getTableInfo(
    Database db,
    String tableName,
  ) async {
    try {
      return await db.rawQuery('PRAGMA table_info($tableName)');
    } catch (e) {
      AppLogger.error('Failed to get table info', e);
      return [];
    }
  }

  /// Optimize database (VACUUM and ANALYZE)
  static Future<void> optimizeDatabase(Database db) async {
    try {
      AppLogger.database('Starting database optimization');
      await db.execute('VACUUM');
      await db.execute('ANALYZE');
      AppLogger.database('Database optimization completed');
    } catch (e) {
      AppLogger.error('Failed to optimize database', e);
      rethrow;
    }
  }

  /// Generate database statistics
  static Future<Map<String, dynamic>> generateStatistics(Database db) async {
    try {
      final tables = await getAllTableNames(db);
      final stats = <String, dynamic>{};

      for (final table in tables) {
        stats[table] = await getTableRowCount(db, table);
      }

      final dbSize = await getDatabaseSize(db);

      return {
        'tables': stats,
        'totalTables': tables.length,
        'databaseSize': dbSize,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      AppLogger.error('Failed to generate statistics', e);
      return {};
    }
  }
}
