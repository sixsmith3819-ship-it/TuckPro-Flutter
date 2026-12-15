import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/supplier_model.dart';
import '../repositories/supplier_repository.dart';

// ==============================================================================
// REPOSITORY
// ==============================================================================

final supplierRepositoryProvider = FutureProvider<SupplierRepository>((ref) async {
  await DatabaseService().database;
  return SupplierRepository(DatabaseService());
});

// ==============================================================================
// READ PROVIDERS
// ==============================================================================

/// All suppliers, ordered by name
final allSuppliersProvider = FutureProvider<List<Supplier>>((ref) async {
  final repo = await ref.watch(supplierRepositoryProvider.future);
  return repo.getAllSuppliers();
});

/// Total supplier count
final supplierCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(supplierRepositoryProvider.future);
  return repo.getSupplierCount();
});

/// Get a specific supplier by ID
final supplierByIdProvider = FutureProvider.family<Supplier?, String>((ref, supplierId) async {
  final repo = await ref.watch(supplierRepositoryProvider.future);
  return repo.getSupplierById(supplierId);
});

// ==============================================================================
// SEARCH
// ==============================================================================

final supplierSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredSuppliersProvider = FutureProvider<List<Supplier>>((ref) async {
  final query = ref.watch(supplierSearchQueryProvider);
  final repo = await ref.watch(supplierRepositoryProvider.future);

  if (query.isEmpty) {
    return repo.getAllSuppliers();
  }

  return repo.searchSuppliers(query);
});

// ==============================================================================
// INVALIDATION HELPERS
// ==============================================================================

extension SupplierRefresh on WidgetRef {
  /// Refresh all supplier data
  void refreshSuppliers() {
    invalidate(allSuppliersProvider);
    invalidate(supplierCountProvider);
  }

  /// Refresh a specific supplier
  void refreshSupplierById(String supplierId) {
    invalidate(supplierByIdProvider(supplierId));
  }
}
