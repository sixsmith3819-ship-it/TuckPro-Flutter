import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tuckpro_app/features/products/models/product_model.dart';
import '../constants/low_stock_constants.dart';
import '../models/low_stock_alert_model.dart';
import '../models/stock_status_model.dart';
import '../providers/low_stock_alert_provider.dart';
import '../widgets/stock_health_bar.dart';

/// Bottom sheet showing detailed info for a single low stock alert
class LowStockDetailSheet extends ConsumerWidget {
  final LowStockAlert alert;
  final Product? product;

  const LowStockDetailSheet({
    Key? key,
    required this.alert,
    this.product,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = alert.alertLevelEnum.color;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Header
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product?.name ?? 'Unknown Product',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: color.withAlpha(25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: color, width: 1.5),
                      ),
                      child: Text(
                        alert.alertLevelEnum.displayName,
                        style:
                            Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Category: ${product?.categoryId ?? 'N/A'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                ),
                const Divider(height: 32),

                // Stock levels
                Text(
                  'Stock Levels',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatChip(
                      label: 'Current',
                      value: '${product?.quantity ?? alert.quantityAtAlert}',
                      color: color,
                    ),
                    const SizedBox(width: 12),
                    _StatChip(
                      label: 'Minimum',
                      value: '${alert.minStockLevel}',
                      color: Colors.grey.shade700,
                    ),
                    const SizedBox(width: 12),
                    _StatChip(
                      label: 'Health',
                      value: '${alert.healthPercentage.toStringAsFixed(0)}%',
                      color: color,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                StockHealthBar(
                  healthPercentage: alert.healthPercentage,
                  height: 10,
                  showLabel: true,
                  showPercentage: true,
                ),
                const Divider(height: 32),

                // Alert info
                Text(
                  'Alert Details',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  label: 'Alert Level',
                  value: alert.alertLevelEnum.displayName,
                  valueColor: color,
                ),
                _InfoRow(
                  label: 'Status',
                  value: alert.statusEnum.displayName,
                ),
                _InfoRow(
                  label: 'Created',
                  value: _formatDate(alert.createdAt),
                ),
                if (alert.resolvedAt != null)
                  _InfoRow(
                    label: 'Resolved',
                    value: _formatDate(alert.resolvedAt!),
                  ),
                if (alert.snoozedUntil != null)
                  _InfoRow(
                    label: 'Snoozed Until',
                    value: _formatDate(alert.snoozedUntil!),
                  ),
                const Divider(height: 32),

                // Actions
                Text(
                  'Actions',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Opening purchase order...')),
                      );
                    },
                    icon: const Icon(Icons.shopping_cart),
                    label: const Text('Create Purchase Order'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          ref
                              .read(lowStockAlertRepositoryProvider)
                              .resolveAlert(alert.id)
                              .then((_) {
                            ref.invalidate(allLowStockAlertsProvider);
                            ref.invalidate(alertStatsProvider);
                          });
                        },
                        icon: const Icon(Icons.check),
                        label: const Text('Resolve'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          ref
                              .read(lowStockAlertRepositoryProvider)
                              .snoozeAlert(alert.id,
                                  LowStockConstants.defaultSnoozeDuration)
                              .then((_) {
                            ref.invalidate(allLowStockAlertsProvider);
                            ref.invalidate(alertStatsProvider);
                          });
                        },
                        icon: const Icon(Icons.snooze),
                        label: const Text('Snooze 24h'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    )),
            const SizedBox(height: 4),
            Text(label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.grey.shade600,
                    )),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  )),
          Text(value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: valueColor,
                  )),
        ],
      ),
    );
  }
}
