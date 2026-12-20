import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tuckpro_app/core/database/database_service.dart';
import '../../products/providers/product_provider.dart';
import '../../products/models/product_model.dart';
import '../models/low_stock_alert_model.dart';
import '../models/stock_status_model.dart';
import '../repositories/low_stock_alert_repository.dart';

/// Provider for LowStockAlertRepository
final lowStockAlertRepositoryProvider = Provider<LowStockAlertRepository>((
  ref,
) {
  final database = ref.watch(databaseServiceProvider);
  return LowStockAlertRepository(database: database);
});

/// Provider for database service (from core)
final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService.instance;
});

/// Get all low stock alerts
final allLowStockAlertsProvider = FutureProvider<List<LowStockAlert>>((
  ref,
) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getAllAlerts();
});

/// Get active low stock alerts only
final activeLowStockAlertsProvider = FutureProvider<List<LowStockAlert>>((
  ref,
) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getActiveAlerts();
});

/// Get critical level alerts
final criticalAlertsProvider = FutureProvider<List<LowStockAlert>>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getAlertsByLevel(AlertLevel.critical);
});

/// Get low stock level alerts
final lowStockAlertsProvider = FutureProvider<List<LowStockAlert>>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getAlertsByLevel(AlertLevel.low);
});

/// Get out of stock alerts
final outOfStockAlertsProvider = FutureProvider<List<LowStockAlert>>((
  ref,
) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getAlertsByLevel(AlertLevel.outOfStock);
});

/// Get single alert by ID
final singleAlertProvider = FutureProvider.family<LowStockAlert?, String>((
  ref,
  alertId,
) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getAlertById(alertId);
});

/// Get alert by product ID
final alertByProductProvider = FutureProvider.family<LowStockAlert?, String>((
  ref,
  productId,
) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getAlertByProductId(productId);
});

/// Get active alert count
final activeAlertCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getActiveAlertCount();
});

/// Get critical alert count
final criticalAlertCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getCriticalAlertCount();
});

/// Get out of stock count
final outOfStockCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getOutOfStockCount();
});

/// Get low stock count
final lowStockCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getLowStockCount();
});

/// Get all alert statistics
/// Fetches stats directly from database, independent of product changes
final alertStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  return repository.getAlertStats();
});

/// Initialize and sync low stock alerts whenever products change
/// This creates/updates alerts for products that need them
final lowStockAlertSyncProvider = FutureProvider<void>((ref) async {
  final repository = ref.watch(lowStockAlertRepositoryProvider);
  final productsAsync = ref.watch(allProductsProvider);

  // When products change, sync alerts for all products
  if (productsAsync is AsyncData<List<Product>>) {
    final products = productsAsync.value;
    for (final product in products) {
      await repository.createAlertIfNeeded(product);
    }
  }
});

/// Search alerts by product name
final searchAlertsProvider = FutureProvider.family<List<LowStockAlert>, String>(
  (ref, query) async {
    final repository = ref.watch(lowStockAlertRepositoryProvider);
    if (query.isEmpty) {
      return repository.getAllAlerts();
    }
    return repository.searchAlerts(query);
  },
);

/// Filter state for alert level
final alertLevelFilterProvider = StateProvider<AlertLevel?>((ref) => null);

/// Sort state for alerts
final alertSortProvider = StateProvider<String>(
  (ref) => 'alertLevel',
); // alertLevel, quantity, date

/// Search query state
final alertSearchQueryProvider = StateProvider<String>((ref) => '');

/// Get filtered and sorted alerts based on UI state
final filteredAlertsProvider = FutureProvider<List<LowStockAlert>>((ref) async {
  final levelFilter = ref.watch(alertLevelFilterProvider);
  final sortBy = ref.watch(alertSortProvider);
  final searchQuery = ref.watch(alertSearchQueryProvider);

  // Get base alerts (search)
  late List<LowStockAlert> baseAlerts;
  if (searchQuery.isEmpty) {
    baseAlerts = await ref.watch(activeLowStockAlertsProvider.future);
  } else {
    baseAlerts = await ref.watch(searchAlertsProvider(searchQuery).future);
  }

  // Apply level filter
  if (levelFilter != null) {
    baseAlerts = baseAlerts
        .where((a) => a.alertLevelEnum == levelFilter)
        .toList();
  } else {
    // Only active if no level filter
    baseAlerts = baseAlerts.where((a) => a.isActive).toList();
  }

  // Sort
  switch (sortBy) {
    case 'alertLevel':
      // Sort by alert level priority (highest first)
      baseAlerts.sort(
        (a, b) =>
            a.alertLevelEnum.priority.compareTo(b.alertLevelEnum.priority),
      );
      break;
    case 'quantity':
      // Sort by quantity (lowest first)
      baseAlerts.sort((a, b) => a.currentQuantity.compareTo(b.currentQuantity));
      break;
    case 'date':
      // Sort by creation date (newest first)
      baseAlerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      break;
  }

  return baseAlerts;
});

/// Extension to refresh alert data in WidgetRef
extension LowStockAlertRefresh on WidgetRef {
  void refreshLowStockAlerts() {
    invalidate(allLowStockAlertsProvider);
    invalidate(activeLowStockAlertsProvider);
    invalidate(alertStatsProvider);
    invalidate(lowStockAlertSyncProvider);
  }

  void refreshAlert(String alertId) {
    invalidate(singleAlertProvider(alertId));
  }

  void refreshAlertByProduct(String productId) {
    invalidate(alertByProductProvider(productId));
  }

  void refreshAlertStats() {
    invalidate(activeAlertCountProvider);
    invalidate(criticalAlertCountProvider);
    invalidate(outOfStockCountProvider);
    invalidate(lowStockCountProvider);
    invalidate(alertStatsProvider);
    invalidate(lowStockAlertSyncProvider);
  }
}
