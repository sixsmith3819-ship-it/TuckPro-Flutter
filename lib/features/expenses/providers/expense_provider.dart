import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/expense_model.dart';
import '../models/expense_category.dart';
import '../repositories/expense_repository.dart';

// ==============================================================================
// REPOSITORY
// ==============================================================================

final expenseRepositoryProvider = FutureProvider<ExpenseRepository>((ref) async {
  await DatabaseService().database;
  return ExpenseRepository(DatabaseService());
});

// ==============================================================================
// READ PROVIDERS
// ==============================================================================

/// All expenses, newest first
final allExpensesProvider = FutureProvider<List<Expense>>((ref) async {
  final repo = await ref.watch(expenseRepositoryProvider.future);
  return repo.getAllExpenses();
});

/// Total expense count
final expenseCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(expenseRepositoryProvider.future);
  return repo.getExpenseCount();
});

/// Get a specific expense by ID
final expenseByIdProvider = FutureProvider.family<Expense?, String>((ref, expenseId) async {
  final repo = await ref.watch(expenseRepositoryProvider.future);
  return repo.getExpenseById(expenseId);
});

/// Total expenses (all time)
final totalExpensesProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(expenseRepositoryProvider.future);
  return repo.getTotalExpenses();
});

/// Today's total expenses
final todayExpensesProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(expenseRepositoryProvider.future);
  return repo.getTodayExpenses();
});

/// Expenses by category statistics
final expensesByCategoryProvider = FutureProvider<Map<ExpenseCategory, double>>((ref) async {
  final repo = await ref.watch(expenseRepositoryProvider.future);
  return repo.getExpensesByCategory_Total();
});

// ==============================================================================
// FILTERING STATE
// ==============================================================================

final expenseSearchQueryProvider = StateProvider<String>((ref) => '');

final selectedExpenseCategoryProvider = StateProvider<ExpenseCategory?>((ref) => null);

final expenseDateRangeProvider = StateProvider<({DateTime start, DateTime end})?>((ref) => null);

// ==============================================================================
// FILTERED RESULTS
// ==============================================================================

final filteredExpensesProvider = FutureProvider<List<Expense>>((ref) async {
  final query = ref.watch(expenseSearchQueryProvider);
  final category = ref.watch(selectedExpenseCategoryProvider);
  final dateRange = ref.watch(expenseDateRangeProvider);
  final repo = await ref.watch(expenseRepositoryProvider.future);

  List<Expense> results = [];

  // Apply date range filter
  if (dateRange != null) {
    results = await repo.getExpensesByDateRange(dateRange.start, dateRange.end);
  } else {
    results = await repo.getAllExpenses();
  }

  // Apply category filter
  if (category != null) {
    results = results.where((e) => e.category == category).toList();
  }

  // Apply search filter
  if (query.isNotEmpty) {
    final searchTerm = query.toLowerCase();
    results = results.where((e) {
      return e.title.toLowerCase().contains(searchTerm) ||
          (e.description?.toLowerCase().contains(searchTerm) ?? false);
    }).toList();
  }

  return results;
});

/// Filter statistics
final filteredExpensesStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final expenses = await ref.watch(filteredExpensesProvider.future);

  return {
    'count': expenses.length,
    'total': expenses.fold<double>(0, (sum, e) => sum + e.amount),
    'average': expenses.isEmpty ? 0.0 : expenses.fold<double>(0, (sum, e) => sum + e.amount) / expenses.length,
  };
});

// ==============================================================================
// INVALIDATION HELPERS
// ==============================================================================

extension ExpenseRefresh on WidgetRef {
  /// Refresh all expense data
  void refreshExpenses() {
    invalidate(allExpensesProvider);
    invalidate(expenseCountProvider);
    invalidate(totalExpensesProvider);
    invalidate(todayExpensesProvider);
    invalidate(expensesByCategoryProvider);
  }

  /// Refresh a specific expense
  void refreshExpenseById(String expenseId) {
    invalidate(expenseByIdProvider(expenseId));
  }

  /// Clear all filters
  void clearExpenseFilters() {
    invalidate(expenseSearchQueryProvider);
    invalidate(selectedExpenseCategoryProvider);
    invalidate(expenseDateRangeProvider);
  }
}
