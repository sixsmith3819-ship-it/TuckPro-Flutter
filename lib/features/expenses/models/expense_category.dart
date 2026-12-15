import 'package:flutter/material.dart';

/// Predefined expense categories
enum ExpenseCategory {
  utilities,
  maintenance,
  supplies,
  staff,
  transportation,
  other;

  /// Display name for UI
  String get displayName {
    switch (this) {
      case ExpenseCategory.utilities:
        return 'Utilities';
      case ExpenseCategory.maintenance:
        return 'Maintenance';
      case ExpenseCategory.supplies:
        return 'Supplies';
      case ExpenseCategory.staff:
        return 'Staff';
      case ExpenseCategory.transportation:
        return 'Transportation';
      case ExpenseCategory.other:
        return 'Other';
    }
  }

  /// Description for the category
  String get description {
    switch (this) {
      case ExpenseCategory.utilities:
        return 'Electricity, water, rent, etc.';
      case ExpenseCategory.maintenance:
        return 'Repairs, cleaning, upkeep';
      case ExpenseCategory.supplies:
        return 'Office, cleaning, packaging';
      case ExpenseCategory.staff:
        return 'Salaries, bonuses, benefits';
      case ExpenseCategory.transportation:
        return 'Fuel, maintenance, delivery';
      case ExpenseCategory.other:
        return 'Miscellaneous expenses';
    }
  }

  /// Color for the category
  Color get color {
    switch (this) {
      case ExpenseCategory.utilities:
        return Colors.blue;
      case ExpenseCategory.maintenance:
        return Colors.orange;
      case ExpenseCategory.supplies:
        return Colors.purple;
      case ExpenseCategory.staff:
        return Colors.green;
      case ExpenseCategory.transportation:
        return Colors.red;
      case ExpenseCategory.other:
        return Colors.grey;
    }
  }

  /// Convert to database string
  String get toDBString => name;

  /// Convert from database string
  static ExpenseCategory fromDBString(String value) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.toDBString == value,
      orElse: () => ExpenseCategory.other,
    );
  }

  /// Get all categories as list
  static List<ExpenseCategory> getAllCategories() {
    return ExpenseCategory.values;
  }
}
