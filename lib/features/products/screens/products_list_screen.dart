import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../features/dashboard/widgets/app_shell.dart';
import '../models/product_model.dart';
import '../providers/product_provider.dart';
import '../repositories/product_repository.dart';
import '../widgets/product_card.dart';
import 'product_form_screen.dart';

/// Products listing screen
class ProductsListScreen extends ConsumerStatefulWidget {
  const ProductsListScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ProductsListScreen> createState() => _ProductsListScreenState();
}

class _ProductsListScreenState extends ConsumerState<ProductsListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(searchProductsProvider);

    return AppShell(
      selectedIndex: 1,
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
                        'Products',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage your product catalog',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Navigate to add product screen
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const ProductFormScreen(),
                        ),
                      ).then((_) {
                        // Refresh products after returning from form
                        ref.invalidate(allProductsProvider);
                        ref.invalidate(searchProductsProvider);
                      });
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Product'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Search and filters
              _buildSearchBar(),
              const SizedBox(height: 16),

              // Stats
              _buildStatsRow(context),
              const SizedBox(height: 20),

              // Products list
              productsAsync.when(
                data: (products) => _buildProductsList(context, products),
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (error, stack) => Center(
                  child: Text('Error: $error'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (query) {
        ref.read(productSearchQueryProvider.notifier).state = query;
      },
      decoration: InputDecoration(
        hintText: 'Search products by name...',
        prefixIcon: const Icon(Icons.search, color: AppColors.primary),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: AppColors.textSecondary),
                onPressed: () {
                  _searchController.clear();
                  ref.read(productSearchQueryProvider.notifier).state = '';
                },
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 2,
          ),
        ),
        filled: true,
        fillColor: AppColors.gray50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    final productCountAsync = ref.watch(productCountProvider);
    final lowStockAsync = ref.watch(lowStockProductsProvider);

    return Row(
      children: [
        Expanded(
          child: productCountAsync.when(
            data: (count) => _buildStatCard(
              context,
              'Total Products',
              count.toString(),
              AppColors.primary,
            ),
            loading: () => _buildStatCard(context, 'Total Products', '-', AppColors.primary),
            error: (_, __) => _buildStatCard(context, 'Total Products', 'Error', AppColors.error),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: lowStockAsync.when(
            data: (products) => _buildStatCard(
              context,
              'Low Stock',
              products.length.toString(),
              AppColors.warning,
            ),
            loading: () => _buildStatCard(context, 'Low Stock', '-', AppColors.warning),
            error: (_, __) => _buildStatCard(context, 'Low Stock', 'Error', AppColors.error),
          ),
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
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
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

  Widget _buildProductsList(BuildContext context, List<Product> products) {
    if (products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 64,
                color: AppColors.gray400,
              ),
              const SizedBox(height: 16),
              Text(
                'No products found',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.of(context).size.width < 600 ? 1 : 2,
        childAspectRatio: MediaQuery.of(context).size.width < 600 ? 1.2 : 1.1,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          product: product,
          onEdit: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => ProductFormScreen(product: product),
              ),
            ).then((_) {
              // Refresh products after returning from form
              ref.invalidate(allProductsProvider);
              ref.invalidate(searchProductsProvider);
            });
          },
          onDelete: () {
            _showDeleteConfirmation(context, product);
          },
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => ProductFormScreen(product: product),
              ),
            ).then((_) {
              // Refresh products after returning from form
              ref.invalidate(allProductsProvider);
              ref.invalidate(searchProductsProvider);
            });
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Are you sure you want to delete ${product.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteProduct(context, product);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(BuildContext context, Product product) async {
    try {
      final repo = await ref.read(productRepositoryProvider.future);
      await repo.deactivateProduct(product.id);

      // Refresh products
      await ref.refresh(allProductsProvider.future);
      await ref.refresh(searchProductsProvider.future);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} deleted'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete product: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}
