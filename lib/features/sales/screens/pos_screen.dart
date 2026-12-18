import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../products/models/category_model.dart';
import '../../products/models/product_model.dart';
import '../../products/providers/product_provider.dart';
import '../models/sale_model.dart';
import '../providers/sale_provider.dart';
import '../repositories/sale_repository.dart' show SaleRepository;
import '../../../core/exceptions/app_exceptions.dart' as app_ex;

/// Point of Sale screen: search products, browse categories,
/// build a cart and complete a sale.
class POSScreen extends ConsumerStatefulWidget {
  const POSScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends ConsumerState<POSScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    ref.read(productSearchQueryProvider.notifier).state = value;
    setState(() {}); // refresh clear button
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final subtotal = ref.watch(cartSubtotalProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Point of Sale'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Sales History',
            onPressed: () => _openHistory(context),
          ),
          if (cart.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Clear cart',
              onPressed: () {
                ref.read(cartProvider.notifier).clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cart cleared')),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search products by name...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
            ),
          ),

          // Category chips
          const _CategoryChips(),

          // Product grid
          const Expanded(child: _ProductGrid()),

          // Cart summary bar
          if (cart.isNotEmpty)
            SafeArea(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${cart.length} item${cart.length == 1 ? '' : 's'} in cart',
                            style:
                                Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            'Total: ${subtotal.toStringAsFixed(2)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openCheckout(context),
                      icon: const Icon(Icons.payment),
                      label: const Text('Checkout'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openCheckout(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => const _CheckoutSheet(),
    );
  }

  void _openHistory(BuildContext context) {
    // The screen pushes itself onto the navigator; handled by the shell tab.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Use the Sales tab to view history')),
    );
  }
}

