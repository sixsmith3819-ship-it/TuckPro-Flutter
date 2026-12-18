import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tuckpro_app/features/products/providers/product_provider.dart';
import '../constants/low_stock_constants.dart';
import '../models/stock_status_model.dart';
import '../providers/dashboard_summary_provider.dart';
import 'alert_stats_card.dart';
import 'empty_state_widget.dart';

/// Dashboard widget to display low stock monitoring summary
class LowStockSummaryWidget extends ConsumerWidget {
  final VoidCallback? onViewAllTap;
  final VoidCallback? onCriticalTap;

  const LowStockSummaryWidget({
    Key? key,
    this.onViewAllTap,
    this.onCriticalTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsyncValue = ref.watch(dashboardAlertSummaryProvider);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: summaryAsyncValue.when(
          data: (summary) {
            // Show empty state if no alerts
            if (summary.totalActiveAlerts == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Stock Alerts',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 24,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  EmptyStateWidget(
                    title: 'All Good!',
                    message: 'No low stock alerts - your inventory is healthy.',
                    icon: Icons.thumb_up,
                  ),
                ],
              );
            }

            // Show summary with stats
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with title and badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Stock Alerts',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: summary.priorityLevel >= 3
                            ? Colors.red.withAlpha(25)
                            : summary.priorityLevel >= 2
                                ? Colors.orange.shade100
                                : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${summary.totalActiveAlerts} active',
                        style:
                            Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: summary.priorityLevel >= 3
                                      ? Colors.red
                                      : summary.priorityLevel >= 2
                                          ? Colors.orange.shade700
                                          : Colors.orange,
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Stats grid (compact version)
                AlertStatsGrid(
                  totalAlerts: summary.totalActiveAlerts,
                  criticalCount: summary.criticalCount,
                  lowStockCount: summary.lowStockCount,
                  outOfStockCount: summary.outOfStockCount,
                  onCriticalTap: onCriticalTap,
                  onOutOfStockTap: onCriticalTap,
                ),
                const SizedBox(height: 12),

                // Top critical products
                if (summary.topCriticalProductIds.isNotEmpty) ...[
                  Text(
                    'Most Urgent Items',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  _TopProductsList(
                    productIds:
                        summary.topCriticalProductIds.take(3).toList(),
                  ),
                  const SizedBox(height: 12),
                ],

                // View all button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onViewAllTap,
                    icon: const Icon(Icons.visibility),
                    label: const Text('View All Alerts'),
                  ),
                ),

                // Alert banner if critical
                if (summary.hasCriticalAlerts || summary.hasOutOfStockItems) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: summary.hasOutOfStockItems
                          ? Colors.red.shade50
                          : Colors.orange.shade50,
                      border: Border.all(
                        color: summary.hasOutOfStockItems
                            ? Colors.red.shade300
                            : Colors.orange.shade300,
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          summary.hasOutOfStockItems
                              ? Icons.error
                              : Icons.warning,
                          color: summary.hasOutOfStockItems
                              ? Colors.red
                              : Colors.orange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            summary.hasOutOfStockItems
                                ? '${summary.outOfStockCount} items are out of stock'
                                : '${summary.criticalCount} items at critical stock level',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: summary.hasOutOfStockItems
                                          ? Colors.red.shade700
                                          : Colors.orange.shade700,
                                      fontWeight: FontWeight.w500,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Loading alerts...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                  ),
                ],
              ),
            ),
          ),
          error: (error, stack) => EmptyStateWidget(
            title: 'Error',
            message: 'Failed to load stock alerts',
            icon: Icons.error_outline,
          ),
        ),
      ),
    );
  }
}

/// Helper widget to display top critical products
class _TopProductsList extends ConsumerWidget {
  final List<String> productIds;

  const _TopProductsList({
    Key? key,
    required this.productIds,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: productIds.map((productId) {
        final productAsyncValue = ref.watch(singleProductProvider(productId));

        return productAsyncValue.when(
          data: (product) {
            if (product == null) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.grey.shade200,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Qty: ${product.quantity}/${product.minStockLevel}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.warning_amber,
                      color: Colors.orange.shade700,
                      size: 18,
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          error: (_, __) => const SizedBox.shrink(),
        );
      }).toList(),
    );
  }
}
