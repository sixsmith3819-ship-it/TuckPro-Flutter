import 'package:flutter/material.dart';
import '../../../app/theme/colors.dart';
import '../models/left_change_model.dart';

/// Change handling option
enum ChangeHandlingOption {
  leaveChange,     // No action needed, change is available
  leaveCash,       // Customer leaves cash as change
  leaveProducts,   // Customer leaves products as change
}

/// Result from no change dialog
class NoChangeResult {
  final bool shouldProceed;
  final ChangeHandlingOption handlingOption;
  final ChangeType? changeType;
  final double amountLeft;
  final String? notes;

  const NoChangeResult({
    required this.shouldProceed,
    required this.handlingOption,
    this.changeType,
    required this.amountLeft,
    this.notes,
  });
}

/// Dialog shown when there's insufficient change available
class NoChangeDialog extends StatefulWidget {
  final double changeNeeded;
  final double cashAvailable;

  const NoChangeDialog({
    Key? key,
    required this.changeNeeded,
    required this.cashAvailable,
  }) : super(key: key);

  @override
  State<NoChangeDialog> createState() => _NoChangeDialogState();
}

class _NoChangeDialogState extends State<NoChangeDialog> {
  late ChangeHandlingOption _selectedOption;
  late ChangeType _selectedType;
  late TextEditingController _notesController;
  late double _amountLeft;

  @override
  void initState() {
    super.initState();
    _selectedOption = ChangeHandlingOption.leaveChange;
    _selectedType = ChangeType.cash;
    _notesController = TextEditingController();
    _amountLeft = widget.changeNeeded - widget.cashAvailable;
    if (widget.cashAvailable <= 0) {
      _amountLeft = widget.changeNeeded;
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shortfall = widget.changeNeeded - widget.cashAvailable;

    return AlertDialog(
      title: const Text('Insufficient Change'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info boxes
            _buildInfoBox(
              label: 'Change Needed',
              value: '\$${widget.changeNeeded.toStringAsFixed(2)}',
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            _buildInfoBox(
              label: 'Cash Available',
              value: '\$${widget.cashAvailable.toStringAsFixed(2)}',
              color: AppColors.info,
            ),
            const SizedBox(height: 12),
            _buildInfoBox(
              label: 'Shortfall',
              value: '\$${shortfall.toStringAsFixed(2)}',
              color: AppColors.warning,
            ),
            const SizedBox(height: 20),

            // Options
            Text(
              'What will the customer do?',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: 12),

            // Option 1: Change Available
            _buildOption(
              title: 'Change Available',
              subtitle: 'You have enough change, provide \$${shortfall.toStringAsFixed(2)}',
              isSelected: _selectedOption == ChangeHandlingOption.leaveChange,
              onTap: () {
                setState(() {
                  _selectedOption = ChangeHandlingOption.leaveChange;
                  _amountLeft = 0;
                });
              },
            ),
            const SizedBox(height: 10),

            // Option 2: Leave Cash
            _buildOption(
              title: 'Leave Cash',
              subtitle: 'Customer leaves the full \$${shortfall.toStringAsFixed(2)}',
              isSelected: _selectedOption == ChangeHandlingOption.leaveCash,
              onTap: () {
                setState(() {
                  _selectedOption = ChangeHandlingOption.leaveCash;
                  _selectedType = ChangeType.cash;
                  _amountLeft = widget.changeNeeded;
                });
              },
            ),
            const SizedBox(height: 10),

            // Option 3: Leave Products
            _buildOption(
              title: 'Leave Products',
              subtitle: 'Customer leaves products as change instead',
              isSelected: _selectedOption == ChangeHandlingOption.leaveProducts,
              onTap: () {
                setState(() {
                  _selectedOption = ChangeHandlingOption.leaveProducts;
                  _selectedType = ChangeType.product;
                  _amountLeft = shortfall;
                });
              },
            ),
            const SizedBox(height: 20),

            // Notes field (only show if not "Change Available")
            if (_selectedOption != ChangeHandlingOption.leaveChange) ...[
              Text(
                'Notes (optional)',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'e.g., Customer will pay tomorrow...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: AppColors.gray300,
                    ),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.success,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            // If "Change Available" is selected, just complete the sale with no record
            if (_selectedOption == ChangeHandlingOption.leaveChange) {
              Navigator.pop(
                context,
                NoChangeResult(
                  shouldProceed: true,
                  handlingOption: ChangeHandlingOption.leaveChange,
                  changeType: null,
                  amountLeft: 0,
                  notes: null,
                ),
              );
            } else {
              // For leave cash or leave products, record the transaction
              Navigator.pop(
                context,
                NoChangeResult(
                  shouldProceed: true,
                  handlingOption: _selectedOption,
                  changeType: _selectedType,
                  amountLeft: _amountLeft,
                  notes: _notesController.text.isNotEmpty
                      ? _notesController.text
                      : null,
                ),
              );
            }
          },
          child: const Text('Complete Sale'),
        ),
      ],
    );
  }

  Widget _buildInfoBox({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.gray300,
            width: isSelected ? 2 : 1.5,
          ),
          borderRadius: BorderRadius.circular(10),
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            Checkbox(
              value: isSelected,
              onChanged: (_) => onTap(),
              activeColor: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
