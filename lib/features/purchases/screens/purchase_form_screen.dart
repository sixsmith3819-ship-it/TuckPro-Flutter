import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../products/models/product_model.dart';
import '../../products/providers/product_provider.dart';
import '../models/supplier_model.dart';
import '../providers/purchase_provider.dart';
import 'supplier_form_screen.dart';

/// Purchase form screen for creating new purchases
class PurchaseFormScreen extends ConsumerStatefulWidget {
  const PurchaseFormScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends ConsumerState<PurchaseFormScreen> {
  late final GlobalKey<FormState> _formKey;
  late final TextEditingController _notesController;
  late final DateTime _purchaseDate;

  Supplier? _selectedSupplier;
  final List<_PurchaseLineItem> _lineItems = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _formKey = GlobalKey<FormState>();
    _notesController = TextEditingController();
    _purchaseDate = DateTime.now();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(allSuppliersProvider);
    final productsAsync = ref.watch(allProductsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Purchase Order'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Supplier Selection
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Supplier *',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        TextButton.icon(
                          onPressed: () => _navigateToCreateSupplier(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('New'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    suppliersAsync.when(
                      data: (suppliers) =>
                          _buildSupplierDropdown(context, suppliers),
                      loading: () => const CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                      error: (error, stack) => Text('Error: $error'),
                    ),
                  ],
                ),
              ),

              // Purchase date
              if (_selectedSupplier != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.info.withValues(alpha: 0.3),
                    ),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Date:',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        _purchaseDate.toString().split(' ')[0],
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),

              // Add line items
              if (_selectedSupplier != null) ...[
                Text(
                  'Items *',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                productsAsync.when(
                  data: (products) =>
                      _buildLineItems(context, products),
                  loading: () => const SizedBox(
                    height: 100,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  error: (error, stack) => Text('Error: $error'),
                ),
                const SizedBox(height: 20),
              ],

              // Order summary
              if (_lineItems.isNotEmpty) ...[
                _buildOrderSummary(context),
                const SizedBox(height: 20),
              ],

              // Notes
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notes (Optional)',
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _notesController,
                      decoration: InputDecoration(
                        hintText: 'Add notes about this purchase...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: AppColors.gray50,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      maxLines: 3,
                      enabled: !_isLoading,
                    ),
                  ],
                ),
              ),

              // Error message
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    border: Border.all(color: AppColors.error),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SizedBox(
                    width: 150,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gray200,
                        foregroundColor: AppColors.textPrimary,
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: ElevatedButton(
                      onPressed: _isLoading || _selectedSupplier == null ||
                              _lineItems.isEmpty
                          ? null
                          : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.white,
                                ),
                              ),
                            )
                          : const Text('Save Purchase'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSupplierDropdown(
    BuildContext context,
    List<Supplier> suppliers,
  ) {
    return DropdownButtonFormField<Supplier>(
      value: _selectedSupplier,
      items: suppliers
          .map((s) => DropdownMenuItem(
                value: s,
                child: Text(s.name),
              ))
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedSupplier = value;
          _lineItems.clear();
        });
      },
      decoration: InputDecoration(
        hintText: 'Choose a supplier',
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
      validator: (value) {
        if (value == null) {
          return 'Please select a supplier';
        }
        return null;
      },
    );
  }

  Widget _buildLineItems(BuildContext context, List<Product> products) {
    return Column(
      children: [
        ..._lineItems.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final product = products.firstWhere(
            (p) => p.id == item.productId,
            orElse: () => Product(
              id: item.productId,
              name: 'Unknown',
              categoryId: '',
              sellingPrice: 0,
              costPrice: 0,
              quantity: 0,
              minStockLevel: 0,
              isActive: true,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          );

          return _buildLineItemCard(context, index, item, product, products);
        }),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _addLineItem(context, products),
            icon: const Icon(Icons.add),
            label: const Text('Add Item'),
          ),
        ),
      ],
    );
  }

  Widget _buildLineItemCard(
    BuildContext context,
    int index,
    _PurchaseLineItem item,
    Product product,
    List<Product> products,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: AppColors.error),
                  onPressed: () => _removeLineItem(index),
                  iconSize: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Qty',
                          style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 4),
                      TextFormField(
                        initialValue: item.quantity.toString(),
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                        ),
                        onChanged: (value) {
                          if (value.isNotEmpty) {
                            try {
                              _lineItems[index] = item.copyWith(
                                quantity: double.parse(value),
                              );
                              setState(() {});
                            } catch (e) {
                              // Invalid number
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Unit Price',
                          style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 4),
                      TextFormField(
                        initialValue: item.unitPrice.toStringAsFixed(2),
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                        ),
                        onChanged: (value) {
                          if (value.isNotEmpty) {
                            try {
                              _lineItems[index] = item.copyWith(
                                unitPrice: double.parse(value),
                              );
                              setState(() {});
                            } catch (e) {
                              // Invalid number
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Subtotal',
                          style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.gray300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '\$${item.subtotal.toStringAsFixed(2)}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context) {
    final totalAmount = _lineItems.fold<double>(
      0,
      (sum, item) => sum + item.subtotal,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Items:', style: Theme.of(context).textTheme.bodyMedium),
              Text('${_lineItems.length}',
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total:',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              Text('\$${totalAmount.toStringAsFixed(2)}',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      )),
            ],
          ),
        ],
      ),
    );
  }

  void _addLineItem(BuildContext context, List<Product> products) {
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No products available'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() {
      _lineItems.add(_PurchaseLineItem(
        productId: products.first.id,
        quantity: 1,
        unitPrice: 0,
      ));
    });
  }

  void _removeLineItem(int index) {
    setState(() {
      _lineItems.removeAt(index);
    });
  }

  Future<void> _handleSave() async {
    if (_selectedSupplier == null || _lineItems.isEmpty) {
      setState(() {
        _errorMessage = 'Please select a supplier and add items';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final totalAmount = _lineItems.fold<double>(
        0,
        (sum, item) => sum + item.subtotal,
      );

      // Convert line items to format expected by repository
      final items = _lineItems
          .map((item) => {
                'productId': item.productId,
                'quantity': item.quantity,
                'unitPrice': item.unitPrice,
              })
          .toList();

      final repo = await ref.read(purchaseRepositoryProvider.future);
      await repo.createPurchase(
        userId: currentUser.id,
        supplierId: _selectedSupplier!.id,
        items: items,
        totalAmount: totalAmount,
        purchaseDate: _purchaseDate,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      AppLogger.info('Purchase created successfully');

      // Refresh data
      await ref.refresh(allPurchasesProvider.future);
      await ref.refresh(purchaseStatsProvider.future);
      await ref.refresh(allProductsProvider.future);

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Purchase order created: \$${totalAmount.toStringAsFixed(2)}',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } on ValidationException catch (e) {
      AppLogger.warning('Validation error: ${e.message}');
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create purchase', e, stackTrace);
      setState(() {
        _errorMessage = 'Failed to create purchase: $e';
        _isLoading = false;
      });
    }
  }

  void _navigateToCreateSupplier(BuildContext context) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => const SupplierFormScreen(),
          ),
        )
        .then((_) {
          ref.invalidate(allSuppliersProvider);
        });
  }
}

class _PurchaseLineItem {
  final String productId;
  final double quantity;
  final double unitPrice;

  _PurchaseLineItem({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });

  double get subtotal => quantity * unitPrice;

  _PurchaseLineItem copyWith({
    String? productId,
    double? quantity,
    double? unitPrice,
  }) {
    return _PurchaseLineItem(
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}
