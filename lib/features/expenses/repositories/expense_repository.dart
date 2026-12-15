import 'package:uuid/uuid.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/database_service.dart';
import '../../../core/exceptions/app_exceptions.dart' as app_ex;
import '../../../core/utils/logger.dart';
import '../models/expense_model.dart';
import '../models/expense_category.dart';

/// Repository for expense management
class ExpenseRepository {
  final DatabaseService _service;

  ExpenseRepository(this._service);

  /// Create a new expense
  Future<String> createExpense({
    required String title,
    required ExpenseCategory category,
    required double amount,
    required String userId,
    String? description,
    DateTime? expenseDate,
  }) async {
    try {
      if (title.trim().isEmpty) {
        throw app_ex.ValidationException('Expense title cannot be empty');
      }
      if (amount <= 0) {
        throw app_ex.ValidationException('Expense amount must be greater than zero');
      }

      final expense = Expense.create(
        title: title.trim(),
        category: category,
        amount: amount,
        userId: userId,
        description: description?.trim(),
        expenseDate: expenseDate,
      );

      await _service.insert(
        DatabaseConstants.tableExpenses,
        expense.toMap(),
      );

      AppLogger.info('Expense created: ${expense.id} ($title - ${category.displayName})');
      return expense.id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create expense', e, stackTrace);
      rethrow;
    }
  }

  /// Get an expense by ID
  Future<Expense?> getExpenseById(String expenseId) async {
    try {
      final rows = await _service.query(
        DatabaseConstants.tableExpenses,
        where: '${DatabaseConstants.columnId} = ?',
        whereArgs: [expenseId],
      );
      if (rows.isEmpty) return null;
      return Expense.fromMap(rows.first);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch expense', e, stackTrace);
      rethrow;
    }
  }

  /// Get all expenses, newest first
  Future<List<Expense>> getAllExpenses({int limit = 500}) async {
    try {
      final rows = await _service.query(
        DatabaseConstants.tableExpenses,
        orderBy: '${DatabaseConstants.columnExpensesExpenseDate} DESC',
        limit: limit,
      );
      return rows.map(Expense.fromMap).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch expenses', e, stackTrace);
      rethrow;
    }
  }

  /// Get expenses by date range
  Future<List<Expense>> getExpensesByDateRange(DateTime start, DateTime end) async {
    try {
      final rows = await _service.query(
        DatabaseConstants.tableExpenses,
        where: '${DatabaseConstants.columnExpensesExpenseDate} >= ? AND ${DatabaseConstants.columnExpensesExpenseDate} <= ?',
        whereArgs: [start.toIso8601String(), end.toIso8601String()],
        orderBy: '${DatabaseConstants.columnExpensesExpenseDate} DESC',
      );
      return rows.map(Expense.fromMap).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch expenses by date range', e, stackTrace);
      rethrow;
    }
  }

  /// Get expenses by category
  Future<List<Expense>> getExpensesByCategory(ExpenseCategory category) async {
    try {
      final rows = await _service.query(
        DatabaseConstants.tableExpenses,
        where: '${DatabaseConstants.columnExpensesCategory} = ?',
        whereArgs: [category.toDBString],
        orderBy: '${DatabaseConstants.columnExpensesExpenseDate} DESC',
      );
      return rows.map(Expense.fromMap).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch expenses by category', e, stackTrace);
      rethrow;
    }
  }

  /// Get expenses by amount range
  Future<List<Expense>> getExpensesByAmountRange(double minAmount, double maxAmount) async {
    try {
      final rows = await _service.query(
        DatabaseConstants.tableExpenses,
        where: '${DatabaseConstants.columnExpensesAmount} >= ? AND ${DatabaseConstants.columnExpensesAmount} <= ?',
        whereArgs: [minAmount, maxAmount],
        orderBy: '${DatabaseConstants.columnExpensesExpenseDate} DESC',
      );
      return rows.map(Expense.fromMap).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch expenses by amount range', e, stackTrace);
      rethrow;
    }
  }

