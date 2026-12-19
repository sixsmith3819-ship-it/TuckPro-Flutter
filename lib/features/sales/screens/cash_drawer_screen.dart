import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../core/utils/logger.dart';

/// Cash Drawer Screen
/// Allows employees to manage cash drawer operations
class CashDrawerScreen extends ConsumerStatefulWidget {
  const CashDrawerScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<CashDrawerScreen> createState() => _CashDrawerScreenState();
}

class _CashDrawerScreenState extends ConsumerState<CashDrawerScreen> {
  late TextEditingController _amountController;
  String _selectedOperation = 'check'; // check, in, out
  bool _isProcessing = false;
  List<CashDrawerEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _loadEntries();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _loadEntries() {
    // For now, initialize with sample entries
    setState(() {
      _entries = [
        CashDrawerEntry(
          operation: 'Opening',
          amount: 1000,
          timestamp: DateTime.now().subtract(const Duration(hours: 8)),
          description: 'Starting cash balance',
        ),
      ];
    });
  }

  Future<void> _performOperation() async {
    if (_selectedOperation != 'check' && _amountController.text.isEmpty) {
      _showError('Please enter an amount');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final amount = _selectedOperation == 'check'
          ? 0.0
          : double.tryParse(_amountController.text) ?? 0.0;

      final operationLabel = _selectedOperation == 'in'
          ? 'Cash In'
          : _selectedOperation == 'out'
              ? 'Cash Out'
              : 'Cash Check';

      final newEntry = CashDrawerEntry(
        operation: operationLabel,
        amount: amount,
        timestamp: DateTime.now(),
        description: _getDescription(),
      );

      setState(() {
        _entries.add(newEntry);
      });

      _amountController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$operationLabel recorded successfully'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }

      AppLogger.info('Cash drawer operation: $operationLabel - Amount: $amount');
    } catch (e) {
      _showError('Failed to process operation: $e');
      AppLogger.error('Cash drawer operation failed', e);
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  String _getDescription() {
    switch (_selectedOperation) {
      case 'in':
        return 'Money added to drawer';
      case 'out':
        return 'Money removed from drawer';
      default:
        return 'Drawer balance check';
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  double get _totalCash {
    double total = 0;
    for (final entry in _entries) {
      if (entry.operation == 'Opening' || entry.operation == 'Cash In') {
        total += entry.amount;
      } else if (entry.operation == 'Cash Out') {
        total -= entry.amount;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Cash Drawer',
          style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.warning,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Current balance card
              _buildBalanceCard(context),
              const SizedBox(height: 24),

              // Operation selector
              _buildOperationSelector(context),
              const SizedBox(height: 16),

              // Amount input (if not check)
              if (_selectedOperation != 'check') ...[
                _buildAmountInput(context),
                const SizedBox(height: 20),
              ],

              // Action button
              _buildActionButton(context),
              const SizedBox(height: 32),

              // History section
              _buildHistorySection(context),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.warning,
            AppColors.warning.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.warning.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.savings_rounded,
                  color: AppColors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Balance',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '\$${_totalCash.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOperationSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Operation',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildOperationButton(
                context,
                'Check',
                'check',
                Icons.search_rounded,
                AppColors.info,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildOperationButton(
                context,
                'Cash In',
                'in',
                Icons.trending_up_rounded,
                AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildOperationButton(
                context,
                'Cash Out',
                'out',
                Icons.trending_down_rounded,
                AppColors.error,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOperationButton(
    BuildContext context,
    String label,
    String operation,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedOperation == operation;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedOperation = operation;
          });
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.15) : AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? color : color.withValues(alpha: 0.2),
              width: isSelected ? 2 : 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: color,
                size: 24,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmountInput(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amount',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          enabled: !_isProcessing,
          decoration: InputDecoration(
            prefixText: '\$ ',
            hintText: '0.00',
            hintStyle: TextStyle(color: AppColors.gray400),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.gray300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.gray300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            filled: true,
            fillColor: AppColors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }

  Widget _buildActionButton(BuildContext context) {
    final buttonColor = _selectedOperation == 'in'
        ? AppColors.success
        : _selectedOperation == 'out'
            ? AppColors.error
            : AppColors.info;

    final buttonLabel = _selectedOperation == 'in'
        ? 'Record Cash In'
        : _selectedOperation == 'out'
            ? 'Record Cash Out'
            : 'Check Balance';

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _isProcessing ? null : _performOperation,
        icon: _isProcessing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(AppColors.white),
                ),
              )
            : Icon(
                _selectedOperation == 'in'
                    ? Icons.add_rounded
                    : _selectedOperation == 'out'
                        ? Icons.remove_rounded
                        : Icons.check_rounded,
              ),
        label: Text(
          buttonLabel,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: AppColors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildHistorySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Transaction History',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
            ),
            if (_entries.length > 1)
              TextButton(
                onPressed: () {
                  setState(() {
                    _entries.clear();
                    _loadEntries();
                  });
                },
                child: const Text(
                  'Clear',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gray200),
          ),
          child: _entries.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No transactions yet',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _entries.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 0,
                    color: AppColors.gray100,
                  ),
                  itemBuilder: (context, index) =>
                      _buildTransactionTile(context, _entries[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildTransactionTile(BuildContext context, CashDrawerEntry entry) {
    final isIncome = entry.operation == 'Opening' || entry.operation == 'Cash In';
    final amountColor = isIncome ? AppColors.success : AppColors.error;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: amountColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              entry.operation == 'Opening'
                  ? Icons.attach_money_rounded
                  : isIncome
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
              color: amountColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.operation,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.description,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}\$${entry.amount.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: amountColor,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                _formatTime(entry.timestamp),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

/// Cash drawer entry model
class CashDrawerEntry {
  final String operation;
  final double amount;
  final DateTime timestamp;
  final String description;

  CashDrawerEntry({
    required this.operation,
    required this.amount,
    required this.timestamp,
    required this.description,
  });
}