// ==============================================================================
// Category browsing chips
// ==============================================================================

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(allCategoriesProvider);

    // Local selection lives in a StateProvider so the grid reacts too.
    final selectedId = ref.watch(posSelectedCategoryProvider);

    return SizedBox(
      height: 48,
      child: categoriesAsync.when(
        data: (categories) => ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: const Text('All'),
                selected: selectedId == null,
                onSelected: (_) {
                  ref.read(posSelectedCategoryProvider.notifier).state = null;
                },
              ),
            ),
            ...categories.map(
              (Category category) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(category.name),
                  selected: selectedId == category.id,
                  onSelected: (_) {
                    ref.read(posSelectedCategoryProvider.notifier).state =
                        category.id;
                  },
                ),
              ),
            ),
          ],
        ),
        loading: () => const Center(
          child: SizedBox(
            height: 24,
            width: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (e, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Selected category for POS browsing (null = all products)
final posSelectedCategoryProvider = StateProvider<String?>((ref) => null);

// ==============================================================================
// Product grid with search + category filtering
// ==============================================================================

class _ProductGrid extends ConsumerWidget {
  const _ProductGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(productSearchQueryProvider);
    final categoryId = ref.watch(posSelectedCategoryProvider);

    final productsAsync = (categoryId != null && query.isEmpty)
        ? ref.watch(productsByCategoryProvider(categoryId))
        : ref.watch(searchProductsProvider);

    return productsAsync.when(
      data: (products) {
        if (products.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text(
                      'No products available',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Please ask your manager to add products to the inventory first.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.95,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) => _ProductTile(
            product: products[index],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, stack) => Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'No products available',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please ask your manager to add products to the inventory first.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error details: $e',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductTile extends ConsumerWidget {
  final Product product;

  const _ProductTile({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final out = product.quantity <= 0;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: out
          ? null
          : () {
              final error =
                  ref.read(cartProvider.notifier).addItem(product);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    error ?? '${product.name} added to cart',
                  ),
                  backgroundColor:
                      error != null ? Theme.of(context).colorScheme.error : null,
                ),
              );
            },
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                out ? Icons.block : Icons.inventory_2,
                size: 40,
                color: out
                    ? Colors.grey
                    : Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 8),
              Text(
                product.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${product.sellingPrice.toStringAsFixed(2)}',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                out
                    ? 'Out of stock'
                    : 'In stock: ${product.quantity.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: out ? Colors.red : Colors.green,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==============================================================================
// Checkout sheet: cart quantities, totals, payment method, save transaction
// ==============================================================================

class _CheckoutSheet extends ConsumerStatefulWidget {
  const _CheckoutSheet();

  @override
  ConsumerState<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<_CheckoutSheet> {
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _cashController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _notesController.dispose();
    _cashController.dispose();
    super.dispose();
  }

  Future<void> _completeSale() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) {
      Navigator.pop(context);
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showError('No logged-in user — please log in again');
      return;
    }

    // Final cash validation for cash payments
    final paymentMethod =
        ref.read(selectedPaymentMethodProvider.notifier).state;
    double? cashReceived;
    if (paymentMethod == PaymentMethod.cash) {
      final parsed = double.tryParse(_cashController.text.trim());
      final subtotal = ref.read(cartSubtotalProvider);
      if (parsed == null) {
        _showError('Enter the cash amount received');
        return;
      }
      if (parsed < subtotal) {
        _showError('Cash received is less than the total due');
        return;
      }
      cashReceived = parsed;
    }

    setState(() => _saving = true);

    try {
      final SaleRepository repo =
          await ref.read(saleRepositoryProvider.future);

      await repo.createSale(
        userId: user.id,
        paymentMethod: paymentMethod,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        items: cart
            .map((item) => {
                  'productId': item.product.id,
                  'quantity': item.quantity,
                  'unitPrice': item.product.sellingPrice,
                  'costPrice': item.product.costPrice,
                })
            .toList(),
      );

      // Success: clear cart, refresh data, close sheet
      final subtotal = ref.read(cartSubtotalProvider);
      ref.read(cartProvider.notifier).clear();
      ref.refreshSales();
      ref.refreshProductsAfterSale();

      if (!mounted) return;
      Navigator.pop(context);
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sale Completed'),
          content: Text(
            'Total: ${subtotal.toStringAsFixed(2)}\n'
            'Payment: ${paymentMethod.displayName}'
            '${cashReceived != null ? '\nChange: ${(cashReceived - subtotal).toStringAsFixed(2)}' : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } on app_ex.InsufficientStockException catch (e) {
      setState(() => _saving = false);
      _showError(e.message);
      ref.refreshProductsAfterSale();
    } catch (e) {
      setState(() => _saving = false);
      _showError('Failed to save sale: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final paymentMethod =
        ref.watch(selectedPaymentMethodProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Checkout', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),

          // Cart lines with quantity steppers
          ...cart.map((item) => _CartLine(item: item)),
          const Divider(height: 24),

          // Totals
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Due',
                  style: Theme.of(context).textTheme.titleMedium),
              Text(
                subtotal.toStringAsFixed(2),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Payment method selector
          Wrap(
            spacing: 8,
            children: PaymentMethod.values
                .map(
                  (method) => ChoiceChip(
                    label: Text(method.displayName),
                    selected: paymentMethod == method,
                    onSelected: (_) => ref
                        .read(selectedPaymentMethodProvider.notifier)
                        .state = method,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),

          // Cash received (cash only)
          if (paymentMethod == PaymentMethod.cash) ...[
            TextField(
              controller: _cashController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Cash received',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            if (double.tryParse(_cashController.text.trim()) != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Change: ${(double.parse(_cashController.text.trim()) - subtotal).toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            const SizedBox(height: 8),
          ],

          // Notes
          TextField(
            controller: _notesController,
            decoration: InputDecoration(
              labelText: 'Notes (optional)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _completeSale,
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle),
              label: Text(_saving ? 'Saving...' : 'Complete Sale'),
            ),
          ),
        ],
      ),
    );
  }
}

/// One cart line with +/- quantity controls validated against stock
class _CartLine extends ConsumerWidget {
  final CartItem item;

  const _CartLine({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = item.product;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  '@ ${product.sellingPrice.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          // Quantity stepper (enlarged for easy clicking)
          Row(
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      final notifier = ref.read(cartProvider.notifier);
                      final next = item.quantity - 1;
                      if (next <= 0) {
                        notifier.removeItem(product.id);
                      } else {
                        notifier.setQuantity(product, next);
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.red.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.remove_circle,
                        color: Colors.red,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.grey.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: SizedBox(
                  width: 40,
                  child: Text(
                    item.quantity.toStringAsFixed(0),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 50,
                height: 50,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      final error = ref
                          .read(cartProvider.notifier)
                          .addItem(product);
                      if (error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error)),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.green.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.add_circle,
                        color: Colors.green,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
            width: 80,
            child: Text(
              item.subtotal.toStringAsFixed(2),
              textAlign: TextAlign.right,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () =>
                ref.read(cartProvider.notifier).removeItem(product.id),
          ),
        ],
      ),
    );
  }
}