  /// Search expenses by title/description
  Future<List<Expense>> searchExpenses(String query) async {
    try {
      if (query.trim().isEmpty) {
        return getAllExpenses();
      }

      final searchTerm = '%${query.trim()}%';
      final rows = await _service.query(
        DatabaseConstants.tableExpenses,
        where: '${DatabaseConstants.columnExpensesTitle} LIKE ? OR ${DatabaseConstants.columnExpensesDescription} LIKE ?',
        whereArgs: [searchTerm, searchTerm],
        orderBy: '${DatabaseConstants.columnExpensesExpenseDate} DESC',
      );
      return rows.map(Expense.fromMap).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to search expenses', e, stackTrace);
      rethrow;
    }
  }

  /// Update an expense
  Future<void> updateExpense(Expense expense) async {
    try {
      if (expense.title.trim().isEmpty) {
        throw app_ex.ValidationException('Expense title cannot be empty');
      }
      if (expense.amount <= 0) {
        throw app_ex.ValidationException('Expense amount must be greater than zero');
      }

      final updated = expense.copyWith(
        updatedAt: DateTime.now(),
      );

      await _service.update(
        DatabaseConstants.tableExpenses,
        updated.toMap(),
        where: '${DatabaseConstants.columnId} = ?',
        whereArgs: [expense.id],
      );

      AppLogger.info('Expense updated: ${expense.id}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update expense', e, stackTrace);
      rethrow;
    }
  }

  /// Delete an expense
  Future<void> deleteExpense(String expenseId) async {
    try {
      await _service.delete(
        DatabaseConstants.tableExpenses,
        where: '${DatabaseConstants.columnId} = ?',
        whereArgs: [expenseId],
      );

      AppLogger.info('Expense deleted: $expenseId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete expense', e, stackTrace);
      rethrow;
    }
  }

  /// Get total expenses (all time or by date range)
  Future<double> getTotalExpenses({DateTime? start, DateTime? end}) async {
    try {
      var sql = 'SELECT SUM(${DatabaseConstants.columnExpensesAmount}) as total FROM ${DatabaseConstants.tableExpenses}';
      final args = <dynamic>[];

      if (start != null && end != null) {
        sql += ' WHERE ${DatabaseConstants.columnExpensesExpenseDate} >= ? AND ${DatabaseConstants.columnExpensesExpenseDate} <= ?';
        args.addAll([start.toIso8601String(), end.toIso8601String()]);
      }

      final rows = await _service.rawQuery(sql, args);
      return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get total expenses', e, stackTrace);
      rethrow;
    }
  }

  /// Get expenses count
  Future<int> getExpenseCount() async {
    try {
      final rows = await _service.rawQuery(
        'SELECT COUNT(*) as c FROM ${DatabaseConstants.tableExpenses}',
      );
      return (rows.first['c'] as int?) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to count expenses', e, stackTrace);
      rethrow;
    }
  }

  /// Get expenses statistics by category
  Future<Map<ExpenseCategory, double>> getExpensesByCategory_Total() async {
    try {
      final rows = await _service.rawQuery(
        'SELECT ${DatabaseConstants.columnExpensesCategory}, SUM(${DatabaseConstants.columnExpensesAmount}) as total '
        'FROM ${DatabaseConstants.tableExpenses} '
        'GROUP BY ${DatabaseConstants.columnExpensesCategory}',
      );

      final stats = <ExpenseCategory, double>{};
      for (final row in rows) {
        final categoryStr = row[DatabaseConstants.columnExpensesCategory] as String?;
        final total = (row['total'] as num?)?.toDouble() ?? 0;
        if (categoryStr != null) {
          stats[ExpenseCategory.fromDBString(categoryStr)] = total;
        }
      }

      return stats;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get category statistics', e, stackTrace);
      rethrow;
    }
  }

  /// Get today's total expenses
  Future<double> getTodayExpenses() async {
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final end = start.add(const Duration(days: 1));
      return getTotalExpenses(start: start, end: end);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get today expenses', e, stackTrace);
      rethrow;
    }
  }
}
