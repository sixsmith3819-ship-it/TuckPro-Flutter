import 'package:uuid/uuid.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/database_service.dart';
import '../../../core/exceptions/app_exceptions.dart' as app_ex;
import '../../../core/utils/logger.dart';
import '../models/supplier_model.dart';

/// Repository for supplier management
class SupplierRepository {
  final DatabaseService _service;

  SupplierRepository(this._service);

  /// Create a new supplier
  Future<String> createSupplier({
    required String name,
    String? phone,
    String? address,
    String? notes,
  }) async {
    try {
      if (name.trim().isEmpty) {
        throw app_ex.ValidationException('Supplier name cannot be empty');
      }

      final supplier = Supplier.create(
        name: name.trim(),
        phone: phone?.trim(),
        address: address?.trim(),
        notes: notes?.trim(),
      );

      await _service.insert(
        DatabaseConstants.tableSuppliers,
        supplier.toMap(),
      );

      AppLogger.info('Supplier created: ${supplier.id} ($name)');
      return supplier.id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Get a supplier by ID
  Future<Supplier?> getSupplierById(String supplierId) async {
    try {
      final rows = await _service.query(
        DatabaseConstants.tableSuppliers,
        where: '${DatabaseConstants.columnId} = ?',
        whereArgs: [supplierId],
      );
      if (rows.isEmpty) return null;
      return Supplier.fromMap(rows.first);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Get all suppliers, ordered by name
  Future<List<Supplier>> getAllSuppliers() async {
    try {
      final rows = await _service.query(
        DatabaseConstants.tableSuppliers,
        orderBy: '${DatabaseConstants.columnSuppliersName} ASC',
      );
      return rows.map(Supplier.fromMap).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch suppliers', e, stackTrace);
      rethrow;
    }
  }

  /// Search suppliers by name
  Future<List<Supplier>> searchSuppliers(String query) async {
    try {
      if (query.trim().isEmpty) {
        return getAllSuppliers();
      }

      final searchTerm = '%${query.trim()}%';
      final rows = await _service.query(
        DatabaseConstants.tableSuppliers,
        where: '${DatabaseConstants.columnSuppliersName} LIKE ?',
        whereArgs: [searchTerm],
        orderBy: '${DatabaseConstants.columnSuppliersName} ASC',
      );
      return rows.map(Supplier.fromMap).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to search suppliers', e, stackTrace);
      rethrow;
    }
  }

  /// Update a supplier
  Future<void> updateSupplier(Supplier supplier) async {
    try {
      if (supplier.name.trim().isEmpty) {
        throw app_ex.ValidationException('Supplier name cannot be empty');
      }

      final updated = supplier.copyWith(
        updatedAt: DateTime.now(),
      );

      await _service.update(
        DatabaseConstants.tableSuppliers,
        updated.toMap(),
        where: '${DatabaseConstants.columnId} = ?',
        whereArgs: [supplier.id],
      );

      AppLogger.info('Supplier updated: ${supplier.id}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Delete a supplier (with validation to ensure no active purchases)
  Future<void> deleteSupplier(String supplierId) async {
    try {
      // Check if supplier has any purchases
      final purchases = await _service.query(
        DatabaseConstants.tablePurchases,
        where: '${DatabaseConstants.columnPurchasesSupplierId} = ?',
        whereArgs: [supplierId],
      );

      if (purchases.isNotEmpty) {
        throw app_ex.ValidationException(
          'Cannot delete supplier with existing purchase records',
        );
      }

      await _service.delete(
        DatabaseConstants.tableSuppliers,
        where: '${DatabaseConstants.columnId} = ?',
        whereArgs: [supplierId],
      );

      AppLogger.info('Supplier deleted: $supplierId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete supplier', e, stackTrace);
      rethrow;
    }
  }

  /// Get total number of suppliers
  Future<int> getSupplierCount() async {
    try {
      final rows = await _service.rawQuery(
        'SELECT COUNT(*) as c FROM ${DatabaseConstants.tableSuppliers}',
      );
      return (rows.first['c'] as int?) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to count suppliers', e, stackTrace);
      rethrow;
    }
  }
}
