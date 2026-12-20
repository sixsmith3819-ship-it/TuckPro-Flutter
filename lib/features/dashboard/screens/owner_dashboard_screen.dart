import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../features/products/providers/product_provider.dart';
import '../../../features/authentication/providers/auth_provider.dart';
import '../../../features/sales/providers/sale_provider.dart';
import '../../../features/low_stock_monitoring/providers/low_stock_alert_provider.dart';
import '../../../features/products/screens/products_list_screen.dart';
import '../../../features/products/screens/product_form_screen.dart';
import '../../../features/products/screens/categories_list_screen.dart';
import '../../authentication/screens/account_management_screen.dart';
import '../../../features/reports/screens/reports_screen.dart';
import '../../../features/settings/screens/settings_screen.dart';
import '../../../features/sales/screens/sales_history_screen.dart';
import '../../../features/suppliers/screens/suppliers_list_screen.dart';
import '../../../features/expenses/screens/expense_list_screen.dart';
import '../widgets/app_shell.dart';

/// Owner Dashboard Screen - Modern 2026 Design
/// Shows business analytics, key metrics, and management options
class OwnerDashboardScreen extends ConsumerWidget {
  const OwnerDashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sync low stock alerts whenever products change
    ref.watch(lowStockAlertSyncProvider);

    // Watch providers for real-time data
    final productCountAsync = ref.watch(productCountProvider);
    final employeesAsync = ref.watch(allEmployeesProvider);
    final totalInventoryValueAsync = ref.watch(totalInventoryValueProvider);
    final todaySalesAsync = ref.watch(todaySalesStatsProvider);

