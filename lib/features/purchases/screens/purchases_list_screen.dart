import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../features/dashboard/widgets/app_shell.dart';
import '../models/purchase_model.dart';
import '../models/supplier_model.dart';
import '../providers/purchase_provider.dart';
import 'purchase_form_screen.dart';
import 'purchase_detail_screen.dart';

/// Purchases list screen
class PurchasesListScreen extends ConsumerStatefulWidget {
  const PurchasesListScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PurchasesListScreen> createState() =>
      _PurchasesListScreenState();
}

class _PurchasesListScreenState extends ConsumerState<PurchasesListScreen> {
  String _filterSupplier = 'all'; // 'all' or supplier ID

  @override
  Widget build(BuildContext context) {
    final purchasesAsync = _filterSupplier == 'all'
        ? ref.watch(allPurchasesProvider)
        : ref.watch(purchasesBySupplierProvider(_filterSupplier));
    final statsAsync = ref.watch(purchaseStatsProvider);
    final suppliersAsync = ref.watch(allSuppliersProvider);

    return AppShell(
      selectedIndex: 3,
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
                        'Purchases',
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
                        'Manage supplier purchases',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _navigateToCreatePurchase(context),
                    icon: const Icon(Icons.add),
                    label: const Text('New Purchase'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Stats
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
                    child: Text('Error: $error'),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Supplier filter
              suppliersAsync.when(
                data: (suppliers) =>
                    _buildSupplierFilter(context, suppliers),
                loading: () => const SizedBox.shrink(),
                error: (error, stack) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 20),

              // Purchases list
              Text(
                'Purchase History',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 12),
              purchasesAsync.when(
                data: (purchases) => _buildPurchasesList(context, purchases),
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
    final count = stats['purchase_count'] as int? ?? 0;
    final total = (stats['total_spent'] as num?)?.toDouble() ?? 0.0;
    final avg = (stats['avg_purchase'] as num?)?.toDouble() ?? 0.0;

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(context, 'Total Orders', count.toString(),
              AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
              context, 'Total Spent', '\$${total.toStringAsFixed(2)}',
              AppColors.success),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
              context, 'Avg Order', '\$${avg.toStringAsFixed(2)}',
              AppColors.info),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupplierFilter(BuildContext context, List<Supplier> suppliers) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter by Supplier',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip(context, 'All', 'all'),
              ...suppliers
                  .take(5)
                  .map((s) => _buildFilterChip(context, s.name, s.id)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(BuildContext context, String label, String value) {
    final isSelected = _filterSupplier == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          if (selected) {
            setState(() {
              _filterSupplier = value;
            });
          }
        },
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: isSelected ? AppColors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPurchasesList(BuildContext context, List<Purchase> purchases) {
    if (purchases.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 64,
                color: AppColors.gray400,
              ),
              const SizedBox(height: 16),
              Text(
                'No purchases found',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: purchases.length,
      itemBuilder: (context, index) {
        final purchase = purchases[index];
        return _buildPurchaseTile(context, purchase);
      },
    );
  }

  Widget _buildPurchaseTile(BuildContext context, Purchase purchase) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.shopping_cart,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: Text(
          'Order #${purchase.id.substring(0, 8)}',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        subtitle: Text(
          purchase.formattedDate,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              purchase.formattedTotal,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Text(
              '${purchase.itemCount} items',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
        onTap: () => _navigateToPurchaseDetail(context, purchase.id),
      ),
    );
  }

  void _navigateToCreatePurchase(BuildContext context) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => const PurchaseFormScreen(),
          ),
        )
        .then((_) {
          ref.invalidate(allPurchasesProvider);
          ref.invalidate(purchaseStatsProvider);
        });
  }

  void _navigateToPurchaseDetail(BuildContext context, String purchaseId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PurchaseDetailScreen(purchaseId: purchaseId),
      ),
    );
  }
}
