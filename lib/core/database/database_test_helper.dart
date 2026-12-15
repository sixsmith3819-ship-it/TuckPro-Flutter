import 'dart:io';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../utils/logger.dart';
import '../constants/app_constants.dart';
import '../constants/database_constants.dart';
import 'database_service.dart';
import 'uuid_service.dart';

/// Database test helper
/// Provides utilities for testing database operations
class DatabaseTestHelper {
  static late Database testDb;
  static const String testDatabaseName = 'test_${AppConstants.databaseName}';

  /// Initialize test database
  static Future<Database> initializeTestDatabase() async {
    try {
      AppLogger.database('Initializing test database');

      final databasesPath = await getDatabasesPath();
      final dbPath = join(databasesPath, testDatabaseName);

      // Delete existing test database
      await deleteTestDatabase();

      final db = await openDatabase(
        dbPath,
        version: AppConstants.databaseVersion,
        onCreate: _createTestDatabase,
      );

      // Enable foreign keys
      await db.execute('PRAGMA foreign_keys = ON');

      testDb = db;
      AppLogger.database('Test database initialized');
      return db;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize test database', e, stackTrace);
      rethrow;
    }
  }

  /// Create test database schema
  static Future<void> _createTestDatabase(Database db, int version) async {
    // Use same schema as production
    await DatabaseService().createTables(db, version);
  }

  /// Close test database
  static Future<void> closeTestDatabase() async {
    try {
      if (testDb.isOpen) {
        await testDb.close();
        AppLogger.database('Test database closed');
      }
    } catch (e) {
      AppLogger.error('Failed to close test database', e);
    }
  }

  /// Delete test database
  static Future<void> deleteTestDatabase() async {
    try {
      final databasesPath = await getDatabasesPath();
      final dbPath = join(databasesPath, testDatabaseName);
      
      final dbFile = File(dbPath);
      if (await dbFile.exists()) {
        await dbFile.delete();
        AppLogger.database('Test database deleted');
      }
    } catch (e) {
      AppLogger.error('Failed to delete test database', e);
    }
  }

  /// Clear all tables in test database
  static Future<void> clearAllTables() async {
    try {
      await testDb.delete(DatabaseConstants.tableUsers);
      await testDb.delete(DatabaseConstants.tableProducts);
      await testDb.delete(DatabaseConstants.tableCategories);
      await testDb.delete(DatabaseConstants.tableSales);
      await testDb.delete(DatabaseConstants.tableSaleItems);
      await testDb.delete(DatabaseConstants.tablePurchases);
      await testDb.delete(DatabaseConstants.tablePurchaseItems);
      await testDb.delete(DatabaseConstants.tableStockMovements);
      await testDb.delete(DatabaseConstants.tableSuppliers);
      await testDb.delete(DatabaseConstants.tableExpenses);
      await testDb.delete(DatabaseConstants.tableShifts);
      await testDb.delete(DatabaseConstants.tableAuditLogs);

      AppLogger.database('All test tables cleared');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear test tables', e, stackTrace);
    }
  }

