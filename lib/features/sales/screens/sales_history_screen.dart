import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sale_model.dart';
import '../providers/sale_provider.dart';

/// Sales history screen: shows today's stats and all past transactions.
class SalesHistoryScreen extends ConsumerWidget {
  const SalesHistoryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salesAsync = ref.watch(allSalesProvider);
    final statsAsync = ref.watch(todaySalesStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(allSalesProvider);
              ref.invalidate(todaySalesStatsProvider);
              ref.invalidate(totalRevenueProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Today's stats
          statsAsync.when(
            data: (stats) => Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Sales Today',
                      value: '${stats['count'] ?? 0}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Revenue Today',
                      value: (stats['revenue'] as double? ?? 0.0)
                          .toStringAsFixed(2),
                    ),
                  ),
                ],
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          // Sales list
          Expanded(
            child: salesAsync.when(
              data: (sales) {
                if (sales.isEmpty) {
                  return const Center(
                    child: Text('No sales recorded yet'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sales.length,
                  itemBuilder: (context, index) {
                    final Sale sale = sales[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.receipt),
                        title: Text(
                          'Sale • ${sale.totalAmount.toStringAsFixed(2)}',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${sale.paymentMethod.displayName} • '
                          '${sale.createdAt.year}-'
                          '${sale.createdAt.month.toString().padLeft(2, '0')}-'
                          '${sale.createdAt.day.toString().padLeft(2, '0')} '
                          '${sale.createdAt.hour.toString().padLeft(2, '0')}:'
                          '${sale.createdAt.minute.toString().padLeft(2, '0')}',
                        ),
                        trailing: Text(
                          '${sale.itemCount} item(s)',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('Failed to load sales: $e')),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
