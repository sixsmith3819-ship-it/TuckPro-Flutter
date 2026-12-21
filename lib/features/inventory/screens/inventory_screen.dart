import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../features/dashboard/widgets/app_shell.dart';
import '../models/stock_movement_model.dart';
import '../providers/inventory_provider.dart';
import 'stock_adjustment_screen.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../low_stock_monitoring/screens/low_stock_screen.dart';

/// Inventory management screen
class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  @override
  Widget build(BuildContext context) {
    final latestMovementsAsync = ref.watch(latestMovementsProvider);
    final statsAsync = ref.watch(movementStatsProvider);
    final validationAsync = ref.watch(inventoryValidationProvider);
    final currentUser = ref.watch(currentUserProvider);
    final isOwner = currentUser?.isOwner ?? false;

    return AppShell(
      selectedIndex: 2,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Inventory',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage stock levels and history',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                  // Only show Adjust Stock button for owner
                  if (isOwner)
                    ElevatedButton.icon(
                      onPressed: () => _showAdjustmentMenu(context),
                      icon: const Icon(Icons.edit),
                      label: const Text('Adjust Stock'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warning,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),

              // Quick Stats
              statsAsync.when(
                data: (stats) => _buildStatsRow(context, stats),
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (error, stack) => SizedBox(
                  height: 80,
                  child: Center(
                    child: Text('Error loading stats: $error'),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Validation Issues
              validationAsync.when(
                data: (issues) => _buildValidationSection(context, issues),
                loading: () => const SizedBox.shrink(),
                error: (error, stack) => SizedBox.shrink(),
              ),
              const SizedBox(height: 20),

              // Latest Movements
              Text(
                'Latest Stock Movements',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 12),
              latestMovementsAsync.when(
                data: (movements) =>
                    _buildMovementsList(context, movements),
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (error, stack) => Center(
                  child: Text('Error: $error'),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, Map<String, dynamic> stats) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: stats.entries.take(3).map((entry) {
          final reason = entry.key;
          final count = entry.value['count'] as int;
          final quantity = entry.value['total_quantity'] as double;

          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Container(
              width: 180,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reason,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$count moves',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${quantity.toStringAsFixed(1)} units',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildValidationSection(
    BuildContext context,
    List<Map<String, dynamic>> issues,
  ) {
    final problemProducts = issues.where((p) {
      final quantity = (p['quantity'] as num).toDouble();
      final minStock = (p['min_stock_level'] as num).toDouble();
      return quantity <= minStock;
    }).toList();

    if (problemProducts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.success.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Stock Levels Normal',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  '${issues.length} products tracked',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning, color: AppColors.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${problemProducts.length} Product${problemProducts.length != 1 ? 's' : ''} Low Stock',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  'Need attention and reordering',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const LowStockScreen(),
                ),
              );
            },
            child: const Text('View'),
          ),
        ],
      ),
    );
  }

  Widget _buildMovementsList(
    BuildContext context,
    List<StockMovement> movements,
  ) {
    if (movements.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              Icon(
                Icons.history,
                size: 64,
                color: AppColors.gray400,
              ),
              const SizedBox(height: 16),
              Text(
                'No stock movements',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: movements.length,
      itemBuilder: (context, index) {
        final movement = movements[index];
        return _buildMovementTile(context, movement);
      },
    );
  }

  Widget _buildMovementTile(BuildContext context, StockMovement movement) {
    final isIncrease = movement.quantityChange > 0;
    final changeColor = isIncrease ? AppColors.success : AppColors.error;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: changeColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            isIncrease ? Icons.arrow_upward : Icons.arrow_downward,
            color: changeColor,
            size: 20,
          ),
        ),
        title: Text(
          movement.reason.displayName,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        subtitle: Text(
          movement.formattedDate,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              movement.formattedChange,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: changeColor,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Text(
              '${movement.newQuantity.toStringAsFixed(1)} total',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
        onTap: () {
          // Show details
          _showMovementDetails(context, movement);
        },
      ),
    );
  }

  void _showAdjustmentMenu(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stock Adjustment'),
        content: const Text('What would you like to do?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const StockAdjustmentScreen(),
                ),
              ).then((_) {
                // Refresh after adjustment
                ref.invalidate(latestMovementsProvider);
                ref.invalidate(movementStatsProvider);
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: const Text('Adjust Stock'),
          ),
        ],
      ),
    );
  }

  void _showMovementDetails(BuildContext context, StockMovement movement) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stock Movement Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('Reason', movement.reason.displayName),
              _detailRow('Previous Qty', movement.previousQuantity.toString()),
              _detailRow('New Qty', movement.newQuantity.toString()),
              _detailRow('Change', movement.formattedChange),
              _detailRow('Date', movement.formattedDate),
              if (movement.notes != null)
                _detailRow('Notes', movement.notes!),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
