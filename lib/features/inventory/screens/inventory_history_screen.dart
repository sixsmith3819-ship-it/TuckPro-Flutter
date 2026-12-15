import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../models/stock_movement_model.dart';
import '../providers/inventory_provider.dart';

/// Detailed inventory history screen
class InventoryHistoryScreen extends ConsumerStatefulWidget {
  final String? productId;

  const InventoryHistoryScreen({
    Key? key,
    this.productId,
  }) : super(key: key);

  @override
  ConsumerState<InventoryHistoryScreen> createState() =>
      _InventoryHistoryScreenState();
}

class _InventoryHistoryScreenState extends ConsumerState<InventoryHistoryScreen> {
  late final TextEditingController _searchController;
  String _filterType = 'all'; // all, inbound, outbound

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final movementsAsync = widget.productId != null
        ? ref.watch(productHistoryProvider(widget.productId!))
        : ref.watch(latestMovementsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.productId != null ? 'Product History' : 'All Stock Movements',
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Filter chips
          Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Inbound', 'inbound'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Outbound', 'outbound'),
                ],
              ),
            ),
          ),
          // Movements list
          Expanded(
            child: movementsAsync.when(
              data: (movements) => _buildMovementsList(context, movements),
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (error, stack) => Center(
                child: Text('Error: $error'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String type) {
    final isSelected = _filterType == type;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterType = type;
        });
      },
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildMovementsList(
    BuildContext context,
    List<StockMovement> movements,
  ) {
    var filtered = movements;

    if (_filterType == 'inbound') {
      filtered = movements
          .where((m) => m.quantityChange > 0)
          .toList();
    } else if (_filterType == 'outbound') {
      filtered = movements
          .where((m) => m.quantityChange < 0)
          .toList();
    }

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: AppColors.gray400,
            ),
            const SizedBox(height: 16),
            Text(
              'No movements found',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filtered.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final movement = filtered[index];
        return _buildMovementCard(context, movement);
      },
    );
  }

  Widget _buildMovementCard(BuildContext context, StockMovement movement) {
    final isIncrease = movement.quantityChange > 0;
    final changeColor = isIncrease ? AppColors.success : AppColors.error;
    final icon =
        isIncrease ? Icons.arrow_upward : Icons.arrow_downward;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: changeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: changeColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movement.reason.displayName,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    movement.formattedDate,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  movement.formattedChange,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(
                        color: changeColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  'Now: ${movement.newQuantity.toStringAsFixed(1)}',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
