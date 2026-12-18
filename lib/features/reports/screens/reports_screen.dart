import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../features/products/providers/product_provider.dart';
import 'inventory_report_screen.dart';
import 'sales_report_screen.dart';
import 'employee_performance_report_screen.dart';
import 'expense_report_screen.dart';

/// Reports Screen
/// Shows various business reports and analytics
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productCountAsync = ref.watch(productCountProvider);
    final lowStockAsync = ref.watch(lowStockProductsProvider);
    final outOfStockAsync = ref.watch(outOfStockProductsProvider);
    final totalInventoryValueAsync = ref.watch(totalInventoryValueProvider);
    final totalInventoryCostAsync = ref.watch(totalInventoryCostProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Reports & Analytics',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Inventory Summary
              _buildSectionTitle(context, 'Inventory Summary'),
              const SizedBox(height: 12),
              _buildReportCard(
                context,
                'Total Products',
                productCountAsync.whenData((count) => count.toString()),
                Icons.shopping_bag,
                AppColors.primary,
              ),
              const SizedBox(height: 12),
              _buildReportCard(
                context,
                'Low Stock Products',
                lowStockAsync.whenData((products) => products.length.toString()),
                Icons.warning,
                AppColors.warning,
              ),
              const SizedBox(height: 12),
              _buildReportCard(
                context,
                'Out of Stock',
                outOfStockAsync.whenData((products) => products.length.toString()),
                Icons.error,
                AppColors.error,
              ),
              const SizedBox(height: 24),

              // Financial Summary
              _buildSectionTitle(context, 'Financial Summary'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildFinancialCard(
                      context,
                      'Total Inventory Value',
                      totalInventoryValueAsync.whenData(
                        (value) => 'USD ${value.toStringAsFixed(2)}',
                      ),
                      AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildFinancialCard(
                      context,
                      'Total Inventory Cost',
                      totalInventoryCostAsync.whenData(
                        (value) => 'USD ${value.toStringAsFixed(2)}',
                      ),
                      AppColors.info,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Report Options
              _buildSectionTitle(context, 'Detailed Reports'),
              const SizedBox(height: 12),
              _buildReportOption(
                context,
                Icons.assessment,
                'Inventory Report',
                'View detailed inventory status',
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const InventoryReportScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildReportOption(
                context,
                Icons.trending_up,
                'Sales Report',
                'Analyze sales trends and revenue',
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SalesReportScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildReportOption(
                context,
                Icons.trending_down,
                'Expense Report',
                'Track business expenses',
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ExpenseReportScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildReportOption(
                context,
                Icons.people,
                'Employee Performance',
                'Monitor employee activity',
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const EmployeePerformanceReportScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
    );
  }

  Widget _buildReportCard(
    BuildContext context,
    String title,
    AsyncValue<String> valueAsync,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 4),
                valueAsync.when(
                  data: (value) => Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                  ),
                  loading: () => Text(
                    'Loading...',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  error: (_, __) => Text(
                    'Error',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.error,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialCard(
    BuildContext context,
    String title,
    AsyncValue<String> valueAsync,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          valueAsync.when(
            data: (value) => Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
            loading: () => Text(
              'Loading...',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            error: (_, __) => Text(
              'Error',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportOption(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.gray50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.gray200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
