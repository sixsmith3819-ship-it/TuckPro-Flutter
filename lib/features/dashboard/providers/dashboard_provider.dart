import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/dashboard_stats.dart';
import '../repositories/dashboard_repository.dart';

/// Dashboard repository provider
final dashboardRepositoryProvider =
    FutureProvider<DashboardRepository>((ref) async {
  final db = await DatabaseService().database;
  return DashboardRepository(db);
});

/// Today's dashboard statistics
final todayStatsProvider = FutureProvider<DashboardStats>((ref) async {
  final repo = await ref.watch(dashboardRepositoryProvider.future);
  return repo.getTodayStats();
});

/// This week's dashboard statistics
final weekStatsProvider = FutureProvider<DashboardStats>((ref) async {
  final repo = await ref.watch(dashboardRepositoryProvider.future);
  return repo.getWeekStats();
});

/// This month's dashboard statistics
final monthStatsProvider = FutureProvider<DashboardStats>((ref) async {
  final repo = await ref.watch(dashboardRepositoryProvider.future);
  return repo.getMonthStats();
});

/// Quick stats for dashboard header
final quickStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = await ref.watch(dashboardRepositoryProvider.future);
  return repo.getQuickStats();
});

/// Low stock products
final lowStockProductsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = await ref.watch(dashboardRepositoryProvider.future);
  return repo.getLowStockProducts();
});

/// Recent sales
final recentSalesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = await ref.watch(dashboardRepositoryProvider.future);
  return repo.getRecentSales();
});

/// User activity
final userActivityProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = await ref.watch(dashboardRepositoryProvider.future);
  return repo.getUserActivity();
});

/// Selected time period (Today, Week, Month)
final timePeriodProvider = StateProvider<TimePeriod>((ref) {
  return TimePeriod.today;
});

/// Get stats based on selected time period
final selectedStatsProvider = FutureProvider<DashboardStats>((ref) async {
  final period = ref.watch(timePeriodProvider);
  final repo = await ref.watch(dashboardRepositoryProvider.future);

  switch (period) {
    case TimePeriod.today:
      return repo.getTodayStats();
    case TimePeriod.week:
      return repo.getWeekStats();
    case TimePeriod.month:
      return repo.getMonthStats();
  }
});

/// Time period enum
enum TimePeriod {
  today,
  week,
  month,
}

extension TimePeriodExtension on TimePeriod {
  String get label {
    switch (this) {
      case TimePeriod.today:
        return 'Today';
      case TimePeriod.week:
        return 'This Week';
      case TimePeriod.month:
        return 'This Month';
    }
  }
}
