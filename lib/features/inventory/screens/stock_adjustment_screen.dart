import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../products/models/product_model.dart';
import '../../products/providers/product_provider.dart';
import '../models/stock_movement_model.dart';
import '../providers/inventory_provider.dart';
import '../repositories/inventory_repository.dart';

/// Stock adjustment screen
class StockAdjustmentScreen extends ConsumerStatefulWidget {
  const StockAdjustmentScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<StockAdjustmentScreen> createState() =>
      _StockAdjustmentScreenState();
}

class _StockAdjustmentScreenState extends ConsumerState<StockAdjustmentScreen> {
  late final TextEditingController _quantityController;
  late final TextEditingController _notesController;
  late final GlobalKey<FormState> _formKey;

  Product? _selectedProduct;
  StockMovementReason _selectedReason = StockMovementReason.adjustment;
  bool _isLoading = false;
  String? _errorMessage;
  String _adjustmentType = 'add'; // 'add' or 'set'

  @override
  void initState() {
    super.initState();
    _formKey = GlobalKey<FormState>();
    _quantityController = TextEditingController();
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allProductsAsync = ref.watch(allProductsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Adjust Stock'), elevation: 0),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Selection
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Product *',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    allProductsAsync.when(
                      data: (products) =>
                          _buildProductDropdown(context, products),
                      loading: () => const CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                      error: (error, stack) => Text('Error: $error'),
                    ),
                  ],
                ),
              ),

              // Current Stock Display
              if (_selectedProduct != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.info.withValues(alpha: 0.3),
                    ),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Current Stock:',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        _selectedProduct!.quantity.toStringAsFixed(1),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ),

              // Adjustment Type Selection
              if (_selectedProduct != null) ...[
                Text(
                  'Adjustment Type',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildTypeButton('Add Stock', 'add')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildTypeButton('Set Exact Level', 'set')),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // Adjustment Reason
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reason *',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildReasonDropdown(context),
                  ],
                ),
              ),

              // Form
              _buildForm(context),
              const SizedBox(height: 24),

              // Error Message
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    border: Border.all(color: AppColors.error),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SizedBox(
                    width: 150,
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gray200,
                        foregroundColor: AppColors.textPrimary,
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.white,
                                ),
                              ),
                            )
                          : const Text('Save Adjustment'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductDropdown(BuildContext context, List<Product> products) {
    return DropdownButtonFormField<Product>(
      value: _selectedProduct,
      items: products
          .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedProduct = value;
          _quantityController.clear();
        });
      },
      decoration: InputDecoration(
        hintText: 'Choose a product',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        filled: true,
        fillColor: AppColors.gray50,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
      validator: (value) {
        if (value == null) {
          return 'Please select a product';
        }
        return null;
      },
    );
  }

  Widget _buildReasonDropdown(BuildContext context) {
    return DropdownButtonFormField<StockMovementReason>(
      value: _selectedReason,
      items: StockMovementReason.values
          .map(
            (reason) => DropdownMenuItem(
              value: reason,
              child: Text(reason.displayName),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedReason = value;
          });
        }
      },
      decoration: InputDecoration(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        filled: true,
        fillColor: AppColors.gray50,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildTypeButton(String label, String type) {
    final isSelected = _adjustmentType == type;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _adjustmentType = type;
          _quantityController.clear();
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? AppColors.primary : AppColors.gray200,
        foregroundColor: isSelected ? AppColors.white : AppColors.textPrimary,
      ),
      child: Text(label),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quantity
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _adjustmentType == 'add'
                      ? 'Quantity to Add *'
                      : 'Set Quantity to *',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _quantityController,
                  decoration: InputDecoration(
                    hintText: 'Enter quantity',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: AppColors.gray50,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Quantity is required';
                    }
                    try {
                      final qty = double.parse(value);
                      if (qty <= 0) {
                        return 'Quantity must be positive';
                      }
                      if (_adjustmentType == 'set' &&
                          _selectedProduct != null) {
                        // For set, any positive is valid
                      }
                    } catch (e) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                  enabled: !_isLoading && _selectedProduct != null,
                ),
              ],
            ),
          ),

          // Notes (optional)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notes (Optional)',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    hintText: 'Add notes about this adjustment',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: AppColors.gray50,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  maxLines: 3,
                  maxLength: 200,
                  enabled: !_isLoading,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate() || _selectedProduct == null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      AppLogger.info('Getting inventory repository...');

      // Ensure repo is initialized with proper error handling
      late InventoryRepository repo;
      try {
        repo = await ref.read(inventoryRepositoryProvider.future);
      } catch (e) {
        AppLogger.error('Failed to initialize inventory repository', e);
        throw Exception('Database connection failed. Please try again.');
      }

      if (repo == null) {
        throw Exception('Failed to initialize inventory repository');
      }

      final quantity = double.parse(_quantityController.text.trim());
      final notes = _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim();

      AppLogger.info(
        'Processing adjustment: type=$_adjustmentType, qty=$quantity, productId=${_selectedProduct!.id}',
      );

      try {
        if (_adjustmentType == 'add') {
          // Add quantity
          await repo.recordInbound(
            productId: _selectedProduct!.id,
            quantity: quantity,
            reason: _selectedReason,
            userId: currentUser.id,
            notes: notes,
          );
        } else {
          // Set exact quantity
          await repo.setStockLevel(
            productId: _selectedProduct!.id,
            newQuantity: quantity,
            userId: currentUser.id,
            notes: notes,
          );
        }

        AppLogger.info('Stock adjustment saved successfully');

        // Refresh inventory data
        ref.invalidate(latestMovementsProvider);
        ref.invalidate(movementStatsProvider);

        if (!mounted) return;

        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _adjustmentType == 'add'
                  ? 'Added $quantity units successfully'
                  : 'Stock set to $quantity units successfully',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 2),
          ),
        );
      } on ValidationException catch (e) {
        AppLogger.warning('Validation error: ${e.message}');
        setState(() {
          _errorMessage = 'Validation error: ${e.message}';
          _isLoading = false;
        });
      } catch (e, stackTrace) {
        AppLogger.error('Failed to save adjustment', e, stackTrace);
        setState(() {
          _errorMessage = 'Failed to save adjustment: ${e.toString()}';
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error in adjustment handler', e, stackTrace);
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
        _isLoading = false;
      });
    }
  }
}
