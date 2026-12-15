/// Dashboard statistics and metrics
class DashboardStats {
  final double totalSales;
  final double totalRevenue;
  final double totalExpenses;
  final double netProfit;
  final int totalProducts;
  final int lowStockProducts;
  final int totalEmployees;
  final int activeEmployees;
  final int totalCustomers;
  final double averageTransactionValue;
  final int transactionCount;
  final DateTime periodStart;
  final DateTime periodEnd;

  const DashboardStats({
    required this.totalSales,
    required this.totalRevenue,
    required this.totalExpenses,
    required this.netProfit,
    required this.totalProducts,
    required this.lowStockProducts,
    required this.totalEmployees,
    required this.activeEmployees,
    required this.totalCustomers,
    required this.averageTransactionValue,
    required this.transactionCount,
    required this.periodStart,
    required this.periodEnd,
  });

  /// Create empty stats
  factory DashboardStats.empty() {
    return DashboardStats(
      totalSales: 0,
      totalRevenue: 0,
      totalExpenses: 0,
      netProfit: 0,
      totalProducts: 0,
      lowStockProducts: 0,
      totalEmployees: 0,
      activeEmployees: 0,
      totalCustomers: 0,
      averageTransactionValue: 0,
      transactionCount: 0,
      periodStart: DateTime.now(),
      periodEnd: DateTime.now(),
    );
  }

  /// Create from map
  factory DashboardStats.fromMap(Map<String, dynamic> map) {
    return DashboardStats(
      totalSales: (map['total_sales'] as num?)?.toDouble() ?? 0,
      totalRevenue: (map['total_revenue'] as num?)?.toDouble() ?? 0,
      totalExpenses: (map['total_expenses'] as num?)?.toDouble() ?? 0,
      netProfit: (map['net_profit'] as num?)?.toDouble() ?? 0,
      totalProducts: map['total_products'] as int? ?? 0,
      lowStockProducts: map['low_stock_products'] as int? ?? 0,
      totalEmployees: map['total_employees'] as int? ?? 0,
      activeEmployees: map['active_employees'] as int? ?? 0,
      totalCustomers: map['total_customers'] as int? ?? 0,
      averageTransactionValue:
          (map['average_transaction_value'] as num?)?.toDouble() ?? 0,
      transactionCount: map['transaction_count'] as int? ?? 0,
      periodStart: map['period_start'] != null
          ? DateTime.parse(map['period_start'] as String)
          : DateTime.now(),
      periodEnd: map['period_end'] != null
          ? DateTime.parse(map['period_end'] as String)
          : DateTime.now(),
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'total_sales': totalSales,
      'total_revenue': totalRevenue,
      'total_expenses': totalExpenses,
      'net_profit': netProfit,
      'total_products': totalProducts,
      'low_stock_products': lowStockProducts,
      'total_employees': totalEmployees,
      'active_employees': activeEmployees,
      'total_customers': totalCustomers,
      'average_transaction_value': averageTransactionValue,
      'transaction_count': transactionCount,
      'period_start': periodStart.toIso8601String(),
      'period_end': periodEnd.toIso8601String(),
    };
  }

  /// Calculate profit margin percentage
  double get profitMargin =>
      totalRevenue > 0 ? (netProfit / totalRevenue) * 100 : 0;

  /// Calculate expense ratio
  double get expenseRatio =>
      totalRevenue > 0 ? (totalExpenses / totalRevenue) * 100 : 0;

  /// Copy with updated fields
  DashboardStats copyWith({
    double? totalSales,
    double? totalRevenue,
    double? totalExpenses,
    double? netProfit,
    int? totalProducts,
    int? lowStockProducts,
    int? totalEmployees,
    int? activeEmployees,
    int? totalCustomers,
    double? averageTransactionValue,
    int? transactionCount,
    DateTime? periodStart,
    DateTime? periodEnd,
  }) {
    return DashboardStats(
      totalSales: totalSales ?? this.totalSales,
      totalRevenue: totalRevenue ?? this.totalRevenue,
      totalExpenses: totalExpenses ?? this.totalExpenses,
      netProfit: netProfit ?? this.netProfit,
      totalProducts: totalProducts ?? this.totalProducts,
      lowStockProducts: lowStockProducts ?? this.lowStockProducts,
      totalEmployees: totalEmployees ?? this.totalEmployees,
      activeEmployees: activeEmployees ?? this.activeEmployees,
      totalCustomers: totalCustomers ?? this.totalCustomers,
      averageTransactionValue:
          averageTransactionValue ?? this.averageTransactionValue,
      transactionCount: transactionCount ?? this.transactionCount,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
    );
  }
}
