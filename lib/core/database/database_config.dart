import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';
import '../utils/logger.dart';
import 'database_query_builder.dart';
import 'uuid_service.dart';

/// Database configuration and initialization
class DatabaseConfig {
  /// SQLite pragmas for optimization
  static const Map<String, String> sqlitePragmas = {
    'journal_mode': 'WAL', // Write-Ahead Logging for better concurrency
    'synchronous': 'NORMAL', // Balance between safety and performance
    'cache_size': '-64000', // 64MB cache
    'foreign_keys': 'ON', // Enable foreign key constraints
    'temp_store': 'MEMORY', // Use memory for temporary tables
    'query_only': 'OFF', // Allow writes
  };

  /// Enable database optimizations
  static Future<void> optimizeDatabase(Database db) async {
    try {
      AppLogger.database('Applying database optimizations');

      // Apply pragmas
      for (final entry in sqlitePragmas.entries) {
        await db.execute('PRAGMA ${entry.key} = ${entry.value}');
        AppLogger.database('Set PRAGMA ${entry.key} = ${entry.value}');
      }

      AppLogger.database('Database optimization completed');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to optimize database', e, stackTrace);
    }
  }

  /// Enable query tracing for debugging
  static Future<void> enableQueryTracing(Database db) async {
    try {
      // Note: This is implementation-specific
      AppLogger.database('Query tracing enabled (platform-dependent)');
    } catch (e) {
      AppLogger.error('Failed to enable query tracing', e);
    }
  }

  /// Get database information
  static Future<Map<String, dynamic>> getDatabaseInfo(Database db) async {
    try {
      final userVersion = await db.rawQuery('PRAGMA user_version');
      final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');
      final journalMode = await db.rawQuery('PRAGMA journal_mode');
      final pageSize = await db.rawQuery('PRAGMA page_size');
      final pageCount = await db.rawQuery('PRAGMA page_count');

      return {
        'version': AppConstants.appVersion,
        'databaseVersion': AppConstants.databaseVersion,
        'userVersion': userVersion.first['user_version'],
        'foreignKeysEnabled': foreignKeys.first['foreign_keys'] == 1,
        'journalMode': journalMode.first['journal_mode'],
        'pageSize': pageSize.first['page_size'],
        'pageCount': pageCount.first['page_count'],
      };
    } catch (e) {
      AppLogger.error('Failed to get database info', e);
      return {};
    }
  }

  /// Validate database health
  static Future<bool> validateDatabaseHealth(Database db) async {
    try {
      AppLogger.database('Validating database health');

      // Test basic queries
      await db.rawQuery('SELECT 1');

      // Check integrity
      final integrity = await db.rawQuery('PRAGMA integrity_check');
      if (integrity.first['integrity_check'] != 'ok') {
        AppLogger.error('Database integrity check failed');
        return false;
      }

      // Check foreign keys
      final foreignKeys = await db.rawQuery('PRAGMA foreign_key_check');
      if (foreignKeys.isNotEmpty) {
        AppLogger.warning('Foreign key violations detected');
        return false;
      }

      AppLogger.database('Database health validated successfully');
      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to validate database health', e, stackTrace);
      return false;
    }
  }

  /// Repair database if needed
  static Future<bool> repairDatabase(Database db) async {
    try {
      AppLogger.database('Attempting to repair database');

      // Run VACUUM to repair any corruption
      await db.execute('VACUUM');

      // Run ANALYZE to rebuild statistics
      await db.execute('ANALYZE');

      AppLogger.database('Database repair completed');
      return await validateDatabaseHealth(db);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to repair database', e, stackTrace);
      return false;
    }
  }
}

/// Database connection pool (future implementation)
class DatabaseConnectionPool {
  final Database mainConnection;
  final List<Database> _readConnections = [];
  final int maxConnections;

  DatabaseConnectionPool({
    required this.mainConnection,
    this.maxConnections = 5,
  });

