import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'low_stock_alert_provider.dart';
import 'stock_status_provider.dart';

/// Model for dashboard summary data
class DashboardAlertSummary {
  final int totalActiveAlerts;
  final int criticalCount;
  final int lowStockCount;
  final int outOfStockCount;
  final List<String> topCriticalProductIds; // Top 3 critical products
  final int totalProductsNeedingAlerts;

  DashboardAlertSummary({
    required this.totalActiveAlerts,
    required this.criticalCount,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.topCriticalProductIds,
    required this.totalProductsNeedingAlerts,
  });

  /// Check if there are any critical alerts
  bool get hasCriticalAlerts => criticalCount > 0;

  /// Check if there are any out of stock items
  bool get hasOutOfStockItems => outOfStockCount > 0;

  /// Get total alert count
  int get totalAlerts => criticalCount + lowStockCount + outOfStockCount;

  /// Get priority level (0 = no alerts, 1 = low, 2 = critical, 3 = out of stock)
  int get priorityLevel {
    if (outOfStockCount > 0) return 3;
    if (criticalCount > 0) return 2;
    if (lowStockCount > 0) return 1;
    return 0;
  }

  @override
  String toString() {
    return 'DashboardAlertSummary(active: $totalActiveAlerts, critical: $criticalCount, '
        'low: $lowStockCount, outOfStock: $outOfStockCount)';
  }
}

/// Provider for dashboard alert summary
final dashboardAlertSummaryProvider =
    FutureProvider<DashboardAlertSummary>((ref) async {
  // Get statistics
  final stats = await ref.watch(alertStatsProvider.future);

  // Get top critical products
  final topCriticalIds =
      await ref.watch(topUrgentProductsProvider(3).future);

  // Get products needing alerts
  final alertCount = await ref.watch(alertNeededCountProvider.future);

  return DashboardAlertSummary(
    totalActiveAlerts: stats['total_active'] ?? 0,
    criticalCount: stats['critical_count'] ?? 0,
    lowStockCount: stats['low_stock_count'] ?? 0,
    outOfStockCount: stats['out_of_stock_count'] ?? 0,
    topCriticalProductIds: topCriticalIds,
    totalProductsNeedingAlerts: alertCount,
  );
});

/// Provider for status badge text
final statusBadgeTextProvider = FutureProvider<String>((ref) async {
  final summary = await ref.watch(dashboardAlertSummaryProvider.future);

  if (summary.outOfStockCount > 0) {
    return '${summary.outOfStockCount} items out of stock';
  }
  if (summary.criticalCount > 0) {
    return '${summary.criticalCount} critical items';
  }
  if (summary.lowStockCount > 0) {
    return '${summary.lowStockCount} low stock items';
  }
  return 'All items in stock';
});

/// Provider to check if dashboard alert banner should show
final shouldShowAlertBannerProvider = FutureProvider<bool>((ref) async {
  final summary = await ref.watch(dashboardAlertSummaryProvider.future);
  return summary.outOfStockCount > 0 || summary.criticalCount > 0;
});

/// Extension to refresh dashboard data in WidgetRef
extension DashboardAlertRefresh on WidgetRef {
  void refreshDashboardAlerts() {
    invalidate(dashboardAlertSummaryProvider);
    invalidate(alertStatsProvider);
    invalidate(topUrgentProductsProvider(3));
    invalidate(alertNeededCountProvider);
    invalidate(statusBadgeTextProvider);
    invalidate(shouldShowAlertBannerProvider);
  }
}
