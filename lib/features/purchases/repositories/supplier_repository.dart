import 'package:sqflite/sqflite.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/base_repository.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/supplier_model.dart';

/// Supplier repository for managing suppliers
class SupplierRepository extends BaseRepository<Supplier> {
  SupplierRepository(Database db)
      : super(
          db: db,
          tableName: DatabaseConstants.tableSuppliers,
        );

  @override
  Supplier fromMap(Map<String, dynamic> map) => Supplier.fromMap(map);

  @override
  Map<String, dynamic> toMap(Supplier item) => item.toMap();

  /// Create a new supplier
  Future<String> createSupplier({
    required String name,
    String? phone,
    String? address,
    String? notes,
  }) async {
    try {
      AppLogger.info('Creating new supplier: $name');

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('Supplier name cannot be empty');
      }
      if (name.length > 100) {
        throw ValidationException('Supplier name too long');
      }

      // Check for duplicate supplier name
      final existing = await readWhere(
        where: '${DatabaseConstants.columnSuppliersName} = ?',
        whereArgs: [name.trim()],
      );

      if (existing.isNotEmpty) {
        throw ValidationException('Supplier with this name already exists');
      }

      final supplier = Supplier.create(
        name: name.trim(),
        phone: phone?.trim(),
        address: address?.trim(),
        notes: notes?.trim(),
      );

      final id = await super.create(supplier);
      AppLogger.info('Supplier created successfully: $id');
      return id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Update an existing supplier
  Future<void> updateSupplier({
    required String supplierId,
    required String name,
    String? phone,
    String? address,
    String? notes,
  }) async {
    try {
      AppLogger.info('Updating supplier: $supplierId');

      // Get existing supplier
      final supplier = await read(supplierId);
      if (supplier == null) {
        throw SupplierNotFoundException('Supplier not found');
      }

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('Supplier name cannot be empty');
      }
      if (name.length > 100) {
        throw ValidationException('Supplier name too long');
      }

      // Check for duplicate name (excluding current)
      if (name.trim() != supplier.name) {
        final existing = await readWhere(
          where: '${DatabaseConstants.columnSuppliersName} = ?',
          whereArgs: [name.trim()],
        );

        if (existing.isNotEmpty) {
          throw ValidationException('Supplier with this name already exists');
        }
      }

      // Update supplier
      final updated = supplier.copyWith(
        name: name.trim(),
        phone: phone?.trim(),
        address: address?.trim(),
        notes: notes?.trim(),
        updatedAt: DateTime.now(),
      );

      await super.update(updated);
      AppLogger.info('Supplier updated successfully: $supplierId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Get supplier by ID
  Future<Supplier?> getSupplier(String supplierId) async {
    try {
      return await read(supplierId);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Get all suppliers
  Future<List<Supplier>> getAllSuppliers({String? orderBy}) async {
    try {
      return await readAll(
        orderBy: orderBy ?? '${DatabaseConstants.columnSuppliersName} ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get all suppliers', e, stackTrace);
      rethrow;
    }
  }

  /// Search suppliers by name
  Future<List<Supplier>> searchSuppliers(String query) async {
    try {
      if (query.trim().isEmpty) {
        return await getAllSuppliers();
      }

      final searchTerm = '%${query.trim()}%';
      return await readWhere(
        where: '${DatabaseConstants.columnSuppliersName} LIKE ?',
        whereArgs: [searchTerm],
        orderBy: '${DatabaseConstants.columnSuppliersName} ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to search suppliers', e, stackTrace);
      rethrow;
    }
  }

  /// Delete supplier (only if no purchases)
  Future<void> deleteSupplier(String supplierId) async {
    try {
      AppLogger.info('Deleting supplier: $supplierId');

      // Check if supplier has purchases
      final purchaseCount = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tablePurchases} '
        'WHERE ${DatabaseConstants.columnPurchasesSupplierId} = ?',
        [supplierId],
      );

      final count = (purchaseCount.first['count'] as int?) ?? 0;
      if (count > 0) {
        throw ValidationException(
          'Cannot delete supplier with $count associated purchases',
        );
      }

      await delete(supplierId);
      AppLogger.info('Supplier deleted: $supplierId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Get supplier count
  Future<int> getSupplierCount() async {
    try {
      return await count();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get supplier count', e, stackTrace);
      rethrow;
    }
  }

  /// Get suppliers by purchase frequency
  Future<List<Map<String, dynamic>>> getSuppliersByPurchaseCount({
    int limit = 10,
  }) async {
    try {
      final query =
          'SELECT s.*, COUNT(p.${DatabaseConstants.columnId}) as purchase_count '
          'FROM ${DatabaseConstants.tableSuppliers} s '
          'LEFT JOIN ${DatabaseConstants.tablePurchases} p ON s.${DatabaseConstants.columnId} = p.${DatabaseConstants.columnPurchasesSupplierId} '
          'GROUP BY s.${DatabaseConstants.columnId} '
          'ORDER BY purchase_count DESC '
          'LIMIT ?';

      return await db.rawQuery(query, [limit]);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get suppliers by purchase count', e, stackTrace);
      rethrow;
    }
  }
}

/// Custom exception
class SupplierNotFoundException extends AppException {
  SupplierNotFoundException(String message) : super(message);
}
