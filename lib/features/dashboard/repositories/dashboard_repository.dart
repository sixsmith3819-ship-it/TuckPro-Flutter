import 'package:sqflite/sqflite.dart';
import '../models/dashboard_stats.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/utils/logger.dart';

/// Dashboard repository for fetching business metrics
class DashboardRepository {
  final Database db;

  DashboardRepository(this.db);

  /// Get dashboard statistics for today
  Future<DashboardStats> getTodayStats() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay =
          DateTime(today.year, today.month, today.day, 23, 59, 59);

      return await _getStatsForPeriod(startOfDay, endOfDay);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get today stats', e, stackTrace);
      return DashboardStats.empty();
    }
  }

  /// Get dashboard statistics for this week
  Future<DashboardStats> getWeekStats() async {
    try {
      final now = DateTime.now();
      final startOfWeek =
          now.subtract(Duration(days: now.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 6, hours: 23));

      return await _getStatsForPeriod(startOfWeek, endOfWeek);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get week stats', e, stackTrace);
      return DashboardStats.empty();
    }
  }

  /// Get dashboard statistics for this month
  Future<DashboardStats> getMonthStats() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      return await _getStatsForPeriod(startOfMonth, endOfMonth);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get month stats', e, stackTrace);
      return DashboardStats.empty();
    }
  }

  /// Get statistics for a specific period
  Future<DashboardStats> _getStatsForPeriod(
      DateTime startDate, DateTime endDate) async {
    try {
      final startStr = startDate.toIso8601String();
      final endStr = endDate.toIso8601String();

      // Note: These queries assume sales and expense tables exist
      // For now, we're setting placeholder values
      // These will be properly implemented once the tables are created in Phase 5+

      final totalSales = 0.0;
      final totalRevenue = 0.0;
      final totalExpenses = 0.0;
      final netProfit = totalRevenue - totalExpenses;

      // Get product counts
      final productCountResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableProducts}',
      );
      final totalProducts =
          (productCountResult.first['count'] as int?) ?? 0;

      // Get low stock products count
      // This assumes products have a quantity and minStock column
      final lowStockResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableProducts} '
        'WHERE quantity < minStock',
      );
      final lowStockProducts = (lowStockResult.first['count'] as int?) ?? 0;

      // Get user counts
      final userCountResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableUsers} '
        'WHERE is_active = 1',
      );
      final totalEmployees = (userCountResult.first['count'] as int?) ?? 0;
      final activeEmployees = totalEmployees; // All active users are considered active

      return DashboardStats(
        totalSales: totalSales,
        totalRevenue: totalRevenue,
        totalExpenses: totalExpenses,
        netProfit: netProfit,
        totalProducts: totalProducts,
        lowStockProducts: lowStockProducts,
        totalEmployees: totalEmployees,
        activeEmployees: activeEmployees,
        totalCustomers: 0, // To be implemented
        averageTransactionValue: 0,
        transactionCount: 0,
        periodStart: startDate,
        periodEnd: endDate,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get stats for period', e, stackTrace);
      return DashboardStats.empty();
    }
  }

  /// Get low stock products
  Future<List<Map<String, dynamic>>> getLowStockProducts({int limit = 5}) async {
    try {
      final result = await db.query(
        DatabaseConstants.tableProducts,
        where: 'quantity < minStock',
        orderBy: 'quantity ASC',
        limit: limit,
      );
      return result;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get low stock products', e, stackTrace);
      return [];
    }
  }

  /// Get recent sales
  /// Note: Assumes sales table exists
  Future<List<Map<String, dynamic>>> getRecentSales({int limit = 10}) async {
    try {
      // This will be implemented once sales table is created
      return [];
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get recent sales', e, stackTrace);
      return [];
    }
  }

  /// Get user activity (last logins)
  Future<List<Map<String, dynamic>>> getUserActivity({int limit = 5}) async {
    try {
      final result = await db.query(
        DatabaseConstants.tableUsers,
        where: 'is_active = 1',
        orderBy: 'last_login DESC',
        limit: limit,
      );
      return result;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get user activity', e, stackTrace);
      return [];
    }
  }

  /// Get quick stats for dashboard header
  Future<Map<String, dynamic>> getQuickStats() async {
    try {
      // Get total products
      final productCount = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableProducts}',
      );

      // Get active employees
      final employeeCount = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableUsers} '
        'WHERE is_active = 1',
      );

      return {
        'total_products': (productCount.first['count'] as int?) ?? 0,
        'active_employees': (employeeCount.first['count'] as int?) ?? 0,
        'timestamp': DateTime.now(),
      };
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get quick stats', e, stackTrace);
      return {
        'total_products': 0,
        'active_employees': 0,
        'timestamp': DateTime.now(),
      };
    }
  }
}
