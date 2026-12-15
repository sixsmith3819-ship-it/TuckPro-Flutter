import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/stock_movement_model.dart';
import '../repositories/inventory_repository.dart';

// ==============================================================================
// REPOSITORY PROVIDER
// ==============================================================================

/// Inventory repository provider
final inventoryRepositoryProvider =
    FutureProvider<InventoryRepository>((ref) async {
  final db = await DatabaseService().database;
  return InventoryRepository(db);
});

// ==============================================================================
// STOCK LEVEL PROVIDERS
// ==============================================================================

/// Get current stock level for a specific product
final productStockLevelProvider =
    FutureProvider.family<double, String>((ref, productId) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getProductQuantity(productId);
});

/// Get available stock for a specific product
final availableStockProvider =
    FutureProvider.family<double, String>((ref, productId) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getAvailableStock(productId);
});

// ==============================================================================
// STOCK MOVEMENT HISTORY PROVIDERS
// ==============================================================================

/// Get stock movement history for a product
final productHistoryProvider =
    FutureProvider.family<List<StockMovement>, String>((ref, productId) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getProductHistory(productId, limit: 100);
});

/// Get latest stock movements (all products)
final latestMovementsProvider = FutureProvider<List<StockMovement>>((ref) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getLatestMovements(limit: 50);
});

// ==============================================================================
// DATE RANGE FILTERING
// ==============================================================================

/// Date range state for filtering movements
final dateRangeProvider = StateProvider<({DateTime start, DateTime end})?>((ref) {
  final now = DateTime.now();
  return (
    start: now.subtract(const Duration(days: 30)),
    end: now,
  );
});

/// Get movements by date range
final movementsByDateRangeProvider =
    FutureProvider<List<StockMovement>>((ref) async {
  final dateRange = ref.watch(dateRangeProvider);
  if (dateRange == null) {
    return [];
  }

  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getMovementsByDateRange(
    dateRange.start,
    dateRange.end,
    limit: 100,
  );
});

// ==============================================================================
// REASON FILTERING
// ==============================================================================

/// Selected stock movement reason
final selectedReasonProvider =
    StateProvider<StockMovementReason?>((ref) => null);

/// Get movements by reason
final movementsByReasonProvider =
    FutureProvider<List<StockMovement>>((ref) async {
  final reason = ref.watch(selectedReasonProvider);
  if (reason == null) {
    return [];
  }

  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getMovementsByReason(reason, limit: 100);
});

// ==============================================================================
// STATISTICS PROVIDERS
// ==============================================================================

/// Get movement statistics
final movementStatsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getMovementStats();
});

/// Get movement value by reason
final movementValueByReasonProvider =
    FutureProvider.family<double, StockMovementReason>((ref, reason) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.getTotalMovementValueByReason(reason);
});

// ==============================================================================
// INVENTORY VALIDATION
// ==============================================================================

/// Validate inventory (check for issues)
final inventoryValidationProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = await ref.watch(inventoryRepositoryProvider.future);
  return repo.validateInventory();
});

// ==============================================================================
// INVALIDATION HELPERS
// ==============================================================================

/// Helper to refresh inventory data
extension InventoryRefresh on WidgetRef {
  Future<void> refreshStockLevel(String productId) async {
    invalidate(productStockLevelProvider(productId));
    invalidate(availableStockProvider(productId));
  }

  Future<void> refreshProductHistory(String productId) async {
    invalidate(productHistoryProvider(productId));
  }

  Future<void> refreshAllInventory() async {
    invalidate(latestMovementsProvider);
    invalidate(movementStatsProvider);
    invalidate(inventoryValidationProvider);
    invalidate(movementsByDateRangeProvider);
    invalidate(movementsByReasonProvider);
  }

  Future<void> refreshMovements() async {
    invalidate(latestMovementsProvider);
    invalidate(movementsByDateRangeProvider);
    invalidate(movementsByReasonProvider);
    invalidate(movementStatsProvider);
  }
}
