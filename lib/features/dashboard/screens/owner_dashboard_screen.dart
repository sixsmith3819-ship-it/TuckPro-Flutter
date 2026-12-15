import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../models/dashboard_stats.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/app_shell.dart';

/// Owner Dashboard Screen
/// Shows business analytics, key metrics, and management options
class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final selectedPeriod = ref.watch(timePeriodProvider);
    final statsAsync = ref.watch(selectedStatsProvider);
    final quickStatsAsync = ref.watch(quickStatsProvider);
    final lowStockAsync = ref.watch(lowStockProductsProvider);

    return AppShell(
      selectedIndex: 0,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome section
              _buildWelcomeSection(context),
              const SizedBox(height: 24),

              // Time period selector
              _buildTimePeriodSelector(context, selectedPeriod),
              const SizedBox(height: 20),

              // Quick stats
              quickStatsAsync.when(
                data: (quickStats) => _buildQuickStats(context, quickStats),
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
              const SizedBox(height: 24),

              // Main metrics
              statsAsync.when(
                data: (stats) => _buildMainMetrics(context, stats),
                loading: () => const SizedBox(
                  height: 200,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
                error: (error, stack) => Center(
                  child: Text('Error loading metrics: $error'),
                ),
              ),
              const SizedBox(height: 24),

              // Low stock products
              lowStockAsync.when(
                data: (products) => _buildLowStockSection(context, products),
                loading: () => const ListCard(
                  title: 'Low Stock Products',
                  items: [],
                  isLoading: true,
                ),
                error: (error, stack) => ListCard(
                  title: 'Low Stock Products',
                  items: [
                    Center(
                      child: Text('Error: $error'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Action buttons
              _buildActionButtons(context),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  /// Welcome section
  Widget _buildWelcomeSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business Overview',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Monitor your business metrics at a glance',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }

  /// Time period selector
  Widget _buildTimePeriodSelector(BuildContext context, TimePeriod selected) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TimePeriod.values.map((period) {
          final isSelected = period == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(
                period.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: isSelected
                          ? AppColors.white
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  ref.read(timePeriodProvider.notifier).state = period;
                }
              },
              backgroundColor: AppColors.gray100,
              selectedColor: AppColors.primary,
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.gray300,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Quick stats header
  Widget _buildQuickStats(BuildContext context, Map<String, dynamic> stats) {
    final totalProducts = stats['total_products'] as int? ?? 0;
    final activeEmployees = stats['active_employees'] as int? ?? 0;

    return Row(
      children: [
        Expanded(
          child: SummaryCard(
            title: 'Total Products',
            value: totalProducts.toString(),
            icon: Icons.shopping_bag,
            iconColor: AppColors.primary,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Products - Coming Soon'),
                  backgroundColor: AppColors.info,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SummaryCard(
            title: 'Active Employees',
            value: activeEmployees.toString(),
            icon: Icons.people,
            iconColor: AppColors.success,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Employees - Coming Soon'),
                  backgroundColor: AppColors.info,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Main metrics cards
  Widget _buildMainMetrics(BuildContext context, DashboardStats stats) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: MetricCard(
                label: 'Total Revenue',
                value: stats.totalRevenue.toStringAsFixed(2),
                unit: 'ZWL',
                icon: Icons.trending_up,
                color: AppColors.success,
                description: 'Sales this period',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                label: 'Total Expenses',
                value: stats.totalExpenses.toStringAsFixed(2),
                unit: 'ZWL',
                icon: Icons.trending_down,
                color: AppColors.error,
                description: 'Expenses this period',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                label: 'Net Profit',
                value: stats.netProfit.toStringAsFixed(2),
                unit: 'ZWL',
                icon: Icons.attach_money,
                color: stats.netProfit >= 0 ? AppColors.success : AppColors.error,
                description: 'Profit margin: ${stats.profitMargin.toStringAsFixed(1)}%',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                label: 'Transactions',
                value: stats.transactionCount.toString(),
                icon: Icons.receipt_long,
                color: AppColors.primary,
                description: 'Avg: ZWL${stats.averageTransactionValue.toStringAsFixed(2)}',
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Low stock products section
  Widget _buildLowStockSection(
      BuildContext context, List<Map<String, dynamic>> products) {
    final items = products
        .map(
          (product) => Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppColors.gray200,
                  width: 1,
                ),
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
                        product['name']?.toString() ?? 'Product',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Stock: ${product['quantity']?.toString() ?? "0"}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Low Stock',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ),
        )
        .toList();

    return ListCard(
      title: 'Low Stock Products',
      items: items.isNotEmpty
          ? items
          : [
              Center(
                child: Text(
                  'All products well stocked',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
            ],
      onViewAll: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Inventory - Coming Soon'),
            backgroundColor: AppColors.info,
          ),
        );
      },
    );
  }

  /// Action buttons section
  Widget _buildActionButtons(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Add Product - Coming Soon'),
                      backgroundColor: AppColors.info,
                    ),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Add Employee - Coming Soon'),
                      backgroundColor: AppColors.info,
                    ),
                  );
                },
                icon: const Icon(Icons.person_add),
                label: const Text('Add Employee'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Reports - Coming Soon'),
                      backgroundColor: AppColors.info,
                    ),
                  );
                },
                icon: const Icon(Icons.assessment),
                label: const Text('View Reports'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Settings - Coming Soon'),
                      backgroundColor: AppColors.info,
                    ),
                  );
                },
                icon: const Icon(Icons.settings),
                label: const Text('Settings'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