    return AppShell(
      selectedIndex: 0,
      child: SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.background,
                AppColors.primary.withValues(alpha: 0.03),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with refresh button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: _buildHeaderSection(context),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: 'Refresh statistics',
                      onPressed: () {
                        ref.invalidate(productCountProvider);
                        ref.invalidate(allEmployeesProvider);
                        ref.invalidate(totalInventoryValueProvider);
                        ref.invalidate(todaySalesStatsProvider);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Key metrics with modern cards
                _buildMetricsGrid(
                  context,
                  productCountAsync,
                  employeesAsync,
                  totalInventoryValueAsync,
                  todaySalesAsync,
                ),
                const SizedBox(height: 32),

                // Quick Actions Section
                _buildQuickActionsSection(context),
                const SizedBox(height: 32),

                // Management Menu with modern cards
                _buildManagementSection(context),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dashboard',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Real-time business insights',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.trending_up_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricsGrid(
    BuildContext context,
    AsyncValue<int> productCount,
    AsyncValue<List> employees,
    AsyncValue<double> inventoryValue,
    AsyncValue<Map<String, dynamic>> todaySales,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Business Metrics',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 16),
        // First row - 2 columns
        Row(
          children: [
            Expanded(
              child: productCount.when(
                data: (count) => _buildModernMetricCard(
                  context,
                  'Total Products',
                  count.toString(),
                  Icons.shopping_bag_rounded,
                  AppColors.primary,
                ),
                loading: () => _buildModernMetricCard(
                  context,
                  'Total Products',
                  '...',
                  Icons.shopping_bag_rounded,
                  AppColors.primary,
                ),
                error: (_, __) => _buildModernMetricCard(
                  context,
                  'Total Products',
                  '—',
                  Icons.shopping_bag_rounded,
                  AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: employees.when(
                data: (empList) => _buildModernMetricCard(
                  context,
                  'Active Employees',
                  empList.length.toString(),
                  Icons.people_rounded,
                  AppColors.success,
                ),
                loading: () => _buildModernMetricCard(
                  context,
                  'Active Employees',
                  '...',
                  Icons.people_rounded,
                  AppColors.success,
                ),
                error: (_, __) => _buildModernMetricCard(
                  context,
                  'Active Employees',
                  '—',
                  Icons.people_rounded,
                  AppColors.success,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Second row - 2 columns
        Row(
          children: [
            Expanded(
              child: todaySales.when(
                data: (stats) => _buildModernMetricCard(
                  context,
                  'Today\'s Revenue',
                  'USD ${(stats['revenue'] as double? ?? 0.0).toStringAsFixed(2)}',
                  Icons.trending_up_rounded,
                  AppColors.info,
                ),
                loading: () => _buildModernMetricCard(
                  context,
                  'Today\'s Revenue',
                  'USD ...',
                  Icons.trending_up_rounded,
                  AppColors.info,
                ),
                error: (_, __) => _buildModernMetricCard(
                  context,
                  'Today\'s Revenue',
                  'USD —',
                  Icons.trending_up_rounded,
                  AppColors.info,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: inventoryValue.when(
                data: (value) => _buildModernMetricCard(
                  context,
                  'Inventory Value',
                  'USD ${value.toStringAsFixed(0)}',
                  Icons.attach_money_rounded,
                  AppColors.warning,
                ),
                loading: () => _buildModernMetricCard(
                  context,
                  'Inventory Value',
                  'USD ...',
                  Icons.attach_money_rounded,
                  AppColors.warning,
                ),
                error: (_, __) => _buildModernMetricCard(
                  context,
                  'Inventory Value',
                  'USD —',
                  Icons.attach_money_rounded,
                  AppColors.warning,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Third row - Gross Profit and Net Profit
        Row(
          children: [
            Expanded(
              child: todaySales.when(
                data: (stats) => _buildModernMetricCard(
                  context,
                  'Gross Profit Today',
                  'USD ${(stats['grossProfit'] as double? ?? 0.0).toStringAsFixed(2)}',
                  Icons.trending_up_rounded,
                  AppColors.success,
                ),
                loading: () => _buildModernMetricCard(
                  context,
                  'Gross Profit Today',
                  'USD ...',
                  Icons.trending_up_rounded,
                  AppColors.success,
                ),
                error: (_, __) => _buildModernMetricCard(
                  context,
                  'Gross Profit Today',
                  'USD —',
                  Icons.trending_up_rounded,
                  AppColors.success,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: todaySales.when(
                data: (stats) {
                  final netProfit = (stats['netProfit'] as double? ?? 0.0);
                  final netProfitColor = netProfit >= 0 ? AppColors.success : Colors.red;
                  return _buildModernMetricCard(
                    context,
                    'Net Profit Today',
                    'USD ${netProfit.toStringAsFixed(2)}',
                    Icons.account_balance_rounded,
                    netProfitColor,
                  );
                },
                loading: () => _buildModernMetricCard(
                  context,
                  'Net Profit Today',
                  'USD ...',
                  Icons.account_balance_rounded,
                  AppColors.info,
                ),
                error: (_, __) => _buildModernMetricCard(
                  context,
                  'Net Profit Today',
                  'USD —',
                  Icons.account_balance_rounded,
                  AppColors.info,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModernMetricCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildModernActionButton(
                context,
                Icons.person_add_rounded,
                'Add Employee',
                AppColors.success,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccountManagementScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildModernActionButton(
                context,
                Icons.shopping_bag_rounded,
                'Add Product',
                AppColors.primary,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProductFormScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildModernActionButton(
                context,
                Icons.assessment_rounded,
                'Reports',
                AppColors.info,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReportsScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildModernActionButton(
                context,
                Icons.settings_rounded,
                'Settings',
                AppColors.warning,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModernActionButton(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: 0.15),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildManagementSection(BuildContext context) {
    final menuItems = [
      (
        Icons.people_rounded,
        'User Management',
        'Manage employees',
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const AccountManagementScreen(),
          ),
        )
      ),
      (
        Icons.shopping_bag_rounded,
        'Products',
        'Manage inventory',
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ProductsListScreen(),
          ),
        )
      ),
      (
        Icons.category_rounded,
        'Categories',
        'Product categories',
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const CategoriesListScreen(),
          ),
        )
      ),
      (
        Icons.shopping_cart_rounded,
        'Sales',
        'Sales transactions',
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SalesHistoryScreen(),
          ),
        )
      ),
      (
        Icons.local_shipping_rounded,
        'Suppliers',
        'Supplier orders',
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const SuppliersListScreen(),
          ),
        )
      ),
      (
        Icons.receipt_long_rounded,
        'Expenses',
        'Business expenses',
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ExpenseListScreen(),
          ),
        )
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Management',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: menuItems.length,
          itemBuilder: (context, index) {
            final item = menuItems[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildModernMenuTile(
                context,
                item.$1,
                item.$2,
                item.$3,
                item.$4,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModernMenuTile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.gray200,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: AppColors.textSecondary.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
