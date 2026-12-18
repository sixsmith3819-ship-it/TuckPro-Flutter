import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tuckpro_app/features/products/providers/product_provider.dart';
import '../models/stock_status_model.dart';
import '../services/stock_status_service.dart';

/// Provider for StockStatusService
final stockStatusServiceProvider = Provider<StockStatusService>((ref) {
  return StockStatusService();
});

/// Get stock status for a specific product
final productStockStatusProvider = FutureProvider.family<StockStatus, String>(
    (ref, productId) async {
  final service = ref.watch(stockStatusServiceProvider);
  final product = await ref.watch(singleProductProvider(productId).future);

  if (product == null) {
    return StockStatus.inStock;
  }

  return service.calculateStatus(product);
});

/// Get alert level for a specific product
final productAlertLevelProvider =
    FutureProvider.family<AlertLevel?, String>((ref, productId) async {
  final service = ref.watch(stockStatusServiceProvider);
  final product = await ref.watch(singleProductProvider(productId).future);

  if (product == null) {
    return null;
  }

  return service.calculateAlertLevel(product);
});

/// Get stock health percentage for a product
final productStockHealthProvider =
    FutureProvider.family<double, String>((ref, productId) async {
  final service = ref.watch(stockStatusServiceProvider);
  final product = await ref.watch(singleProductProvider(productId).future);

  if (product == null) {
    return 0.0;
  }

  return service.calculateHealthPercentage(product);
});

/// Get all products with their stock status
final allProductsStockStatusProvider =
    FutureProvider<List<(String, StockStatus)>>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  final result = <(String, StockStatus)>[];
  for (final product in products) {
    final status = service.calculateStatus(product);
    result.add((product.id, status));
  }

  return result;
});

/// Get all products by specific stock status
final productsByStatusProvider =
    FutureProvider.family<List<String>, StockStatus>((ref, status) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  final filtered = service.filterByStatus(products, status);
  return filtered.map((p) => p.id).toList();
});

/// Get products grouped by stock status
final productsGroupedByStatusProvider =
    FutureProvider<Map<String, List<String>>>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  final grouped = service.groupByStatus(products);
  final result = <String, List<String>>{};

  for (final entry in grouped.entries) {
    result[entry.key.displayName] = entry.value.map((p) => p.id).toList();
  }

  return result;
});

/// Get products that need alerts (sorted by urgency)
final productsNeedingAlertsProvider =
    FutureProvider<List<String>>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  final needingAlerts =
      products.where((p) => service.needsAlert(p)).toList();
  final sorted = service.sortByUrgency(needingAlerts);

  return sorted.map((p) => p.id).toList();
});

/// Get top N products by urgency
final topUrgentProductsProvider =
    FutureProvider.family<List<String>, int>((ref, limit) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  final needingAlerts =
      products.where((p) => service.needsAlert(p)).toList();
  final topProducts = service.getTopByUrgency(needingAlerts, limit);

  return topProducts.map((p) => p.id).toList();
});

/// Count products by stock status
final stockStatusCountProvider =
    FutureProvider<Map<String, int>>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  final grouped = service.groupByStatus(products);
  final result = <String, int>{};

  for (final entry in grouped.entries) {
    result[entry.key.displayName] = entry.value.length;
  }

  return result;
});

/// Count products needing alerts
final alertNeededCountProvider = FutureProvider<int>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  return products.where((p) => service.needsAlert(p)).length;
});

/// Count out of stock products
final outOfStockProductCountProvider = FutureProvider<int>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  return products.where((p) => service.isOutOfStock(p)).length;
});

/// Count critical stock products
final criticalStockProductCountProvider = FutureProvider<int>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  return products.where((p) => service.isCritical(p)).length;
});

/// Count low stock products
final lowStockProductCountProvider = FutureProvider<int>((ref) async {
  final service = ref.watch(stockStatusServiceProvider);
  final products = await ref.watch(allProductsProvider.future);

  return products.where((p) => service.isLowStock(p)).length;
});
