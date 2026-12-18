import 'package:flutter/material.dart';
import 'package:tuckpro_app/features/products/models/product_model.dart';
import '../models/low_stock_alert_model.dart';
import '../models/stock_status_model.dart';
import 'stock_health_bar.dart';

/// Card widget to display a single low stock alert
class LowStockAlertCard extends StatelessWidget {
  final LowStockAlert alert;
  final Product? product;
  final VoidCallback? onTap;
  final VoidCallback? onResolveTap;
  final VoidCallback? onSnoozeTap;
  final VoidCallback? onDismissTap;
  final VoidCallback? onPurchaseTap;
  final bool showActions;

  const LowStockAlertCard({
    Key? key,
    required this.alert,
    this.product,
    this.onTap,
    this.onResolveTap,
    this.onSnoozeTap,
    this.onDismissTap,
    this.onPurchaseTap,
    this.showActions = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final productName = product?.name ?? 'Unknown Product';
    final quantity = product?.quantity ?? alert.quantityAtAlert;
    final minStock = alert.minStockLevel;
    final alertLevel = alert.alertLevelEnum;
    final color = alertLevel.color;

    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 1,
        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with status badge
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          productName,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Code: ${product?.name ?? 'N/A'}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.grey.shade600,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withAlpha(25),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: color, width: 1.5),
                    ),
                    child: Text(
                      alertLevel.displayName,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Stock levels
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Stock',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.grey.shade600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          quantity.toString(),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: color,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Minimum Level',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.grey.shade600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          minStock.toString(),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Health',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.grey.shade600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${alert.healthPercentage.toStringAsFixed(0)}%',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: color,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Health bar
              StockHealthBar(
                healthPercentage: alert.healthPercentage,
                height: 6,
                showLabel: false,
                showPercentage: false,
              ),
              const SizedBox(height: 12),

              // Created date
              Text(
                'Alert created: ${_formatDate(alert.createdAt)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.grey.shade500,
                    ),
              ),

              // Action buttons
              if (showActions) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (onResolveTap != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onResolveTap,
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Resolve'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    if (onResolveTap != null && onPurchaseTap != null)
                      const SizedBox(width: 8),
                    if (onPurchaseTap != null)
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onPurchaseTap,
                          icon: const Icon(Icons.shopping_cart, size: 16),
                          label: const Text('Purchase'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                        ),
                      ),
                    if ((onResolveTap != null || onPurchaseTap != null) && 
                        (onSnoozeTap != null || onDismissTap != null))
                      const SizedBox(width: 8),
                    if (onSnoozeTap != null || onDismissTap != null)
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'snooze') {
                            onSnoozeTap?.call();
                          } else if (value == 'dismiss') {
                            onDismissTap?.call();
                          }
                        },
                        itemBuilder: (BuildContext context) => [
                          if (onSnoozeTap != null)
                            const PopupMenuItem(
                              value: 'snooze',
                              child: Text('Snooze'),
                            ),
                          if (onDismissTap != null)
                            const PopupMenuItem(
                              value: 'dismiss',
                              child: Text('Dismiss'),
                            ),
                        ],
                        icon: const Icon(Icons.more_vert, size: 20),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Format date as "Dec 15, 2024"
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