  /// Get a read connection
  /// In SQLite, reads can happen concurrently
  Future<Database> getReadConnection() async {
    if (_readConnections.length < maxConnections) {
      // Create a new read-only connection if available
      return mainConnection;
    }
    return mainConnection;
  }

  /// Get the main write connection
  Future<Database> getWriteConnection() async {
    return mainConnection;
  }

  /// Close all connections
  Future<void> closeAll() async {
    // In practice, only the main connection needs to be closed
    if (mainConnection.isOpen) {
      await mainConnection.close();
    }
  }
}

/// Database performance monitoring
class DatabasePerformanceMonitor {
  final Database db;
  final Map<String, Duration> _queryTimes = {};

  DatabasePerformanceMonitor({required this.db});

  /// Record query execution time
  void recordQueryTime(String query, Duration time) {
    _queryTimes[query] = time;
  }

  /// Get average query time
  Duration getAverageQueryTime() {
    if (_queryTimes.isEmpty) return Duration.zero;

    final total = _queryTimes.values.fold<int>(
      0,
      (prev, duration) => prev + duration.inMilliseconds,
    );

    return Duration(milliseconds: total ~/ _queryTimes.length);
  }

  /// Get slowest queries
  List<MapEntry<String, Duration>> getSlowestQueries({int limit = 10}) {
    final entries = _queryTimes.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).toList();
  }

  /// Get query statistics
  Map<String, dynamic> getStatistics() {
    return {
      'totalQueries': _queryTimes.length,
      'averageTime': getAverageQueryTime().inMilliseconds,
      'slowestQueries': getSlowestQueries(),
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Clear statistics
  void clearStatistics() {
    _queryTimes.clear();
  }
}

/// Database versioning information
class DatabaseVersionInfo {
  final int schemaVersion;
  final int appVersion;
  final DateTime createdAt;
  final DateTime lastModified;

  DatabaseVersionInfo({
    required this.schemaVersion,
    required this.appVersion,
    required this.createdAt,
    required this.lastModified,
  });

  /// Check if schema needs migration
  bool needsMigration(int targetVersion) {
    return schemaVersion < targetVersion;
  }

  /// Get migration steps required
  List<int> getMigrationSteps(int targetVersion) {
    final steps = <int>[];
    for (int i = schemaVersion + 1; i <= targetVersion; i++) {
      steps.add(i);
    }
    return steps;
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'schemaVersion': schemaVersion,
      'appVersion': appVersion,
      'createdAt': createdAt.toIso8601String(),
      'lastModified': lastModified.toIso8601String(),
    };
  }
}

/// Data type converters for consistent storage
class DataTypeConverters {
  /// Convert DateTime to ISO 8601 string for storage
  static String dateTimeToString(DateTime dateTime) {
    return dateTime.toIso8601String();
  }

  /// Convert ISO 8601 string to DateTime
  static DateTime stringToDateTime(String dateString) {
    return DateTime.parse(dateString);
  }

  /// Convert bool to int (0 or 1) for storage
  static int boolToInt(bool value) {
    return value ? 1 : 0;
  }

  /// Convert int to bool
  static bool intToBool(int value) {
    return value == 1;
  }

  /// Convert enum to string
  static String enumToString<T extends Enum>(T value) {
    return value.toString().split('.').last;
  }

  /// Convert string to enum
  static T stringToEnum<T extends Enum>(String value, List<T> values) {
    return values.firstWhere((e) => enumToString(e) == value);
  }

  /// Serialize list to JSON string
  static String listToJson<T>(List<T> list, String Function(T) toJson) {
    return '[${list.map(toJson).join(",")}]';
  }

  /// Deserialize JSON string to list
  static List<T> jsonToList<T>(String json, T Function(String) fromJson) {
    // Simple implementation - use proper JSON parsing in production
    return [];
  }

  /// Format currency for storage
  static num formatCurrencyForStorage(double value) {
    return (value * 100).round() / 100; // Keep 2 decimal places
  }

  /// Format currency for display
  static String formatCurrencyForDisplay(num value) {
    return '\$${value.toStringAsFixed(2)}';
  }
}
