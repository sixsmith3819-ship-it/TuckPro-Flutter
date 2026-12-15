import 'package:flutter/material.dart';

/// Enum representing the stock status of a product
enum StockStatus {
  inStock,      // quantity > min_stock_level
  lowStock,     // 0 < quantity <= min_stock_level
  critical,     // quantity < (min_stock_level * 0.5)
  outOfStock,   // quantity == 0
}

/// Extension on [StockStatus] for display and styling properties
extension StockStatusExtension on StockStatus {
  /// Get human-readable name for the status
  String get displayName {
    switch (this) {
      case StockStatus.inStock:
        return 'In Stock';
      case StockStatus.lowStock:
        return 'Low Stock';
      case StockStatus.critical:
        return 'Critical Stock';
      case StockStatus.outOfStock:
        return 'Out of Stock';
    }
  }

  /// Get color for UI display based on status
  Color get color {
    switch (this) {
      case StockStatus.inStock:
        return Colors.green;
      case StockStatus.lowStock:
        return Colors.orange;
      case StockStatus.critical:
        return Colors.orange.shade700;
      case StockStatus.outOfStock:
        return Colors.red;
    }
  }

  /// Get icon data for status display
  IconData get icon {
    switch (this) {
      case StockStatus.inStock:
        return Icons.check_circle;
      case StockStatus.lowStock:
        return Icons.warning_amber;
      case StockStatus.critical:
        return Icons.error;
      case StockStatus.outOfStock:
        return Icons.block;
    }
  }

  /// Get short description for status
  String get description {
    switch (this) {
      case StockStatus.inStock:
        return 'Adequate stock available';
      case StockStatus.lowStock:
        return 'Stock below minimum level';
      case StockStatus.critical:
        return 'Critical stock level - restock urgently';
      case StockStatus.outOfStock:
        return 'Product is out of stock';
    }
  }

  /// Convert enum to string for database storage
  String toDBString() => toString().split('.').last;

  /// Create enum from database string
  static StockStatus fromDBString(String value) {
    return StockStatus.values.firstWhere(
      (status) => status.toDBString() == value,
      orElse: () => StockStatus.inStock,
    );
  }
}

/// Enum representing alert severity level
enum AlertLevel {
  low,
  critical,
  outOfStock,
}

/// Extension on [AlertLevel] for display and styling properties
extension AlertLevelExtension on AlertLevel {
  /// Get human-readable name for alert level
  String get displayName {
    switch (this) {
      case AlertLevel.low:
        return 'Low Stock';
      case AlertLevel.critical:
        return 'Critical Stock';
      case AlertLevel.outOfStock:
        return 'Out of Stock';
    }
  }

  /// Get color for UI display
  Color get color {
    switch (this) {
      case AlertLevel.low:
        return Colors.orange;
      case AlertLevel.critical:
        return Colors.orange.shade700;
      case AlertLevel.outOfStock:
        return Colors.red;
    }
  }

  /// Get priority level (higher = more urgent)
  int get priority {
    switch (this) {
      case AlertLevel.low:
        return 1;
      case AlertLevel.critical:
        return 2;
      case AlertLevel.outOfStock:
        return 3;
    }
  }

  /// Convert enum to string
  String toDBString() => toString().split('.').last;

  /// Create enum from database string
  static AlertLevel fromDBString(String value) {
    return AlertLevel.values.firstWhere(
      (level) => level.toDBString() == value,
      orElse: () => AlertLevel.low,
    );
  }
}

/// Enum representing the status of an alert
enum AlertStatusEnum {
  active,
  resolved,
  snoozed,
  dismissed,
}

/// Extension on [AlertStatusEnum] for database operations
extension AlertStatusExtensionDB on AlertStatusEnum {
  /// Convert enum to string for database
  String toDBString() => toString().split('.').last;

  /// Create enum from database string
  static AlertStatusEnum fromDBString(String value) {
    return AlertStatusEnum.values.firstWhere(
      (status) => status.toDBString() == value,
      orElse: () => AlertStatusEnum.active,
    );
  }

  /// Get human-readable display name
  String get displayName {
    switch (this) {
      case AlertStatusEnum.active:
        return 'Active';
      case AlertStatusEnum.resolved:
        return 'Resolved';
      case AlertStatusEnum.snoozed:
        return 'Snoozed';
      case AlertStatusEnum.dismissed:
        return 'Dismissed';
    }
  }
}
