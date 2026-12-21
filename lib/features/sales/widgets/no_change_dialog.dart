import 'package:flutter/material.dart';
import '../../../app/theme/colors.dart';
import '../models/left_change_model.dart';

/// Change handling option
enum ChangeHandlingOption {
  cashGiven,          // I had the cash, gave it
  partialCash,        // Partial cash given, rest pending
  customerLeft,       // Customer left money for later
}

/// Result from change transaction dialog
class NoChangeResult {
  final bool shouldProceed;
  final ChangeHandlingOption handlingOption;
  final double totalChangeNeeded;    // Total owed
  final double changeGiven;          // Amount given to customer
  final double changePending;        // Amount still owed
  final ChangeType? changeType;
  final ChangeStatus status;
  final String? notes;

  const NoChangeResult({
    required this.shouldProceed,
    required this.handlingOption,
    required this.totalChangeNeeded,
    required this.changeGiven,
    required this.changePending,
    this.changeType,
    required this.status,
    this.notes,
  });
}

/// Dialog for recording all change transactions (not just exceptions)
class ChangeTransactionDialog extends StatefulWidget {
  final double changeNeeded;
  final double cashAvailable;

  const ChangeTransactionDialog({
    Key? key,
    required this.changeNeeded,
    required this.cashAvailable,
  }) : super(key: key);

  @override
  State<ChangeTransactionDialog> createState() =>
      _ChangeTransactionDialogState();
}

class _ChangeTransactionDialogState extends State<ChangeTransactionDialog> {
  late ChangeHandlingOption _selectedOption;
  late TextEditingController _notesController;
  late TextEditingController _partialCashController;

  @override
  void initState() {
    super.initState();
    _selectedOption = ChangeHandlingOption.cashGiven;
    _notesController = TextEditingController();
    _partialCashController =
        TextEditingController(text: widget.cashAvailable.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _notesController.dispose();
    _partialCashController.dispose();
    super.dispose();
  }

  double get _changeGivenForOption {
    switch (_selectedOption) {
      case ChangeHandlingOption.cashGiven:
        return widget.changeNeeded;
      case ChangeHandlingOption.partialCash:
        return double.tryParse(_partialCashController.text) ?? 0;
      case ChangeHandlingOption.customerLeft:
        return 0;
    }
  }

  double get _changePendingForOption {
    switch (_selectedOption) {
      case ChangeHandlingOption.cashGiven:
        return 0;
      case ChangeHandlingOption.partialCash:
        return widget.changeNeeded - _changeGivenForOption;
      case ChangeHandlingOption.customerLeft:
        return widget.changeNeeded;
    }
  }

  ChangeStatus get _statusForOption {
    switch (_selectedOption) {
      case ChangeHandlingOption.cashGiven:
        return ChangeStatus.completed;
      case ChangeHandlingOption.partialCash:
        return ChangeStatus.partial;
      case ChangeHandlingOption.customerLeft:
        return ChangeStatus.pending;
    }
  }

  ChangeType? get _changeTypeForOption {
    switch (_selectedOption) {
      case ChangeHandlingOption.cashGiven:
        return ChangeType.cash;
      case ChangeHandlingOption.partialCash:
        return ChangeType.cash;
      case ChangeHandlingOption.customerLeft:
        return ChangeType.cash;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record Change Transaction'),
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
              label: 'Total Change',
              value: '\$${widget.changeNeeded.toStringAsFixed(2)}',
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            _buildInfoBox(
              label: 'Available Cash',
              value: '\$${widget.cashAvailable.toStringAsFixed(2)}',
              color: widget.cashAvailable >= widget.changeNeeded
                  ? AppColors.success
                  : AppColors.warning,
            ),
            const SizedBox(height: 20),

            // Options
            Text(
              'How was change handled?',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: 12),

            // Option 1: I Had the Cash
            _buildOption(
              title: 'I Had the Cash',
              subtitle: 'Gave full \$${widget.changeNeeded.toStringAsFixed(2)}',
              isSelected: _selectedOption == ChangeHandlingOption.cashGiven,
              onTap: () {
                setState(() => _selectedOption =
                    ChangeHandlingOption.cashGiven);
              },
            ),
            const SizedBox(height: 10),

            // Option 2: Partial Cash
            _buildOption(
              title: 'Partial Cash',
              subtitle: 'Give what I have, rest later',
              isSelected: _selectedOption == ChangeHandlingOption.partialCash,
              onTap: () {
                setState(() =>
                    _selectedOption = ChangeHandlingOption.partialCash);
              },
            ),
            if (_selectedOption == ChangeHandlingOption.partialCash) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _partialCashController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Cash given now',
                        prefixText: '\$ ',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pending',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            '\$${_changePendingForOption.toStringAsFixed(2)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),

            // Option 3: Customer Left Change
            _buildOption(
              title: 'Customer Left Change',
              subtitle: 'Customer leaves money for later',
              isSelected:
                  _selectedOption == ChangeHandlingOption.customerLeft,
              onTap: () {
                setState(() =>
                    _selectedOption = ChangeHandlingOption.customerLeft);
              },
            ),
            const SizedBox(height: 20),

            // Notes field (always show)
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
                hintText: 'e.g., Will give rest next week...',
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
            Navigator.pop(
              context,
              NoChangeResult(
                shouldProceed: true,
                handlingOption: _selectedOption,
                totalChangeNeeded: widget.changeNeeded,
                changeGiven: _changeGivenForOption,
                changePending: _changePendingForOption,
                changeType: _changeTypeForOption,
                status: _statusForOption,
                notes: _notesController.text.isNotEmpty
                    ? _notesController.text
                    : null,
              ),
            );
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
