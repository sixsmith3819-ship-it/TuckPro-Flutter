# TuckPro Database Guide

## Overview

This comprehensive guide covers the complete database system for TuckPro Business Manager, including SQLite configuration, schema design, helper services, and testing utilities.

---

## Table of Contents

1. [Database Architecture](#database-architecture)
2. [SQLite Configuration](#sqlite-configuration)
3. [Database Schema](#database-schema)
4. [UUID Management](#uuid-management)
5. [Query Building](#query-building)
6. [Transactions](#transactions)
7. [Migrations](#migrations)
8. [Testing](#testing)
9. [Performance](#performance)
10. [Troubleshooting](#troubleshooting)

---

## Database Architecture

### Core Components

```
DatabaseService (Singleton)
├── Initialization & Connection Management
├── Schema Creation
├── Foreign Key Enforcement
└── Version Management

Utilities
├── UuidService - ID Generation
├── QueryBuilder - Type-safe SQL queries
├── TransactionHelper - Atomic operations
├── MigrationHelper - Schema evolution
└── DatabaseConfig - Optimization & health

Repositories
├── BaseRepository - Common CRUD operations
└── Specific Repositories (inherit BaseRepository)

Testing
└── DatabaseTestHelper - Comprehensive testing utilities
```

### Database Files

| File | Purpose |
|------|---------|
| `database_service.dart` | Core SQLite service and schema creation |
| `database_provider.dart` | Riverpod providers for database access |
| `uuid_service.dart` | UUID v4 generation and validation |
| `database_query_builder.dart` | SQL query building utilities |
| `database_migration.dart` | Schema versioning and backup/restore |
| `base_repository.dart` | Base class for all data repositories |
| `database_config.dart` | Configuration, optimization, and health checks |
| `database_test_helper.dart` | Testing utilities and verification |

---

## SQLite Configuration

### Pragmas

TuckPro uses optimized SQLite pragmas for best performance:

```dart
// In DatabaseConfig
{
  'journal_mode': 'WAL',      // Write-Ahead Logging
  'synchronous': 'NORMAL',    // Balance safety/performance
  'cache_size': '-64000',     // 64MB cache
  'foreign_keys': 'ON',       // Enable constraints
  'temp_store': 'MEMORY',     // In-memory temp storage
  'query_only': 'OFF'         // Allow writes
}
```

### Initialization

```dart
// Automatic on app startup
final db = await DatabaseService().database;

// Or via Riverpod
final db = await ref.watch(databaseProvider.future);
```

### Connection Management

```dart
// Get singleton instance
final service = DatabaseService();
final db = await service.database;

// Close connection
await service.closeDatabase();

// Delete database (testing only)
await service.deleteDatabase();
```

---

## Database Schema

### 14 Core Tables

#### Users Table
```sql
CREATE TABLE users (
  id TEXT PRIMARY KEY,              -- UUID v4
  name TEXT NOT NULL,
  user_type TEXT NOT NULL,          -- 'owner' or 'employee'
  pin_hash TEXT NOT NULL,           -- Hashed PIN
  pin_salt TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1,
  last_login TEXT,                  -- ISO 8601
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
```

#### Categories Table
```sql
CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
```

#### Products Table
```sql
CREATE TABLE products (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category_id TEXT NOT NULL,        -- FK → categories
  selling_price REAL NOT NULL,
  cost_price REAL NOT NULL,
  quantity REAL NOT NULL DEFAULT 0,
  min_stock_level REAL NOT NULL DEFAULT 10,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (category_id) REFERENCES categories(id)
)
```

#### Sales Table
```sql
CREATE TABLE sales (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,            -- FK → users
  total_amount REAL NOT NULL,
  payment_method TEXT NOT NULL,     -- 'cash', 'ecocash', 'other'
  notes TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id)
)
```

#### Sale Items Table
```sql
CREATE TABLE sale_items (
  id TEXT PRIMARY KEY,
  sale_id TEXT NOT NULL,            -- FK → sales
  product_id TEXT NOT NULL,         -- FK → products
  quantity REAL NOT NULL,
  unit_price REAL NOT NULL,
  subtotal REAL NOT NULL,
  cost_price_at_sale REAL NOT NULL, -- Historical cost
  created_at TEXT NOT NULL,
  FOREIGN KEY (sale_id) REFERENCES sales(id),
  FOREIGN KEY (product_id) REFERENCES products(id)
)
```

#### Purchases Table
```sql
CREATE TABLE purchases (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,            -- FK → users
  supplier_id TEXT NOT NULL,        -- FK → suppliers
  total_amount REAL NOT NULL,
  purchase_date TEXT NOT NULL,
  notes TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id),
  FOREIGN KEY (supplier_id) REFERENCES suppliers(id)
)
```

#### Purchase Items Table
```sql
CREATE TABLE purchase_items (
  id TEXT PRIMARY KEY,
  purchase_id TEXT NOT NULL,        -- FK → purchases
  product_id TEXT NOT NULL,         -- FK → products
  quantity REAL NOT NULL,
  unit_purchase_price REAL NOT NULL,
  subtotal REAL NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (purchase_id) REFERENCES purchases(id),
  FOREIGN KEY (product_id) REFERENCES products(id)
)
```

#### Stock Movements Table
```sql
CREATE TABLE stock_movements (
  id TEXT PRIMARY KEY,
  product_id TEXT NOT NULL,         -- FK → products
  previous_quantity REAL NOT NULL,
  new_quantity REAL NOT NULL,
  reason TEXT NOT NULL,             -- 'purchase', 'sale', 'adjustment'
  user_id TEXT NOT NULL,            -- FK → users
  created_at TEXT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES products(id),
  FOREIGN KEY (user_id) REFERENCES users(id)
)
```

#### Suppliers Table
```sql
CREATE TABLE suppliers (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  phone TEXT,
  address TEXT,
  notes TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
```

#### Expenses Table
```sql
CREATE TABLE expenses (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  category TEXT NOT NULL,
  amount REAL NOT NULL,
  description TEXT,
  expense_date TEXT NOT NULL,
  user_id TEXT NOT NULL,            -- FK → users
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id)
)
```

#### Business Settings Table
```sql
CREATE TABLE business_settings (
  id TEXT PRIMARY KEY,
  business_name TEXT NOT NULL,
  business_phone TEXT,
  business_address TEXT,
  business_email TEXT,
  currency_symbol TEXT DEFAULT '$',
  tax_percentage REAL DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
```

#### Shifts Table
```sql
CREATE TABLE shifts (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,            -- FK → users
  start_time TEXT NOT NULL,
  end_time TEXT,
  total_transactions INTEGER DEFAULT 0,
  total_sales REAL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'active', -- 'active' or 'closed'
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id)
)
```

#### Audit Logs Table
```sql
CREATE TABLE audit_logs (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,            -- FK → users
  action TEXT NOT NULL,
  table_name TEXT NOT NULL,
  record_id TEXT NOT NULL,
  old_value TEXT,
  new_value TEXT,
  created_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES users(id)
)
```

### Relationships

```
users
  ├─→ sales (1:Many)
  ├─→ purchases (1:Many)
  ├─→ expenses (1:Many)
  ├─→ shifts (1:Many)
  └─→ audit_logs (1:Many)

categories
  └─→ products (1:Many)

products
  ├─→ sale_items (1:Many)
  ├─→ purchase_items (1:Many)
  └─→ stock_movements (1:Many)

sales
  └─→ sale_items (1:Many)

purchases
  └─→ purchase_items (1:Many)

suppliers
  └─→ purchases (1:Many)
```

---

## UUID Management

### UUID Service

```dart
import 'package:tuckpro_app/core/database/uuid_service.dart';

// Generate standard UUID v4
final id = UuidService.generateId();
// Output: "550e8400-e29b-41d4-a716-446655440000"

// Validate UUID
bool isValid = UuidService.isValidUuid(someId);

// Generate sortable ID (timestamp + UUID)
final sortableId = UuidService.generateSortableId();

// Generate short ID (12 chars)
final shortId = UuidService.generateShortId();

// Generate entity-specific ID
final productId = UuidService.generateEntityId('product');

// Generate batch of UUIDs
final ids = UuidService.generateIds(10);

// Using entity-specific generator
final userId = EntityIdGenerators.user.generate();
final productId = EntityIdGenerators.product.generate();
```

### Pre-defined Entity Generators

```dart
EntityIdGenerators.user               // user_[uuid]
EntityIdGenerators.product            // product_[uuid]
EntityIdGenerators.category           // category_[uuid]
EntityIdGenerators.sale               // sale_[uuid]
EntityIdGenerators.purchase           // purchase_[uuid]
EntityIdGenerators.supplier           // supplier_[uuid]
EntityIdGenerators.expense            // expense_[uuid]
EntityIdGenerators.shift              // shift_[uuid]
EntityIdGenerators.stockMovement      // stock_movement_[uuid]
EntityIdGenerators.auditLog           // audit_log_[uuid]
```

---

## Query Building

### QueryBuilder for Type-Safe Queries

```dart
import 'package:tuckpro_app/core/database/database_query_builder.dart';

// Simple SELECT with WHERE
final query = QueryBuilder()
    .selectAll()
    .from('products')
    .where('is_active = ? AND quantity > ?', [1, 10])
    .orderBy(['name'], ascending: true)
    .limit(10)
    .build();

final results = await db.rawQuery(query);

// Complex query with JOIN
final complexQuery = QueryBuilder()
    .selectAll()
    .from('sales')
    .innerJoin('users', 'sales.user_id = users.id')
    .where('sales.created_at > ?', [startDate.toIso8601String()])
    .orderBy(['sales.created_at'], ascending: false)
    .limit(50)
    .build();

// GROUP BY with HAVING
final groupQuery = QueryBuilder()
    .select(['category_id', 'COUNT(*) as count', 'SUM(quantity) as total'])
    .from('products')
    .groupBy(['category_id'])
    .having('COUNT(*) > 5')
    .build();
```

### Transaction Helper

```dart
// Atomic operation - all or nothing
await TransactionHelper.runTransaction<void>(db, (txn) async {
  // Multiple operations
  await txn.insert('table1', data1);
  await txn.insert('table2', data2);
  await txn.update('table3', update3);
  
  // If any operation fails, all are rolled back
});

// Batch operations
await TransactionHelper.runBatch(db, (batch) {
  for (final item in items) {
    batch.insert('products', item.toMap());
  }
});
```

---

## Transactions

### Using Transactions

```dart
// Ensure atomicity for complex operations
await db.transaction((txn) async {
  // All operations in this block are atomic
  
  // Record the sale
  final saleId = await txn.insert('sales', saleData);
  
  // Record sale items
  for (final item in saleItems) {
    await txn.insert('sale_items', {
      ...item.toMap(),
      'sale_id': saleId,
    });
  }
  
  // Deduct stock
  for (final item in saleItems) {
    final product = await txn.query(
      'products',
      where: 'id = ?',
      whereArgs: [item.productId],
    );
    
    await txn.update(
      'products',
      {
        'quantity': product.first['quantity'] - item.quantity,
      },
      where: 'id = ?',
      whereArgs: [item.productId],
    );
  }
  
  // Record stock movements
  for (final item in saleItems) {
    await txn.insert('stock_movements', {
      'id': UuidService.generateId(),
      'product_id': item.productId,
      'previous_quantity': ...,
      'new_quantity': ...,
      'reason': 'sale',
      'user_id': currentUser.id,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
});
```

---

## Migrations

### Schema Versioning

```dart
// Check current version
final info = await db.query('pragma user_version');

// Migrate to new version
await DatabaseMigrationManager.executeMigrations(db, 1, 2);
```

### Creating New Migrations

```dart
// In database_migration.dart, add to migrations list:
MigrationVersion(
  version: 2,
  description: 'Add SKU column to products',
  migration: _migrationV2,
),

// Implement migration
static Future<void> _migrationV2(Database db) async {
  await db.execute(
    'ALTER TABLE products ADD COLUMN sku TEXT UNIQUE',
  );
}
```

### Backup and Restore

```dart
// Create backup
final backupPath = await DatabaseBackupManager.createBackup(
  databasePath,
  backupDirectory,
);

// Restore from backup
await DatabaseBackupManager.restoreFromBackup(
  backupPath,
  databasePath,
);

// List all backups
final backups = await DatabaseBackupManager.listBackups(backupDirectory);

// Clean up old backups (keep last 5)
await DatabaseBackupManager.cleanupOldBackups(backupDirectory, 5);
```

---

## Base Repository

### Creating Repositories

```dart
class ProductRepository extends BaseRepository<Product> {
  ProductRepository(Database db) 
      : super(
          db: db,
          tableName: DatabaseConstants.tableProducts,
        );

  @override
  Product fromMap(Map<String, dynamic> map) => Product.fromMap(map);

  @override
  Map<String, dynamic> toMap(Product item) => item.toMap();

  // Add custom methods
  Future<List<Product>> findByCategory(String categoryId) {
    return readWhere(
      where: 'category_id = ? AND is_active = ?',
      whereArgs: [categoryId, 1],
      orderBy: 'name ASC',
    );
  }

  Future<List<Product>> findLowStock() {
    return readWhere(
      where: 'quantity <= min_stock_level AND is_active = ?',
      whereArgs: [1],
    );
  }
}
```

### Common Operations

```dart
final repo = ProductRepository(db);

// CRUD Operations
final productId = await repo.create(newProduct);
final product = await repo.read(productId);
final allProducts = await repo.readAll(limit: 20);
await repo.update(updatedProduct);
await repo.delete(productId);

// Advanced Queries
final lowStockProducts = await repo.findLowStock();
final count = await repo.count(where: 'is_active = ?', whereArgs: [1]);
final exists = await repo.exists(productId);

// Transactions
await repo.transaction((txn) async {
  // Multiple operations in transaction
});

// Soft Delete (mark inactive)
await repo.softDelete(productId);

// Clear all
await repo.clear();
```

---

## Testing

### Database Testing

```dart
import 'package:tuckpro_app/core/database/database_test_helper.dart';

// Initialize test database
final testDb = await DatabaseTestHelper.initializeTestDatabase();

// Create test data
final testData = await DatabaseTestHelper.createTestData();

// Clear all tables
await DatabaseTestHelper.clearAllTables();

// Verify foreign keys
bool valid = await DatabaseTestHelper.verifyForeignKeyConstraint(
  'products',
  'categories',
  'category_id',
);

// Generate test report
final report = await DatabaseTestHelper.generateTestReport();

// Close and cleanup
await DatabaseTestHelper.closeTestDatabase();
await DatabaseTestHelper.deleteTestDatabase();
```

### Test Example

```dart
void main() async {
  late Database testDb;

  setUp(() async {
    testDb = await DatabaseTestHelper.initializeTestDatabase();
  });

  tearDown(() async {
    await DatabaseTestHelper.closeTestDatabase();
  });

  test('Product creation and retrieval', () async {
    final repo = ProductRepository(testDb);
    
    final product = Product.create(
      name: 'Test Product',
      categoryId: 'cat-1',
      sellingPrice: 100.0,
      costPrice: 50.0,
    );

    final id = await repo.create(product);
    final retrieved = await repo.read(id);

    expect(retrieved, isNotNull);
    expect(retrieved!.name, 'Test Product');
  });

  test('Transaction rollback on error', () async {
    final success = await DatabaseTestHelper.testTransactionRollback();
    expect(success, true);
  });

  test('Data integrity', () async {
    final valid = await DatabaseTestHelper.verifyDataIntegrity();
    expect(valid, true);
  });
}
```

---

## Performance

### Optimization

```dart
// Apply optimizations at startup
await DatabaseConfig.optimizeDatabase(db);

// Get database info
final info = await DatabaseConfig.getDatabaseInfo(db);

// Validate health
final healthy = await DatabaseConfig.validateDatabaseHealth(db);

// Repair if needed
final repaired = await DatabaseConfig.repairDatabase(db);
```

### Performance Monitoring

```dart
final monitor = DatabasePerformanceMonitor(db: db);

// Record query times
final start = Stopwatch()..start();
final results = await db.query('products');
start.stop();
monitor.recordQueryTime('SELECT * FROM products', start.elapsed);

// Get statistics
final stats = monitor.getStatistics();
// {
//   'totalQueries': 150,
//   'averageTime': 45,
//   'slowestQueries': [...],
//   'timestamp': '2024-01-15T10:30:00.000Z'
// }
```

### Indexing

```dart
// Create indexes for frequently queried columns
await MigrationHelper.createIndex(
  db,
  'idx_products_category',
  'products',
  ['category_id'],
);

// Create unique index
await MigrationHelper.createIndex(
  db,
  'idx_suppliers_name',
  'suppliers',
  ['name'],
  unique: true,
);

// Drop index if needed
await MigrationHelper.dropIndex(db, 'idx_products_category');
```

---

## Troubleshooting

### Common Issues

**Foreign Key Constraint Violation**
```dart
// Ensure foreign keys are enabled
await db.execute('PRAGMA foreign_keys = ON');

// Check for orphaned records
final orphaned = await db.rawQuery('''
  SELECT p.id FROM products p
  LEFT JOIN categories c ON p.category_id = c.id
  WHERE c.id IS NULL
''');
```

**Database Locked**
```dart
// Use WAL mode (already configured)
// PRAGMA journal_mode = WAL

// Reduce transaction time
// Don't hold transactions longer than necessary
```

**Data Corruption**
```dart
// Run integrity check
final result = await db.rawQuery('PRAGMA integrity_check');

// Repair database
await DatabaseConfig.repairDatabase(db);
```

---

## Best Practices

1. **Always use transactions for multi-step operations** - Ensures atomicity
2. **Use BaseRepository for consistency** - Avoid direct db.query calls
3. **Validate foreign keys** - Maintain referential integrity
4. **Record historical data** - Store cost prices at sale time
5. **Use soft deletes** - Mark inactive instead of deleting
6. **Index frequently queried columns** - Improve performance
7. **Regular backups** - Protect against data loss
8. **Test migrations** - Before deploying to production
9. **Monitor performance** - Identify slow queries
10. **Keep pragmas optimized** - Balance safety and performance

---

## Summary

The TuckPro database system provides:
- ✅ Comprehensive SQLite setup
- ✅ 14-table normalized schema
- ✅ Type-safe query building
- ✅ Transaction management
- ✅ UUID generation
- ✅ Migration support
- ✅ Backup/restore capabilities
- ✅ Extensive testing utilities
- ✅ Performance monitoring
- ✅ Data integrity checks

Ready for production use.