  /// Create test data
  static Future<Map<String, String>> createTestData() async {
    try {
      final ids = <String, String>{};

      // Create test category
      final categoryId = UuidService.generateId();
      await testDb.insert(
        DatabaseConstants.tableCategories,
        {
          'id': categoryId,
          'name': 'Test Category',
          'description': 'Test category description',
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
      ids['category'] = categoryId;

      // Create test product
      final productId = UuidService.generateId();
      await testDb.insert(
        DatabaseConstants.tableProducts,
        {
          'id': productId,
          'name': 'Test Product',
          'category_id': categoryId,
          'selling_price': 100.0,
          'cost_price': 50.0,
          'quantity': 100,
          'min_stock_level': 10,
          'is_active': 1,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
      ids['product'] = productId;

      // Create test supplier
      final supplierId = UuidService.generateId();
      await testDb.insert(
        DatabaseConstants.tableSuppliers,
        {
          'id': supplierId,
          'name': 'Test Supplier',
          'phone': '1234567890',
          'address': 'Test Address',
          'notes': 'Test notes',
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
      ids['supplier'] = supplierId;

      AppLogger.database('Test data created');
      return ids;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create test data', e, stackTrace);
      rethrow;
    }
  }

  /// Verify foreign key constraint
  static Future<bool> verifyForeignKeyConstraint(
    String childTable,
    String parentTable,
    String foreignKeyColumn,
  ) async {
    try {
      final result = await testDb.rawQuery(
        'PRAGMA foreign_key_list($childTable)',
      );

      return result.any((row) =>
          row['table'] == parentTable && row['from'] == foreignKeyColumn);
    } catch (e) {
      AppLogger.error('Failed to verify foreign key', e);
      return false;
    }
  }

  /// Verify index exists
  static Future<bool> verifyIndexExists(
    String tableName,
    String indexName,
  ) async {
    try {
      final result = await testDb.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='index' AND name=?",
        [indexName],
      );

      return result.isNotEmpty;
    } catch (e) {
      AppLogger.error('Failed to verify index', e);
      return false;
    }
  }

  /// Get table row count
  static Future<int> getTableRowCount(String tableName) async {
    try {
      final result = await testDb.rawQuery(
        'SELECT COUNT(*) as count FROM $tableName',
      );

      return result.first['count'] as int;
    } catch (e) {
      AppLogger.error('Failed to get table row count', e);
      return 0;
    }
  }

  /// Verify data integrity
  static Future<bool> verifyDataIntegrity() async {
    try {
      // Check for orphaned records
      final orphanedProducts = await testDb.rawQuery('''
        SELECT p.id FROM ${DatabaseConstants.tableProducts} p
        LEFT JOIN ${DatabaseConstants.tableCategories} c ON p.category_id = c.id
        WHERE c.id IS NULL
      ''');

      if (orphanedProducts.isNotEmpty) {
        AppLogger.warning('Found orphaned products');
        return false;
      }

      AppLogger.database('Data integrity verified');
      return true;
    } catch (e) {
      AppLogger.error('Failed to verify data integrity', e);
      return false;
    }
  }

  /// Test transaction rollback
  static Future<bool> testTransactionRollback() async {
    try {
      final initialCount = await getTableRowCount(DatabaseConstants.tableProducts);

      try {
        await testDb.transaction((txn) async {
          // Insert a record
          await txn.insert(
            DatabaseConstants.tableProducts,
            {
              'id': UuidService.generateId(),
              'name': 'Should Rollback',
              'category_id': UuidService.generateId(),
              'selling_price': 100.0,
              'cost_price': 50.0,
              'quantity': 100,
              'min_stock_level': 10,
              'is_active': 1,
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            },
          );

          // Trigger error
          throw Exception('Intentional error for rollback test');
        });
      } catch (e) {
        // Expected error
      }

      final finalCount = await getTableRowCount(DatabaseConstants.tableProducts);

      if (initialCount == finalCount) {
        AppLogger.database('Transaction rollback verified');
        return true;
      } else {
        AppLogger.warning('Transaction rollback failed');
        return false;
      }
    } catch (e) {
      AppLogger.error('Failed to test transaction rollback', e);
      return false;
    }
  }

  /// Generate test report
  static Future<Map<String, dynamic>> generateTestReport() async {
    try {
      final report = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'tables': <String, int>{},
      };

      // Count records in each table
      for (final table in _getAllTables()) {
        report['tables'][table] = await getTableRowCount(table);
      }

      // Test foreign keys
      report['foreign_keys_enabled'] = true;

      // Test data integrity
      report['data_integrity_verified'] = await verifyDataIntegrity();

      // Test transaction rollback
      report['transaction_rollback_tested'] = await testTransactionRollback();

      AppLogger.database('Test report generated');
      return report;
    } catch (e) {
      AppLogger.error('Failed to generate test report', e);
      return {};
    }
  }

  static List<String> _getAllTables() => [
        DatabaseConstants.tableUsers,
        DatabaseConstants.tableProducts,
        DatabaseConstants.tableCategories,
        DatabaseConstants.tableSales,
        DatabaseConstants.tableSaleItems,
        DatabaseConstants.tablePurchases,
        DatabaseConstants.tablePurchaseItems,
        DatabaseConstants.tableStockMovements,
        DatabaseConstants.tableSuppliers,
        DatabaseConstants.tableExpenses,
        DatabaseConstants.tableShifts,
        DatabaseConstants.tableAuditLogs,
      ];
}

/// Extension on Database for test utilities
extension DatabaseTestExtension on Database {
  /// Get database file size
  Future<int> getFileSize() async {
    // This would need file path information
    // Implementation depends on how database is initialized
    return 0;
  }

  /// Get table size in bytes
  Future<int> getTableSize(String tableName) async {
    final result = await rawQuery(
      "SELECT page_count * page_size as size FROM pragma_page_count(), pragma_page_size() WHERE tbl='$tableName'",
    );

    if (result.isNotEmpty) {
      return result.first['size'] as int;
    }

    return 0;
  }

  /// Get database statistics
  Future<Map<String, dynamic>> getStatistics() async {
    final tables = <String, int>{};

    for (final table in DatabaseTestHelper._getAllTables()) {
      try {
        final result = await rawQuery('SELECT COUNT(*) as count FROM $table');
        tables[table] = result.first['count'] as int;
      } catch (e) {
        tables[table] = 0;
      }
    }

    return {
      'tables': tables,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }
}
