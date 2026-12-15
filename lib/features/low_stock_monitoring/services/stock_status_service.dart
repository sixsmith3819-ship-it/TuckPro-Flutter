import 'package:tuckpro_app/features/products/models/product_model.dart';
import '../models/stock_status_model.dart';

/// Service for calculating stock status and alerts
class StockStatusService {
  /// Critical threshold percentage (50% of minimum stock)
  static const double criticalThreshold = 0.5;

  /// Calculate stock status for a product
  StockStatus calculateStatus(Product product) {
    if (product.quantity == 0) {
      return StockStatus.outOfStock;
    }

    final criticalQty = product.minStockLevel * criticalThreshold;
    if (product.quantity < criticalQty) {
      return StockStatus.critical;
    }

    if (product.quantity <= product.minStockLevel) {
      return StockStatus.lowStock;
    }

    return StockStatus.inStock;
  }

  /// Calculate alert level for a product (or null if no alert needed)
  AlertLevel? calculateAlertLevel(Product product) {
    final status = calculateStatus(product);

    switch (status) {
      case StockStatus.outOfStock:
        return AlertLevel.outOfStock;
      case StockStatus.critical:
        return AlertLevel.critical;
      case StockStatus.lowStock:
        return AlertLevel.low;
      case StockStatus.inStock:
        return null; // No alert needed
    }
  }

  /// Calculate stock health as a percentage
  /// Returns 0-100+ where 100% is at minimum stock level
  double calculateHealthPercentage(Product product) {
    if (product.minStockLevel == 0) return 0.0;
    final percentage = (product.quantity / product.minStockLevel * 100).toDouble();
    return percentage.clamp(0.0, 200.0); // Cap at 200% for UI purposes
  }

  /// Check if product needs an alert
  bool needsAlert(Product product) {
    return calculateAlertLevel(product) != null;
  }

  /// Check if product is out of stock
  bool isOutOfStock(Product product) {
    return product.quantity == 0;
  }

  /// Check if product is at critical level
  bool isCritical(Product product) {
    final criticalQty = product.minStockLevel * criticalThreshold;
    return product.quantity > 0 && product.quantity < criticalQty;
  }

  /// Check if product is at low stock level
  bool isLowStock(Product product) {
    return product.quantity > 0 &&
        product.quantity <= product.minStockLevel &&
        product.quantity >= (product.minStockLevel * criticalThreshold);
  }

  /// Filter products by stock status
  List<Product> filterByStatus(List<Product> products, StockStatus status) {
    return products.where((p) => calculateStatus(p) == status).toList();
  }

  /// Group products by stock status
  Map<StockStatus, List<Product>> groupByStatus(List<Product> products) {
    final grouped = <StockStatus, List<Product>>{};

    for (final status in StockStatus.values) {
      grouped[status] = filterByStatus(products, status);
    }

    return grouped;
  }

  /// Get estimated days until stockout based on average daily sales
  /// Returns null if unable to calculate
  int? estimateDaysUntilStockout(Product product, double avgDailySales) {
    if (avgDailySales <= 0 || product.quantity == 0) {
      return null;
    }

    final daysRemaining = product.quantity / avgDailySales;
    return daysRemaining.toInt();
  }

  /// Get list of products sorted by urgency (critical first)
  List<Product> sortByUrgency(List<Product> products) {
    final sorted = List<Product>.from(products);
    sorted.sort((a, b) {
      // Compare by status priority (more urgent first)
      final statusA = calculateStatus(a);
      final statusB = calculateStatus(b);

      // Define priority order
      const priority = {
        StockStatus.outOfStock: 0,
        StockStatus.critical: 1,
        StockStatus.lowStock: 2,
        StockStatus.inStock: 3,
      };

      final priorityA = priority[statusA] ?? 99;
      final priorityB = priority[statusB] ?? 99;

      if (priorityA != priorityB) {
        return priorityA.compareTo(priorityB);
      }

      // If same status, sort by health percentage (lower first)
      final healthA = calculateHealthPercentage(a);
      final healthB = calculateHealthPercentage(b);
      return healthA.compareTo(healthB);
    });

    return sorted;
  }

  /// Get the top N products by urgency
  List<Product> getTopByUrgency(List<Product> products, int limit) {
    final sorted = sortByUrgency(products);
    return sorted.take(limit).toList();
  }
}
