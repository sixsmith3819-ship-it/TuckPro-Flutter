import 'package:flutter/material.dart';
import '../models/stock_status_model.dart';

/// Widget to display stock alert statistics in a card format
class AlertStatsCard extends StatelessWidget {
  final String label;
  final int count;
  final AlertLevel alertLevel;
  final VoidCallback? onTap;
  final bool highlight;

  const AlertStatsCard({
    Key? key,
    required this.label,
    required this.count,
    required this.alertLevel,
    this.onTap,
    this.highlight = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = alertLevel.color;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: highlight ? 4 : 1,
        color: highlight ? color.withAlpha(25) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: highlight
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color, width: 2),
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    alertLevel.color == Colors.orange
                        ? Icons.warning_amber
                        : alertLevel.color == Colors.red
                            ? Icons.error
                            : Icons.block,
                    color: color,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                count.toString(),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Widget to display multiple stats in a grid
class AlertStatsGrid extends StatelessWidget {
  final int totalAlerts;
  final int criticalCount;
  final int lowStockCount;
  final int outOfStockCount;
  final VoidCallback? onCriticalTap;
  final VoidCallback? onLowTap;
  final VoidCallback? onOutOfStockTap;

  const AlertStatsGrid({
    Key? key,
    required this.totalAlerts,
    required this.criticalCount,
    required this.lowStockCount,
    required this.outOfStockCount,
    this.onCriticalTap,
    this.onLowTap,
    this.onOutOfStockTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.2,
      children: [
        AlertStatsCard(
          label: 'Out of Stock',
          count: outOfStockCount,
          alertLevel: AlertLevel.outOfStock,
          onTap: onOutOfStockTap,
          highlight: outOfStockCount > 0,
        ),
        AlertStatsCard(
          label: 'Critical',
          count: criticalCount,
          alertLevel: AlertLevel.critical,
          onTap: onCriticalTap,
          highlight: criticalCount > 0,
        ),
        AlertStatsCard(
          label: 'Low Stock',
          count: lowStockCount,
          alertLevel: AlertLevel.low,
          onTap: onLowTap,
        ),
        AlertStatsCard(
          label: 'Total Active',
          count: totalAlerts,
          alertLevel: AlertLevel.low,
        ),
      ],
    );
  }
}
