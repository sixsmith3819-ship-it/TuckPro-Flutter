import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/sale_reversal_model.dart';
import '../repositories/sale_repository.dart';

// ==============================================================================
// REVERSAL REPOSITORY ACCESS
// ==============================================================================

final reversalRepositoryProvider = FutureProvider<SaleRepository>((ref) async {
  await DatabaseService().database;
  return SaleRepository(DatabaseService());
});

// ==============================================================================
// REVERSAL READ PROVIDERS
// ==============================================================================

/// Get all reversals (paginated)
final allReversalsProvider = FutureProvider<List<SaleReversal>>((ref) async {
  final repo = await ref.watch(reversalRepositoryProvider.future);
  return repo.getAllReversals();
});

/// Get reversals count
final reversalCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(reversalRepositoryProvider.future);
  return repo.getReversalCount();
});

/// Get reversal for a specific sale
final reversalBySaleIdProvider =
    FutureProvider.family<SaleReversal?, String>((ref, saleId) async {
  final repo = await ref.watch(reversalRepositoryProvider.future);
  return repo.getReversalBySaleId(saleId);
});

/// Check if a sale is reversed
final isSaleReversedProvider = FutureProvider.family<bool, String>((ref, saleId) async {
  final repo = await ref.watch(reversalRepositoryProvider.future);
  return repo.isSaleReversed(saleId);
});

// ==============================================================================
// INVALIDATION HELPERS
// ==============================================================================

extension ReversalRefresh on WidgetRef {
  /// Refresh reversal data after a reversal operation
  void refreshReversals() {
    invalidate(allReversalsProvider);
    invalidate(reversalCountProvider);
  }

  /// Refresh all sales-related data after reversal
  void refreshAfterReversal() {
    invalidate(allReversalsProvider);
    invalidate(reversalCountProvider);
  }
}
