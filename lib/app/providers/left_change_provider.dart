import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_service.dart';
import '../../features/sales/models/left_change_model.dart';
import '../../features/sales/repositories/left_change_repository.dart';

/// Provider for LeftChangeRepository
final leftChangeRepositoryProvider = FutureProvider((ref) async {
  final db = await DatabaseService().database;
  return LeftChangeRepository(db);
});

/// Get all pending left changes
final pendingLeftChangesProvider = FutureProvider<List<LeftChange>>((ref) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getPendingChanges();
});

/// Get all settled left changes (includes completed)
final settledLeftChangesProvider = FutureProvider<List<LeftChange>>((ref) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getSettledChanges();
});

/// Get all left changes
final allLeftChangesProvider = FutureProvider<List<LeftChange>>((ref) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getAllChanges();
});

/// Get today's left changes
final todayLeftChangesProvider = FutureProvider<List<LeftChange>>((ref) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getTodayChanges();
});

/// Get total pending change amount
final totalPendingChangeAmountProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getTotalPendingAmount();
});

/// Get today's total change amount
final todayTotalChangeAmountProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getTodayTotalAmount();
});

/// Get pending changes count
final pendingChangesCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getPendingCount();
});

/// Left change by date range provider (family)
final leftChangesByDateRangeProvider =
    FutureProvider.family<List<LeftChange>, (DateTime, DateTime)>(
  (ref, dates) async {
    final repo = await ref.watch(leftChangeRepositoryProvider.future);
    return repo.getChangesByDateRange(
      startDate: dates.$1,
      endDate: dates.$2,
    );
  },
);

/// Left change by ID provider (family)
final leftChangeByIdProvider =
    FutureProvider.family<LeftChange?, String>((ref, id) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getById(id);
});

/// Left change by sale ID provider (family)
final leftChangeBySaleIdProvider =
    FutureProvider.family<LeftChange?, String>((ref, saleId) async {
  final repo = await ref.watch(leftChangeRepositoryProvider.future);
  return repo.getBySaleId(saleId);
});
