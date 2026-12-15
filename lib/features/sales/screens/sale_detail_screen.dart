import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../products/providers/product_provider.dart';
import '../models/receipt_model.dart';
import '../models/sale_model.dart';
import '../providers/reversal_provider.dart';
import 'receipt_preview_screen.dart';

/// Detailed view of a single sale with full line items, profit margins, and actions
class SaleDetailScreen extends ConsumerWidget {
  final String saleId;

  const SaleDetailScreen({
    Key? key,
    required this.saleId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Try to get from route arguments first, then fetch
    final saleArg = ModalRoute.of(context)?.settings.arguments;
    final sale = saleArg is Sale ? saleArg : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sale Details'),
        actions: [
          if (sale != null)
            IconButton(
              icon: const Icon(Icons.preview),
              onPressed: () => _previewReceipt(context, ref, sale),
              tooltip: 'Preview Receipt',
            ),
        ],
      ),
      body: sale == null
          ? const Center(child: Text('Sale not found'))
          : _buildSaleDetails(context, ref, sale),
    );
  }

  Widget _buildSaleDetails(BuildContext context, WidgetRef ref, Sale sale) {
    final productsAsync = ref.watch(allProductsProvider);
    final reversalAsync = ref.watch(reversalBySaleIdProvider(sale.id));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sale header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Receipt ID',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            sale.id.substring(0, 12),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Date & Time',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            '${sale.createdAt.year}-${sale.createdAt.month.toString().padLeft(2, '0')}-${sale.createdAt.day.toString().padLeft(2, '0')}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            '${sale.createdAt.hour.toString().padLeft(2, '0')}:${sale.createdAt.minute.toString().padLeft(2, '0')}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: Theme.of(context).dividerColor),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Payment Method',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            sale.paymentMethod.displayName,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Items',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            '${sale.itemCount}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (sale.notes != null && sale.notes!.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        Text(
                          'Notes',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        Text(
                          sale.notes!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Reversal status
          reversalAsync.when(
            data: (reversal) {
              if (reversal != null) {
                return Card(
                  color: Colors.red.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.warning_amber, color: Colors.red.shade700),
                            const SizedBox(width: 8),
                            Text(
                              'Sale Reversed',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Reversed on: ${reversal.createdAt.year}-${reversal.createdAt.month.toString().padLeft(2, '0')}-${reversal.createdAt.day.toString().padLeft(2, '0')}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        if (reversal.reason != null)
                          Text(
                            'Reason: ${reversal.reason}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        if (reversal.notes != null)
                          Text(
                            'Notes: ${reversal.notes}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),

          // Line items
          Text(
            'Items',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          productsAsync.when(
            data: (products) {
              final productMap = {for (var p in products) p.id: p};

              if (sale.items.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No items in this sale'),
                  ),
                );
              }

              double totalProfit = 0;
              return Column(
                children: [
                  ...sale.items.map((item) {
                    final product = productMap[item.productId];
                    final profit = (item.unitPrice - item.costPriceAtSale) * item.quantity;
                    final profitMargin = item.unitPrice > 0
                        ? ((item.unitPrice - item.costPriceAtSale) / item.unitPrice) * 100
                        : 0;
                    totalProfit += profit;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product?.name ?? item.productId,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Qty: ${item.quantity.toStringAsFixed(0)}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                Text(
                                  'Unit: \$${item.unitPrice.toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Cost: \$${item.costPriceAtSale.toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                Text(
                                  'Subtotal: \$${item.subtotal.toStringAsFixed(2)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Profit: \$${profit.toStringAsFixed(2)} (${profitMargin.toStringAsFixed(1)}%)',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 8),
                  Card(
                    color: Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Revenue',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              Text(
                                '\$${sale.totalAmount.toStringAsFixed(2)}',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Total Profit',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              Text(
                                '\$${totalProfit.toStringAsFixed(2)}',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Text('Error: $error'),
            ),
          ),
          const SizedBox(height: 16),

          // Actions
          reversalAsync.when(
            data: (reversal) {
              if (reversal == null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.preview),
                      label: const Text('Preview Receipt'),
                      onPressed: () => _previewReceipt(context, ref, sale),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.print),
                      label: const Text('Print Receipt'),
                      onPressed: () => _printReceipt(context, ref, sale),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.undo),
                      label: const Text('Reverse Sale'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                      ),
                      onPressed: () => _showReverseDialog(context, ref, sale),
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  void _previewReceipt(BuildContext context, WidgetRef ref, Sale sale) {
    final productsAsync = ref.read(allProductsProvider);
    productsAsync.whenData((products) {
      final productMap = {for (var p in products) p.id: p};

      final lineItems = sale.items
          .map((item) => ReceiptLineItem.fromSaleItem(
                item,
                productMap[item.productId]?.name ?? item.productId,
              ))
          .toList();

      final receipt = Receipt(
        sale: sale,
        lineItems: lineItems,
        businessName: 'TuckPro',
        currencySymbol: '\$',
      );

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReceiptPreviewScreen(receipt: receipt),
        ),
      );
    });
  }

  void _printReceipt(BuildContext context, WidgetRef ref, Sale sale) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Print functionality coming soon')),
    );
  }

  void _showReverseDialog(BuildContext context, WidgetRef ref, Sale sale) {
    final reasonController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reverse Sale'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This action will reverse the sale and restore stock. This cannot be undone.',
                style: TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason (optional)',
                  hintText: 'e.g., Customer Return, Duplicate Entry',
                  border: OutlineInputBorder(),
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Additional details...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _performReversal(context, ref, sale, reasonController.text, notesController.text);
            },
            child: const Text('Reverse Sale'),
          ),
        ],
      ),
    );
  }

  void _performReversal(
    BuildContext context,
    WidgetRef ref,
    Sale sale,
    String reason,
    String notes,
  ) {
    // TODO: Implement actual reversal via repository
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reversal coming in Phase 10 completion')),
    );
  }
}
