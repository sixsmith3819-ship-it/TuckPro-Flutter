import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/logger.dart';
import '../models/expense_model.dart';
import '../models/expense_category.dart';
import '../providers/expense_provider.dart';

/// Screen for adding a new expense or editing an existing one
class AddExpenseScreen extends ConsumerStatefulWidget {
  final String userId; // Current user ID
  final Expense? expenseToEdit; // If provided, screen is in edit mode

  const AddExpenseScreen({
    Key? key,
    required this.userId,
    this.expenseToEdit,
  }) : super(key: key);

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late TextEditingController _descriptionController;

  ExpenseCategory _selectedCategory = ExpenseCategory.other;
  DateTime _selectedDate = DateTime.now();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _amountController = TextEditingController();
    _descriptionController = TextEditingController();
    
    // If editing, populate fields with existing data
    if (widget.expenseToEdit != null) {
      final expense = widget.expenseToEdit!;
      _titleController.text = expense.title;
      _amountController.text = expense.amount.toString();
      _descriptionController.text = expense.description ?? '';
      _selectedCategory = expense.category;
      _selectedDate = expense.expenseDate;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.expenseToEdit != null;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Expense' : 'Record Expense'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title field (required)
            TextField(
              controller: _titleController,
              enabled: !_isProcessing,
              decoration: InputDecoration(
                labelText: 'Expense Title *',
                hintText: 'e.g., Monthly Rent, Supply Purchase',
                prefixIcon: const Icon(Icons.receipt_long),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              maxLines: 1,
            ),
            const SizedBox(height: 16),

            // Category dropdown
            DropdownButtonFormField<ExpenseCategory>(
              value: _selectedCategory,
              decoration: InputDecoration(
                labelText: 'Category *',
                prefixIcon: const Icon(Icons.category),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: ExpenseCategory.getAllCategories().map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: category.color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(category.displayName),
                    ],
                  ),
                );
              }).toList(),
              onChanged: !_isProcessing
                  ? (value) {
                      setState(() => _selectedCategory = value ?? ExpenseCategory.other);
                    }
                  : null,
            ),
            const SizedBox(height: 16),

            // Amount field (required)
            TextField(
              controller: _amountController,
              enabled: !_isProcessing,
              decoration: InputDecoration(
                labelText: 'Amount *',
                hintText: '0.00',
                prefixIcon: const Icon(Icons.attach_money),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),

            // Date picker
            ListTile(
              enabled: !_isProcessing,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(DateFormat('MMM d, yyyy').format(_selectedDate)),
              trailing: const Icon(Icons.arrow_forward),
              onTap: !_isProcessing ? _pickDate : null,
            ),
            const SizedBox(height: 16),

            // Description field (optional)
            TextField(
              controller: _descriptionController,
              enabled: !_isProcessing,
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Additional details...',
                prefixIcon: const Icon(Icons.notes),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            // Action buttons
            SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isProcessing ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _saveExpense,
                      child: _isProcessing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(widget.expenseToEdit != null ? 'Update Expense' : 'Record Expense'),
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveExpense() async {
    final title = _titleController.text.trim();
    final amountStr = _amountController.text.trim();

    // Validation
    if (title.isEmpty) {
      _showError('Please enter an expense title');
      return;
    }

    if (amountStr.isEmpty) {
      _showError('Please enter an amount');
      return;
    }

    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) {
      _showError('Please enter a valid amount');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final repo = await ref.read(expenseRepositoryProvider.future);

      if (widget.expenseToEdit != null) {
        // Update existing expense
        final updatedExpense = widget.expenseToEdit!.copyWith(
          title: title,
          category: _selectedCategory,
          amount: amount,
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          expenseDate: _selectedDate,
        );

        await repo.updateExpense(updatedExpense);
      } else {
        // Create new expense
        await repo.createExpense(
          title: title,
          category: _selectedCategory,
          amount: amount,
          userId: widget.userId,
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          expenseDate: _selectedDate,
        );
      }

      ref.refreshExpenses();

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.expenseToEdit != null
                ? 'Expense updated successfully'
                : 'Expense recorded successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to save expense', e, stackTrace);
      if (mounted) {
        _showError('Error: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
