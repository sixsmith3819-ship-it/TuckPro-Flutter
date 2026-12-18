import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/supplier_model.dart';
import '../providers/supplier_provider.dart';

/// Detailed view of a supplier
class SupplierDetailScreen extends ConsumerWidget {
  final String supplierId;

  const SupplierDetailScreen({
    Key? key,
    required this.supplierId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supplierAsync = ref.watch(supplierByIdProvider(supplierId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Supplier Details'),
      ),
      body: supplierAsync.when(
        data: (supplier) {
          if (supplier == null) {
            return const Center(
              child: Text('Supplier not found'),
            );
          }

          return _buildDetail(context, ref, supplier);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('Error: $error'),
        ),
      ),
    );
  }

  Widget _buildDetail(BuildContext context, WidgetRef ref, Supplier supplier) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Supplier info card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Basic Information',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  _InfoRow(
                    label: 'Name',
                    value: supplier.name,
                  ),
                  const SizedBox(height: 12),
                  if (supplier.phone != null)
                    _InfoRow(
                      label: 'Phone',
                      value: supplier.phone!,
                    ),
                  if (supplier.phone != null) const SizedBox(height: 12),
                  if (supplier.address != null)
                    _InfoRow(
                      label: 'Address',
                      value: supplier.address!,
                    ),
                  if (supplier.address != null) const SizedBox(height: 12),
                  if (supplier.notes != null)
                    _InfoRow(
                      label: 'Notes',
                      value: supplier.notes!,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Action buttons
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Edit Supplier'),
              onPressed: () {
                // TODO: Navigate to edit screen
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Edit functionality coming soon')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Information row widget
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
