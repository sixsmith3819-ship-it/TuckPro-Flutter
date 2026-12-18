import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/supplier_model.dart';
import '../models/purchase_model.dart';
import '../repositories/supplier_repository.dart';
import '../repositories/purchase_repository.dart';

// ==============================================================================
// REPOSITORY PROVIDERS
// ==============================================================================

/// Supplier repository provider
final supplierRepositoryProvider =
    FutureProvider<SupplierRepository>((ref) async {
  final db = await DatabaseService().database;
  return SupplierRepository(db);
});

/// Purchase repository provider
final purchaseRepositoryProvider =
    FutureProvider<PurchaseRepository>((ref) async {
  final db = await DatabaseService().database;
  return PurchaseRepository(db);
});

// ==============================================================================
// SUPPLIER PROVIDERS
// ==============================================================================

/// Search query for suppliers
final supplierSearchQueryProvider = StateProvider<String>((ref) => '');

/// All suppliers
final allSuppliersProvider = FutureProvider<List<Supplier>>((ref) async {
  final repo = await ref.watch(supplierRepositoryProvider.future);
  return repo.getAllSuppliers();
});

/// Search suppliers by name
final searchSuppliersProvider =
    FutureProvider<List<Supplier>>((ref) async {
  final query = ref.watch(supplierSearchQueryProvider);
  final repo = await ref.watch(supplierRepositoryProvider.future);

  if (query.isEmpty) {
    return repo.getAllSuppliers();
  }
  return repo.searchSuppliers(query);
});

/// Single supplier
final singleSupplierProvider =
    FutureProvider.family<Supplier?, String>((ref, supplierId) async {
  final repo = await ref.watch(supplierRepositoryProvider.future);
  return repo.getSupplier(supplierId);
});

/// Supplier count
final supplierCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(supplierRepositoryProvider.future);
  return repo.getSupplierCount();
});

/// Top suppliers by purchase count
final topSuppliersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = await ref.watch(supplierRepositoryProvider.future);
  return repo.getSuppliersByPurchaseCount(limit: 5);
});

// ==============================================================================
// PURCHASE PROVIDERS
// ==============================================================================

/// All purchases (paginated)
final allPurchasesProvider = FutureProvider<List<Purchase>>((ref) async {
  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getAllPurchases(limit: 100);
});

/// Purchases by supplier
final purchasesBySupplierProvider =
    FutureProvider.family<List<Purchase>, String>((ref, supplierId) async {
  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getPurchasesBySupplier(supplierId);
});

/// Purchases by user
final purchasesByUserProvider =
    FutureProvider.family<List<Purchase>, String>((ref, userId) async {
  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getPurchasesByUser(userId);
});

/// Single purchase with items
final singlePurchaseProvider =
    FutureProvider.family<Purchase?, String>((ref, purchaseId) async {
  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getPurchaseWithItems(purchaseId);
});

/// Purchase count
final purchaseCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getPurchaseCount();
});

/// Total spent (all time)
final totalSpentProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getTotalSpent();
});

// ==============================================================================
// DATE RANGE FILTERING
// ==============================================================================

/// Date range state for filtering purchases
final purchaseDateRangeProvider =
    StateProvider<({DateTime start, DateTime end})?>((ref) {
  final now = DateTime.now();
  return (
    start: now.subtract(const Duration(days: 30)),
    end: now,
  );
});

/// Get purchases by date range
final purchasesByDateRangeProvider =
    FutureProvider<List<Purchase>>((ref) async {
  final dateRange = ref.watch(purchaseDateRangeProvider);
  if (dateRange == null) {
    return [];
  }

  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getPurchasesByDateRange(
    dateRange.start,
    dateRange.end,
    limit: 100,
  );
});

// ==============================================================================
// STATISTICS PROVIDERS
// ==============================================================================

/// Purchase statistics
final purchaseStatsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = await ref.watch(purchaseRepositoryProvider.future);
  return repo.getPurchaseStats();
});

/// Purchase statistics for date range
final purchaseStatsForDateRangeProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final dateRange = ref.watch(purchaseDateRangeProvider);
  final repo = await ref.watch(purchaseRepositoryProvider.future);

  if (dateRange == null) {
    return {'purchase_count': 0, 'total_spent': 0.0, 'avg_purchase': 0.0};
  }

  return repo.getPurchaseStats(
    startDate: dateRange.start,
    endDate: dateRange.end,
  );
});

// ==============================================================================
// INVALIDATION HELPERS
// ==============================================================================

/// Helper to refresh purchase data
extension PurchaseRefresh on WidgetRef {
  Future<void> refreshSuppliers() async {
    invalidate(allSuppliersProvider);
    invalidate(searchSuppliersProvider);
    invalidate(supplierCountProvider);
    invalidate(topSuppliersProvider);
  }

  Future<void> refreshSingleSupplier(String supplierId) async {
    invalidate(singleSupplierProvider(supplierId));
  }

  Future<void> refreshPurchases() async {
    invalidate(allPurchasesProvider);
    invalidate(purchaseCountProvider);
    invalidate(totalSpentProvider);
    invalidate(purchaseStatsProvider);
    invalidate(purchasesByDateRangeProvider);
    invalidate(purchaseStatsForDateRangeProvider);
  }

  Future<void> refreshPurchasesBySupplier(String supplierId) async {
    invalidate(purchasesBySupplierProvider(supplierId));
  }

  Future<void> refreshSinglePurchase(String purchaseId) async {
    invalidate(singlePurchaseProvider(purchaseId));
  }

  Future<void> refreshAllPurchaseData() async {
    await refreshSuppliers();
    await refreshPurchases();
  }
}
