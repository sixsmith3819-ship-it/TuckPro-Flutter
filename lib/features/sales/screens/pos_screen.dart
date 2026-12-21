import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';
import '../../authentication/providers/auth_provider.dart';
import '../../products/models/category_model.dart';
import '../../products/models/product_model.dart';
import '../../products/providers/product_provider.dart';
import '../models/sale_model.dart';
import '../providers/sale_provider.dart';
import '../repositories/sale_repository.dart' show SaleRepository;
import '../../../core/exceptions/app_exceptions.dart' as app_ex;
import '../../../core/services/product_image_service.dart';
import '../widgets/no_change_dialog.dart';
import '../../../app/providers/left_change_provider.dart';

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
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Product image or placeholder icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.grey.shade200,
                ),
                child: product.imagePath != null && product.imagePath!.isNotEmpty
                    ? FutureBuilder<String?>(
                        future: ProductImageService.getFullImagePath(product.imagePath),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return _buildPlaceholderIcon(out, context);
                          }
                          if (snapshot.hasData && snapshot.data != null) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(snapshot.data!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _buildPlaceholderIcon(out, context);
                                },
                              ),
                            );
                          }
                          return _buildPlaceholderIcon(out, context);
                        },
                      )
                    : _buildPlaceholderIcon(out, context),
              ),
              const SizedBox(height: 6),
              Flexible(
                child: Text(
                  product.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '\$${product.sellingPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 3),
              Flexible(
                child: Text(
                  out
                      ? 'Out of stock'
                      : 'In: ${product.quantity.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: out ? Colors.red : Colors.green,
                        fontSize: 11,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholderIcon(bool isOutOfStock, BuildContext context) {
    return Center(
      child: Icon(
        isOutOfStock ? Icons.block : Icons.inventory_2,
        size: 40,
        color: isOutOfStock
            ? Colors.grey
            : Theme.of(context).colorScheme.primary,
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
    double? changeAmount;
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
      changeAmount = parsed - subtotal;
      
      // Check if there's change to give
      if (changeAmount > 0) {
        // Show the no change dialog to handle customer options
        if (!mounted) return;
        final result = await showDialog<NoChangeResult>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => NoChangeDialog(
            changeNeeded: changeAmount!,
            cashAvailable: 0, // Would come from cash drawer balance
          ),
        );

        if (result == null || !result.shouldProceed) {
          return;
        }

        // If user selected "Leave Cash" or "Leave Products", record it after sale
        if (result.handlingOption != ChangeHandlingOption.leaveChange) {
          // We'll record this after the sale is created
          await _proceedWithSaleCompletion(user, recordChange: result);
          return;
        }
      }
    }

    // If not cash or no change, proceed directly
    await _proceedWithSaleCompletion(user);
  }

  Future<void> _proceedWithSaleCompletion(dynamic user, {NoChangeResult? recordChange}) async {
    final cart = ref.read(cartProvider);
    final subtotal = ref.read(cartSubtotalProvider);
    final paymentMethod =
        ref.read(selectedPaymentMethodProvider.notifier).state;
    final cashReceived = paymentMethod == PaymentMethod.cash
        ? double.tryParse(_cashController.text.trim())
        : null;

    setState(() => _saving = true);

    try {
      final SaleRepository repo =
          await ref.read(saleRepositoryProvider.future);

      // Create the sale first
      final saleId = await repo.createSale(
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

      // If we need to record change, do it now with the actual sale ID
      if (recordChange != null && recordChange.handlingOption != ChangeHandlingOption.leaveChange) {
        try {
          final changeRepo = await ref.read(leftChangeRepositoryProvider.future);
          await changeRepo.recordLeftChange(
            saleId: saleId,
            amountLeft: recordChange.amountLeft,
            changeType: recordChange.changeType!,
            notes: recordChange.notes,
            cashierId: user.id,
          );
          ref.invalidate(pendingLeftChangesProvider);
          ref.invalidate(allLeftChangesProvider);
          ref.invalidate(totalPendingChangeAmountProvider);
          ref.invalidate(pendingChangesCountProvider);
        } catch (e) {
          print('Error recording left change: $e');
        }
      }

      // Success: clear cart, refresh data, close sheet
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

    return DraggableScrollableSheet(
      expand: false,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with drag indicator
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Title
                Row(
                  children: [
                    Icon(Icons.shopping_cart, size: 28, color: Colors.blue[700]),
                    const SizedBox(width: 12),
                    Text(
                      'Order Summary',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${cart.length} items',
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Cart items list with better spacing
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cart.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: Colors.grey[200],
                    ),
                    itemBuilder: (context, index) => _CartLine(item: cart[index]),
                  ),
                ),
                const SizedBox(height: 16),

                // Totals section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Subtotal',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(
                            subtotal.toStringAsFixed(2),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 2,
                        color: Colors.blue[200],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Due',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[900],
                            ),
                          ),
                          Text(
                            subtotal.toStringAsFixed(2),
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[900],
                              fontSize: 24,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Payment method selector
                Text(
                  'Payment Method',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PaymentMethod.values
                      .map(
                        (method) => ChoiceChip(
                          label: Text(method.displayName),
                          selected: paymentMethod == method,
                          onSelected: (_) => ref
                              .read(selectedPaymentMethodProvider.notifier)
                              .state = method,
                          selectedColor: Colors.blue[700],
                          labelStyle: TextStyle(
                            color: paymentMethod == method ? Colors.white : null,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),

                // Cash received (cash only)
                if (paymentMethod == PaymentMethod.cash) ...[
                  Text(
                    'Cash Received',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _cashController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Enter amount',
                      prefixText: '\$ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  if (double.tryParse(_cashController.text.trim()) != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green[200]!),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Change',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Colors.green[700],
                            ),
                          ),
                          Text(
                            '\$ ${(double.parse(_cashController.text.trim()) - subtotal).toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.green[700],
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                ],

                // Notes section
                Text(
                  'Notes (Optional)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    labelText: 'Add notes to this sale...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),

                // Complete Sale button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _completeSale,
                    icon: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Icon(Icons.check_circle),
                    label: Text(
                      _saving ? 'Processing...' : 'Complete Sale',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
    final itemTotal = product.sellingPrice * item.quantity;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      child: Column(
        children: [
          // Product name and price on top row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '\$ ${product.sellingPrice.toStringAsFixed(2)} each',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Total: \$ ${itemTotal.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Quantity controls on bottom row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Qty:',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              Row(
                children: [
                  // Minus button
                  SizedBox(
                    width: 44,
                    height: 44,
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
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.red[300]!,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.remove,
                            color: Colors.red[700],
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Quantity display
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.grey[300]!,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      item.quantity.toStringAsFixed(0),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Plus button
                  SizedBox(
                    width: 44,
                    height: 44,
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
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.green[300]!,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.add,
                            color: Colors.green[700],
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Remove from cart button
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          ref.read(cartProvider.notifier).removeItem(product.id);
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.orange[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.orange[300]!,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.delete_outline,
                            color: Colors.orange[700],
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
