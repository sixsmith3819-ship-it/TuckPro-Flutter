import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tuckpro_app/features/products/providers/product_provider.dart';
import '../constants/low_stock_constants.dart';
import '../models/stock_status_model.dart';
import '../providers/low_stock_alert_provider.dart';
import '../providers/stock_status_provider.dart';
import '../widgets/alert_stats_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/low_stock_alert_card.dart';
import 'low_stock_detail_sheet.dart';

/// Screen to display and manage low stock alerts
class LowStockScreen extends ConsumerStatefulWidget {
  const LowStockScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LowStockScreen> createState() => _LowStockScreenState();
}

class _LowStockScreenState extends ConsumerState<LowStockScreen> {
  late TextEditingController _searchController;
  String _selectedSort = 'alertLevel';
  AlertLevel? _selectedLevel;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Update filter state
    Future.microtask(() {
      ref.read(alertSearchQueryProvider.notifier).state =
          _searchController.text;
      ref.read(alertSortProvider.notifier).state = _selectedSort;
      ref.read(alertLevelFilterProvider.notifier).state = _selectedLevel;
    });

    // Sync low stock alerts whenever products change
    ref.watch(lowStockAlertSyncProvider);

    final statsAsyncValue = ref.watch(alertStatsProvider);
    final alertsAsyncValue = ref.watch(filteredAlertsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Low Stock Alerts'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh alerts',
            onPressed: () {
              ref.invalidate(allLowStockAlertsProvider);
              ref.invalidate(alertStatsProvider);
              ref.invalidate(filteredAlertsProvider);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Stats cards
            statsAsyncValue.when(
              data: (stats) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: AlertStatsGrid(
                    totalAlerts: stats['total_active'] ?? 0,
                    lowStockCount: stats['low_stock_count'] ?? 0,
                    outOfStockCount: stats['out_of_stock_count'] ?? 0,
                    onOutOfStockTap: () {
                      setState(() {
                        _selectedLevel = _selectedLevel == AlertLevel.outOfStock
                            ? null
                            : AlertLevel.outOfStock;
                      });
                    },
                    onLowTap: () {
                      setState(() {
                        _selectedLevel = _selectedLevel == AlertLevel.low
                            ? null
                            : AlertLevel.low;
                      });
                    },
                  ),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => Padding(
                padding: const EdgeInsets.all(16),
                child: EmptyStateWidget(
                  title: 'Error',
                  message: 'Failed to load alert statistics',
                ),
              ),
            ),

            // Search and filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SearchBar(
                controller: _searchController,
                hintText: 'Search products...',
                leading: const Icon(Icons.search),
                trailing: _searchController.text.isNotEmpty
                    ? [
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          child: const Icon(Icons.clear),
                        ),
                      ]
                    : [],
              ),
            ),

            // Sort and filter row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedSort,
                      items: LowStockConstants.sortOptions
                          .map((option) => DropdownMenuItem(
                                value: option,
                                child: Text(
                                  LowStockConstants.sortOptionLabels[option] ??
                                      option,
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedSort = value;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_selectedLevel != null)
                    Tooltip(
                      message: 'Clear filter',
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedLevel = null;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _selectedLevel!.color.withAlpha(25),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: _selectedLevel!.color,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Filter: ${_selectedLevel!.displayName}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: _selectedLevel!.color,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.close,
                                size: 14,
                                color: _selectedLevel!.color,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Alerts list
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: alertsAsyncValue.when(
                data: (alerts) {
                  if (alerts.isEmpty) {
                    return EmptyStateWidget(
                      title: _searchController.text.isNotEmpty
                          ? 'No Results'
                          : 'No Alerts',
                      message: _searchController.text.isNotEmpty
                          ? 'No products match your search'
                          : _selectedLevel != null
                              ? 'No ${_selectedLevel!.displayName} items found'
                              : 'No low stock alerts',
                      icon: Icons.check_circle,
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: alerts.length,
                    itemBuilder: (context, index) {
                      final alert = alerts[index];
                      final product = alert.product;

                      return LowStockAlertCard(
                        alert: alert,
                        product: product,
                        onTap: () {
                          _showAlertDetail(context, alert, product);
                        },
                        onResolveTap: () {
                          _handleResolveAlert(alert);
                        },
                        onSnoozeTap: () {
                          _handleSnoozeAlert(alert);
                        },
                        onDismissTap: () {
                          _handleDismissAlert(alert);
                        },
                        onPurchaseTap: () {
                          _handleQuickPurchase(alert, product);
                        },
                      );
                    },
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: CircularProgressIndicator(),
                ),
                error: (error, stack) => EmptyStateWidget(
                  title: 'Error',
                  message: 'Failed to load alerts',
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// Show alert detail bottom sheet
  void _showAlertDetail(
      BuildContext context, dynamic alert, dynamic product) {
    showModalBottomSheet(
      context: context,
      builder: (context) =>
          LowStockDetailSheet(alert: alert, product: product),
      isScrollControlled: true,
    );
  }

  /// Handle resolve alert action
  void _handleResolveAlert(dynamic alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resolve Alert?'),
        content: const Text('Mark this alert as resolved?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ref
                  .read(lowStockAlertRepositoryProvider)
                  .resolveAlert(alert.id)
                  .then((_) {
                ref.invalidate(allLowStockAlertsProvider);
                ref.invalidate(alertStatsProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Alert resolved')),
                );
              });
            },
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  /// Handle snooze alert action
  void _handleSnoozeAlert(dynamic alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Snooze Alert'),
        content: const Text('Hide this alert for 24 hours?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ref
                  .read(lowStockAlertRepositoryProvider)
                  .snoozeAlert(alert.id, LowStockConstants.defaultSnoozeDuration)
                  .then((_) {
                ref.invalidate(allLowStockAlertsProvider);
                ref.invalidate(alertStatsProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text('Alert snoozed for 24 hours')),
                );
              });
            },
            child: const Text('Snooze'),
          ),
        ],
      ),
    );
  }

  /// Handle dismiss alert action
  void _handleDismissAlert(dynamic alert) {
    ref
        .read(lowStockAlertRepositoryProvider)
        .dismissAlert(alert.id)
        .then((_) {
      ref.invalidate(allLowStockAlertsProvider);
      ref.invalidate(alertStatsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alert dismissed')),
      );
    });
  }

  /// Handle quick purchase action
  void _handleQuickPurchase(dynamic alert, dynamic product) {
    // TODO: Navigate to purchase form with product pre-selected
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Navigate to purchase order for ${product?.name ?? 'product'}'),
      ),
    );
  }
}
