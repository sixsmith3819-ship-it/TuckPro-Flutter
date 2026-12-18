import 'package:uuid/uuid.dart';
import 'expense_category.dart';

/// An expense record
class Expense {
  final String id;
  final String title;
  final ExpenseCategory category;
  final double amount;
  final String? description;
  final DateTime expenseDate;
  final String userId; // FK: users.id
  final DateTime createdAt;
  final DateTime updatedAt;

  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    this.description,
    required this.expenseDate,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
  });

  Expense copyWith({
    String? id,
    String? title,
    ExpenseCategory? category,
    double? amount,
    String? description,
    DateTime? expenseDate,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      expenseDate: expenseDate ?? this.expenseDate,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category.toDBString,
      'amount': amount,
      'description': description,
      'expense_date': expenseDate.toIso8601String(),
      'user_id': userId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      title: map['title'] as String,
      category: ExpenseCategory.fromDBString(map['category'] as String? ?? 'other'),
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      description: map['description'] as String?,
      expenseDate: DateTime.parse(map['expense_date'] as String),
      userId: map['user_id'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Create a new expense with generated ID
  static Expense create({
    required String title,
    required ExpenseCategory category,
    required double amount,
    required String userId,
    String? description,
    DateTime? expenseDate,
  }) {
    final now = DateTime.now();
    return Expense(
      id: const Uuid().v4(),
      title: title,
      category: category,
      amount: amount,
      description: description,
      expenseDate: expenseDate ?? now,
      userId: userId,
      createdAt: now,
      updatedAt: now,
    );
  }
}
