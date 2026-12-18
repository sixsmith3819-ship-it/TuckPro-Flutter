import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tuckpro_app/core/database/database_service.dart';
import '../../products/providers/product_provider.dart';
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
/// This provider watches product changes and recalculates stats when products change
final alertStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  // Watch product changes to trigger recalculation when products are modified
  final productsAsync = ref.watch(allProductsProvider);

  // Only proceed to fetch stats if products are loaded (or if it's an error/loading state)
  // The key is that any change to products will invalidate this provider
  if (productsAsync is AsyncData) {
    // Products loaded successfully, fetch fresh stats from repository
    final repository = ref.watch(lowStockAlertRepositoryProvider);
    return repository.getAlertStats();
  } else if (productsAsync is AsyncError) {
    // If products failed to load, still attempt to get stats from database
    final repository = ref.watch(lowStockAlertRepositoryProvider);
    return repository.getAlertStats();
  } else {
    // Products still loading, return empty stats
    return {
      'total_active': 0,
      'critical_count': 0,
      'low_stock_count': 0,
      'out_of_stock_count': 0,
    };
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
  }
}
