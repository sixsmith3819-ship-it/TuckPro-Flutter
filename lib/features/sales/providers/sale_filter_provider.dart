import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/sale_model.dart';
import '../repositories/sale_repository.dart';

// ==============================================================================
// FILTER STATE
// ==============================================================================

/// Filter options for sales queries
class SaleFilter {
  /// Date range filter
  final DateTime? startDate;
  final DateTime? endDate;

  /// Payment method filter (null = show all)
  final PaymentMethod? paymentMethod;

  /// Value range filter
  final double? minAmount;
  final double? maxAmount;

  /// Include reversed sales or not
  final bool includeReversed;

  /// Sort order
  final SaleSortBy sortBy;

  const SaleFilter({
    this.startDate,
    this.endDate,
    this.paymentMethod,
    this.minAmount,
    this.maxAmount,
    this.includeReversed = false,
    this.sortBy = SaleSortBy.newestFirst,
  });

  /// Create a copy with optional changes
  SaleFilter copyWith({
    DateTime? startDate,
    DateTime? endDate,
    PaymentMethod? paymentMethod,
    double? minAmount,
    double? maxAmount,
    bool? includeReversed,
    SaleSortBy? sortBy,
  }) {
    return SaleFilter(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      includeReversed: includeReversed ?? this.includeReversed,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  /// Clear all filters
  SaleFilter clear() => const SaleFilter();

  /// Quick filter: today's sales
  static SaleFilter today() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return SaleFilter(startDate: start, endDate: end);
  }

  /// Quick filter: last 7 days
  static SaleFilter last7Days() {
    final end = DateTime.now();
    final start = end.subtract(const Duration(days: 7));
    return SaleFilter(startDate: start, endDate: end);
  }

  /// Quick filter: last 30 days
  static SaleFilter last30Days() {
    final end = DateTime.now();
    final start = end.subtract(const Duration(days: 30));
    return SaleFilter(startDate: start, endDate: end);
  }

  /// Quick filter: this month
  static SaleFilter thisMonth() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    return SaleFilter(startDate: start, endDate: end);
  }
}

/// Sort options for sales
enum SaleSortBy {
  newestFirst,
  oldestFirst,
  highestValue,
  lowestValue,
}

// ==============================================================================
// FILTER PROVIDERS
// ==============================================================================

final saleFilterProvider = StateProvider<SaleFilter>((ref) {
  return const SaleFilter();
});

/// Filtered and sorted sales based on current filter state
final filteredSalesProvider = FutureProvider<List<Sale>>((ref) async {
  final filter = ref.watch(saleFilterProvider);
  final repo = SaleRepository(DatabaseService());

  List<Sale> results = [];

  // Apply date range filter
  if (filter.startDate != null && filter.endDate != null) {
    results = await repo.getSalesByDateRange(
      filter.startDate!,
      filter.endDate!,
      limit: 1000,
    );
  } else {
    results = await repo.getAllSales(limit: 1000);
  }

  // Apply payment method filter
  if (filter.paymentMethod != null) {
    results = results
        .where((sale) => sale.paymentMethod == filter.paymentMethod)
        .toList();
  }

  // Apply value range filter
  if (filter.minAmount != null || filter.maxAmount != null) {
    results = results.where((sale) {
      if (filter.minAmount != null && sale.totalAmount < filter.minAmount!) {
        return false;
      }
      if (filter.maxAmount != null && sale.totalAmount > filter.maxAmount!) {
        return false;
      }
      return true;
    }).toList();
  }

  // Filter out reversed if needed
  if (!filter.includeReversed) {
    final reversedSales = await repo.getAllReversedSales(limit: 1000);
    final reversedIds = reversedSales.map((s) => s.id).toSet();
    results = results.where((s) => !reversedIds.contains(s.id)).toList();
  }

  // Apply sort
  switch (filter.sortBy) {
    case SaleSortBy.newestFirst:
      results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      break;
    case SaleSortBy.oldestFirst:
      results.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      break;
    case SaleSortBy.highestValue:
      results.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
      break;
    case SaleSortBy.lowestValue:
      results.sort((a, b) => a.totalAmount.compareTo(b.totalAmount));
      break;
  }

  return results;
});

/// Filter statistics
final filteredSalesStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final sales = await ref.watch(filteredSalesProvider.future);

  return {
    'count': sales.length,
    'total': sales.fold<double>(0, (sum, sale) => sum + sale.totalAmount),
    'average': sales.isEmpty ? 0.0 : sales.fold<double>(0, (sum, sale) => sum + sale.totalAmount) / sales.length,
  };
});

// ==============================================================================
// QUICK FILTERS (Helpers)
// ==============================================================================

final salesTodayProvider = FutureProvider<List<Sale>>((ref) async {
  ref.watch(saleFilterProvider.notifier).state = SaleFilter.today();
  return ref.watch(filteredSalesProvider.future);
});

final salesLast7DaysProvider = FutureProvider<List<Sale>>((ref) async {
  ref.watch(saleFilterProvider.notifier).state = SaleFilter.last7Days();
  return ref.watch(filteredSalesProvider.future);
});

final salesLast30DaysProvider = FutureProvider<List<Sale>>((ref) async {
  ref.watch(saleFilterProvider.notifier).state = SaleFilter.last30Days();
  return ref.watch(filteredSalesProvider.future);
});

final salesThisMonthProvider = FutureProvider<List<Sale>>((ref) async {
  ref.watch(saleFilterProvider.notifier).state = SaleFilter.thisMonth();
  return ref.watch(filteredSalesProvider.future);
});
