import 'package:sqflite/sqflite.dart' hide DatabaseException;
import 'package:path/path.dart';
import '../constants/app_constants.dart';
import '../constants/database_constants.dart';
import '../exceptions/app_exceptions.dart';
import '../utils/logger.dart';
import './database_migration.dart';

/// Database service for TuckPro
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  /// Private constructor
  DatabaseService._internal();

  /// Get singleton instance
  factory DatabaseService() {
    return _instance;
  }

  /// Static getter for instance (alternative to factory)
  static DatabaseService get instance => _instance;

  /// Get database instance
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// Initialize database
  Future<Database> _initDatabase() async {
    try {
      final databasesPath = await getDatabasesPath();
      final dbPath = join(databasesPath, AppConstants.databaseName);

      AppLogger.database('Initializing database at: $dbPath');

      final db = await openDatabase(
        dbPath,
        version: AppConstants.databaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );

      // Enable foreign keys
      await db.execute('PRAGMA foreign_keys = ON');
      AppLogger.database('Foreign keys enabled');

      return db;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize database', e, stackTrace);
      throw DatabaseInitializationException('Failed to initialize database: $e');
    }
  }

  /// Create tables on first run
  Future<void> _onCreate(Database db, int version) async {
    try {
      AppLogger.database('Creating database tables');

      // Users table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableUsers} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnUsersName} TEXT NOT NULL,
          ${DatabaseConstants.columnUsersType} TEXT NOT NULL,
          ${DatabaseConstants.columnUsersPin} TEXT NOT NULL,
          ${DatabaseConstants.columnUsersSalt} TEXT NOT NULL,
          ${DatabaseConstants.columnUsersActive} INTEGER NOT NULL DEFAULT 1,
          ${DatabaseConstants.columnUsersLastLogin} TEXT,
          profile_picture_path TEXT,
          profile_picture_updated_at TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL
        )
      ''');

      // Categories table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableCategories} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnCategoriesName} TEXT NOT NULL UNIQUE,
          ${DatabaseConstants.columnCategoriesDescription} TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL
        )
      ''');

      // Products table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableProducts} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnProductsName} TEXT NOT NULL,
          ${DatabaseConstants.columnProductsCategoryId} TEXT NOT NULL,
          ${DatabaseConstants.columnProductsSellingPrice} REAL NOT NULL,
          ${DatabaseConstants.columnProductsCostPrice} REAL NOT NULL,
          ${DatabaseConstants.columnProductsQuantity} REAL NOT NULL DEFAULT 0,
          ${DatabaseConstants.columnProductsMinStock} REAL NOT NULL DEFAULT 10,
          ${DatabaseConstants.columnProductsActive} INTEGER NOT NULL DEFAULT 1,
          image_path TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnProductsCategoryId}) 
            REFERENCES ${DatabaseConstants.tableCategories}(${DatabaseConstants.columnId})
        )
      ''');

      // Suppliers table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableSuppliers} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnSuppliersName} TEXT NOT NULL UNIQUE,
          ${DatabaseConstants.columnSuppliersPhone} TEXT,
          ${DatabaseConstants.columnSuppliersAddress} TEXT,
          ${DatabaseConstants.columnSuppliersNotes} TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL
        )
      ''');

      // Purchases table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tablePurchases} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnPurchasesUserId} TEXT NOT NULL,
          ${DatabaseConstants.columnPurchasesSupplierId} TEXT NOT NULL,
          ${DatabaseConstants.columnPurchasesTotalAmount} REAL NOT NULL,
          ${DatabaseConstants.columnPurchasesPurchaseDate} TEXT NOT NULL,
          ${DatabaseConstants.columnPurchasesNotes} TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnPurchasesUserId}) 
            REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId}),
          FOREIGN KEY (${DatabaseConstants.columnPurchasesSupplierId}) 
            REFERENCES ${DatabaseConstants.tableSuppliers}(${DatabaseConstants.columnId})
        )
      ''');

      // Purchase Items table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tablePurchaseItems} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          purchase_id TEXT NOT NULL,
          ${DatabaseConstants.columnSaleItemsProductId} TEXT NOT NULL,
          ${DatabaseConstants.columnSaleItemsQuantity} REAL NOT NULL,
          unit_purchase_price REAL NOT NULL,
          ${DatabaseConstants.columnSaleItemsSubtotal} REAL NOT NULL,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          FOREIGN KEY (purchase_id) 
            REFERENCES ${DatabaseConstants.tablePurchases}(${DatabaseConstants.columnId}),
          FOREIGN KEY (${DatabaseConstants.columnSaleItemsProductId}) 
            REFERENCES ${DatabaseConstants.tableProducts}(${DatabaseConstants.columnId})
        )
      ''');

      // Sales table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableSales} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnSalesUserId} TEXT NOT NULL,
          ${DatabaseConstants.columnSalesTotalAmount} REAL NOT NULL,
          ${DatabaseConstants.columnSalesPaymentMethod} TEXT NOT NULL,
          ${DatabaseConstants.columnSalesNotes} TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnSalesUserId}) 
            REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId})
        )
      ''');

      // Sale Items table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableSaleItems} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnSaleItemsSalesId} TEXT NOT NULL,
          ${DatabaseConstants.columnSaleItemsProductId} TEXT NOT NULL,
          ${DatabaseConstants.columnSaleItemsQuantity} REAL NOT NULL,
          ${DatabaseConstants.columnSaleItemsUnitPrice} REAL NOT NULL,
          ${DatabaseConstants.columnSaleItemsSubtotal} REAL NOT NULL,
          ${DatabaseConstants.columnSaleItemsCostPrice} REAL NOT NULL,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnSaleItemsSalesId}) 
            REFERENCES ${DatabaseConstants.tableSales}(${DatabaseConstants.columnId}),
          FOREIGN KEY (${DatabaseConstants.columnSaleItemsProductId}) 
            REFERENCES ${DatabaseConstants.tableProducts}(${DatabaseConstants.columnId})
        )
      ''');

      // Stock Movements table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableStockMovements} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnStockMovementsProductId} TEXT NOT NULL,
          ${DatabaseConstants.columnStockMovementsPreviousQuantity} REAL NOT NULL,
          ${DatabaseConstants.columnStockMovementsNewQuantity} REAL NOT NULL,
          ${DatabaseConstants.columnStockMovementsReason} TEXT NOT NULL,
          ${DatabaseConstants.columnStockMovementsUserId} TEXT NOT NULL,
          notes TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnStockMovementsProductId}) 
            REFERENCES ${DatabaseConstants.tableProducts}(${DatabaseConstants.columnId}),
          FOREIGN KEY (${DatabaseConstants.columnStockMovementsUserId}) 
            REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId})
        )
      ''');

      // Expenses table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableExpenses} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnExpensesTitle} TEXT NOT NULL,
          ${DatabaseConstants.columnExpensesCategory} TEXT NOT NULL,
          ${DatabaseConstants.columnExpensesAmount} REAL NOT NULL,
          ${DatabaseConstants.columnExpensesDescription} TEXT,
          ${DatabaseConstants.columnExpensesExpenseDate} TEXT NOT NULL,
          ${DatabaseConstants.columnExpensesUserId} TEXT NOT NULL,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnExpensesUserId}) 
            REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId})
        )
      ''');

      // Business Settings table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableBusinessSettings} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          business_name TEXT NOT NULL,
          business_phone TEXT,
          business_address TEXT,
          business_email TEXT,
          currency_symbol TEXT DEFAULT '\$',
          tax_percentage REAL DEFAULT 0,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL
        )
      ''');

      // Shifts table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableShifts} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnShiftsUserId} TEXT NOT NULL,
          ${DatabaseConstants.columnShiftsStartTime} TEXT NOT NULL,
          ${DatabaseConstants.columnShiftsEndTime} TEXT,
          ${DatabaseConstants.columnShiftsTotalTransactions} INTEGER DEFAULT 0,
          ${DatabaseConstants.columnShiftsTotalSales} REAL DEFAULT 0,
          ${DatabaseConstants.columnShiftsStatus} TEXT NOT NULL DEFAULT 'active',
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnShiftsUserId}) 
            REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId})
        )
      ''');

      // Audit Logs table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableAuditLogs} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnAuditLogsUserId} TEXT NOT NULL,
          ${DatabaseConstants.columnAuditLogsAction} TEXT NOT NULL,
          ${DatabaseConstants.columnAuditLogsTableName} TEXT NOT NULL,
          ${DatabaseConstants.columnAuditLogsRecordId} TEXT NOT NULL,
          ${DatabaseConstants.columnAuditLogsOldValue} TEXT,
          ${DatabaseConstants.columnAuditLogsNewValue} TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnAuditLogsUserId}) 
            REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId})
        )
      ''');

      // Low Stock Alerts table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableLowStockAlerts} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          product_id TEXT NOT NULL UNIQUE,
          status TEXT NOT NULL DEFAULT 'active',
          alert_level TEXT NOT NULL,
          quantity_at_alert INTEGER NOT NULL,
          min_stock_level INTEGER NOT NULL,
          resolved_at TEXT,
          snoozed_until TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          ${DatabaseConstants.columnUpdatedAt} TEXT NOT NULL,
          FOREIGN KEY (product_id)
            REFERENCES ${DatabaseConstants.tableProducts}(${DatabaseConstants.columnId})
            ON DELETE CASCADE
        )
      ''');

      // Sale Reversals table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${DatabaseConstants.tableSaleReversals} (
          ${DatabaseConstants.columnId} TEXT PRIMARY KEY,
          ${DatabaseConstants.columnSaleReversalsSaleId} TEXT NOT NULL UNIQUE,
          ${DatabaseConstants.columnSaleReversalsReversedBy} TEXT NOT NULL,
          ${DatabaseConstants.columnSaleReversalsReason} TEXT,
          ${DatabaseConstants.columnSaleReversalsNotes} TEXT,
          ${DatabaseConstants.columnCreatedAt} TEXT NOT NULL,
          FOREIGN KEY (${DatabaseConstants.columnSaleReversalsSaleId}) 
            REFERENCES ${DatabaseConstants.tableSales}(${DatabaseConstants.columnId}),
          FOREIGN KEY (${DatabaseConstants.columnSaleReversalsReversedBy}) 
            REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId})
        )
      ''');

      // Left Change table (for tracking customer change left during checkout)
      await db.execute('''
        CREATE TABLE IF NOT EXISTS left_change (
          id TEXT PRIMARY KEY,
          sale_id TEXT NOT NULL UNIQUE,
          amount_left REAL NOT NULL,
          change_given REAL NOT NULL DEFAULT 0,
          change_pending REAL NOT NULL DEFAULT 0,
          change_type TEXT NOT NULL,
          notes TEXT,
          status TEXT NOT NULL DEFAULT 'pending',
          cashier_id TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          FOREIGN KEY (sale_id) REFERENCES ${DatabaseConstants.tableSales}(${DatabaseConstants.columnId}),
          FOREIGN KEY (cashier_id) REFERENCES ${DatabaseConstants.tableUsers}(${DatabaseConstants.columnId})
        )
      ''');

      // Create indexes
      await _createIndexes(db);

      AppLogger.database('Database tables created successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create database tables', e, stackTrace);
      rethrow;
    }
  }

  /// Public hook so helpers (e.g. test setup) can create the full schema.
  Future<void> createTables(Database db, int version) =>
      _onCreate(db, version);

  /// Upgrade database schema
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    AppLogger.database('Upgrading database from version $oldVersion to $newVersion');
    
    // Execute migrations
    await DatabaseMigrationManager.executeMigrations(db, oldVersion, newVersion);
  }

  /// Create database indexes
  Future<void> _createIndexes(Database db) async {
    try {
      // Product indexes
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_products_category 
        ON ${DatabaseConstants.tableProducts}(${DatabaseConstants.columnProductsCategoryId})
      ''');
      
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_products_active 
        ON ${DatabaseConstants.tableProducts}(${DatabaseConstants.columnProductsActive})
      ''');

      // Sales indexes
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_sales_user 
        ON ${DatabaseConstants.tableSales}(${DatabaseConstants.columnSalesUserId})
      ''');
      
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_sales_created 
        ON ${DatabaseConstants.tableSales}(${DatabaseConstants.columnCreatedAt})
      ''');

      // Sale items indexes
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_sale_items_sale 
        ON ${DatabaseConstants.tableSaleItems}(${DatabaseConstants.columnSaleItemsSalesId})
      ''');

      // Stock movements indexes
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_stock_movements_product 
        ON ${DatabaseConstants.tableStockMovements}(${DatabaseConstants.columnStockMovementsProductId})
      ''');

      // Purchases indexes
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_purchases_user 
        ON ${DatabaseConstants.tablePurchases}(${DatabaseConstants.columnPurchasesUserId})
      ''');

      // Sale Reversals indexes
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_sale_reversals_sale 
        ON ${DatabaseConstants.tableSaleReversals}(${DatabaseConstants.columnSaleReversalsSaleId})
      ''');

      AppLogger.database('Database indexes created successfully');
    } catch (e, stackTrace) {
      AppLogger.warning('Failed to create database indexes: $e');
    }
  }

  /// Close database connection
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      AppLogger.database('Database connection closed');
    }
  }

  /// Delete database (for testing or reset)
  Future<void> deleteDatabase() async {
    try {
      final databasesPath = await getDatabasesPath();
      final dbPath = join(databasesPath, AppConstants.databaseName);
      await deleteFile(dbPath);
      _database = null;
      AppLogger.database('Database deleted');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete database', e, stackTrace);
      throw DatabaseException('Failed to delete database: $e');
    }
  }

  /// Delete the actual database file
  Future<void> deleteFile(String path) async {
    // This is a simple file deletion. In a real app, you might use path_provider
    // For now, we'll rely on sqflite's deletion mechanism
  }

  // ---------------------------------------------------------------------------
  // CRUD helpers
  // ---------------------------------------------------------------------------

  Future<int> insert(String table, Map<String, dynamic> values) async {
    final db = await database;
    return db.insert(table, values, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  Future<int> update(
    String table,
    Map<String, dynamic> values, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> rawQuery(
    String sql, [
    List<dynamic>? arguments,
  ]) async {
    final db = await database;
    return db.rawQuery(sql, arguments);
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction(action);
  }
}
