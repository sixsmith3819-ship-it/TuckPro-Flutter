import 'package:flutter/material.dart';
import '../models/stock_status_model.dart';

/// Widget to display stock health as a visual progress bar
class StockHealthBar extends StatelessWidget {
  final double healthPercentage;
  final double height;
  final double borderRadius;
  final bool showLabel;
  final bool showPercentage;

  const StockHealthBar({
    Key? key,
    required this.healthPercentage,
    this.height = 8.0,
    this.borderRadius = 4.0,
    this.showLabel = false,
    this.showPercentage = true,
  }) : super(key: key);

  /// Get color based on health percentage
  Color _getColor() {
    if (healthPercentage > 100) {
      return Colors.green;
    } else if (healthPercentage > 50) {
      return Colors.orange;
    } else if (healthPercentage > 0) {
      return Colors.orange.shade700;
    } else {
      return Colors.red;
    }
  }

  /// Get status label
  String _getStatusLabel() {
    if (healthPercentage > 100) {
      return 'Healthy';
    } else if (healthPercentage > 50) {
      return 'Warning';
    } else if (healthPercentage > 0) {
      return 'Critical';
    } else {
      return 'Out of Stock';
    }
  }

  @override
  Widget build(BuildContext context) {
    final clampedPercentage = healthPercentage.clamp(0.0, 200.0);
    final normalizedProgress = (clampedPercentage / 200.0).clamp(0.0, 1.0);
    final color = _getColor();

    if (showLabel && showPercentage) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _getStatusLabel(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Text(
                '${clampedPercentage.toStringAsFixed(0)}%',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _buildBar(normalizedProgress, color),
        ],
      );
    } else if (showPercentage) {
      return Row(
        children: [
          Expanded(
            child: _buildBar(normalizedProgress, color),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 35,
            child: Text(
              '${clampedPercentage.toStringAsFixed(0)}%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      );
    } else {
      return _buildBar(normalizedProgress, color);
    }
  }

  /// Build the actual progress bar
  Widget _buildBar(double progress, Color color) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: height,
        backgroundColor: Colors.grey.shade300,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}
