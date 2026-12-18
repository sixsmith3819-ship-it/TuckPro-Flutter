import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../sales/providers/sale_provider.dart';

/// Sales Report Screen - Shows sales trends and revenue
class SalesReportScreen extends ConsumerWidget {
  const SalesReportScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allSalesAsync = ref.watch(allSalesProvider);
    final totalRevenueAsync = ref.watch(totalRevenueProvider);
    final todayStatsAsync = ref.watch(todaySalesStatsProvider);
    final salesCountAsync = ref.watch(salesCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sales Report'),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary cards
              Row(
                children: [
                  Expanded(
                    child: totalRevenueAsync.when(
                      data: (revenue) => _buildSummaryCard(
                        context,
                        'Total Revenue',
                        'USD ${revenue.toStringAsFixed(2)}',
                        AppColors.success,
                      ),
                      loading: () => _buildSummaryCard(
                        context,
                        'Total Revenue',
                        'USD ...',
                        AppColors.success,
                      ),
                      error: (_, __) => _buildSummaryCard(
                        context,
                        'Total Revenue',
                        'USD —',
                        AppColors.success,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: salesCountAsync.when(
                      data: (count) => _buildSummaryCard(
                        context,
                        'Total Sales',
                        count.toString(),
                        AppColors.info,
                      ),
                      loading: () => _buildSummaryCard(
                        context,
                        'Total Sales',
                        '...',
                        AppColors.info,
                      ),
                      error: (_, __) => _buildSummaryCard(
                        context,
                        'Total Sales',
                        '—',
                        AppColors.info,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: todayStatsAsync.when(
                      data: (stats) => _buildSummaryCard(
                        context,
                        'Today\'s Revenue',
                        'USD ${(stats['revenue'] as double? ?? 0.0).toStringAsFixed(2)}',
                        AppColors.warning,
                      ),
                      loading: () => _buildSummaryCard(
                        context,
                        'Today\'s Revenue',
                        'USD ...',
                        AppColors.warning,
                      ),
                      error: (_, __) => _buildSummaryCard(
                        context,
                        'Today\'s Revenue',
                        'USD —',
                        AppColors.warning,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: todayStatsAsync.when(
                      data: (stats) => _buildSummaryCard(
                        context,
                        'Today\'s Transactions',
                        (stats['count'] as int? ?? 0).toString(),
                        AppColors.primary,
                      ),
                      loading: () => _buildSummaryCard(
                        context,
                        'Today\'s Transactions',
                        '...',
                        AppColors.primary,
                      ),
                      error: (_, __) => _buildSummaryCard(
                        context,
                        'Today\'s Transactions',
                        '—',
                        AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Recent sales
              Text(
                'Recent Sales',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
              allSalesAsync.when(
                data: (sales) {
                  if (sales.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          'No sales yet',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: sales.take(20).map((sale) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.gray200,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Sale ID: ${sale.id.substring(0, 8)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${sale.createdAt.toString().split('.')[0]}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'USD ${sale.totalAmount.toStringAsFixed(2)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.success,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    sale.paymentMethod.displayName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.success,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, _) => Center(
                  child: Text('Failed to load sales: $error'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
