import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../repositories/product_repository.dart';
import '../repositories/category_repository.dart';
import '../providers/product_provider.dart';
import '../widgets/product_image_picker.dart';
import '../../../core/database/database_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/services/product_image_service.dart';
import '../../authentication/services/session_service.dart';

/// Product form screen for adding or editing products
class ProductFormScreen extends ConsumerStatefulWidget {
  final Product? product; // If null, it's add mode; if not null, it's edit mode

  const ProductFormScreen({
    Key? key,
    this.product,
  }) : super(key: key);

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _minStockController;
  late final TextEditingController _quantityController;

  String? _selectedCategoryId;
  File? _selectedImage;
  String? _selectedImagePath;
  bool _isLoading = false;
  String? _errorMessage;
  late ProductRepository _repository;
  late CategoryRepository _categoryRepository;
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _initializeRepository();
  }

  void _initializeControllers() {
    _nameController = TextEditingController(text: widget.product?.name ?? '');
    _sellingPriceController =
        TextEditingController(text: widget.product?.sellingPrice.toString() ?? '');
    _costPriceController =
        TextEditingController(text: widget.product?.costPrice.toString() ?? '');
    _minStockController =
        TextEditingController(text: widget.product?.minStockLevel.toString() ?? '');
    _quantityController =
        TextEditingController(text: widget.product?.quantity.toString() ?? '0');
    _selectedCategoryId = widget.product?.categoryId;
    _selectedImagePath = widget.product?.imagePath;
  }

  void _initializeRepository() async {
    try {
      final db = await DatabaseService().database;
      _repository = ProductRepository(db);
      _categoryRepository = CategoryRepository(db);
      
      // Load categories
      final categories = await _categoryRepository.getAllCategories();
      setState(() {
        _categories = categories;
        
        // If editing and no category selected, select first available
        if (_selectedCategoryId == null && _categories.isNotEmpty) {
          _selectedCategoryId = _categories.first.id;
        }
      });
    } catch (e) {
      AppLogger.error('Failed to initialize repository', e);
      _showError('Failed to initialize application');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sellingPriceController.dispose();
    _costPriceController.dispose();
    _minStockController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    setState(() {
      _errorMessage = message;
    });
  }

  void _clearError() {
    setState(() {
      _errorMessage = null;
    });
  }

  bool _validateForm() {
    _clearError();

    if (_nameController.text.trim().isEmpty) {
      _showError('Product name is required');
      return false;
    }

    if (_selectedCategoryId == null || _selectedCategoryId!.isEmpty) {
      _showError('Please select a category');
      return false;
    }

    if (_sellingPriceController.text.isEmpty) {
      _showError('Selling price is required');
      return false;
    }

    if (_costPriceController.text.isEmpty) {
      _showError('Cost price is required');
      return false;
    }

    if (_minStockController.text.isEmpty) {
      _showError('Minimum stock level is required');
      return false;
    }

    if (_quantityController.text.isEmpty) {
      _showError('Quantity is required');
      return false;
    }

    try {
      final selling = double.parse(_sellingPriceController.text);
      final cost = double.parse(_costPriceController.text);
      final minStock = double.parse(_minStockController.text);
      final quantity = double.parse(_quantityController.text);

      if (selling < 0) {
        _showError('Selling price cannot be negative');
        return false;
      }
      if (cost < 0) {
        _showError('Cost price cannot be negative');
        return false;
      }
      if (minStock < 0) {
        _showError('Minimum stock level cannot be negative');
        return false;
      }
      if (quantity < 0) {
        _showError('Quantity cannot be negative');
        return false;
      }
    } catch (e) {
      _showError('Please enter valid numbers for prices');
      return false;
    }

    return true;
  }

  Future<void> _onImageSelected(File? imageFile) async {
    if (imageFile != null) {
      setState(() {
        _selectedImage = imageFile;
      });
      
      // Compress and save the image
      final savedPath = await ProductImageService.compressAndSaveImage(
        imageFile: imageFile,
      );
      if (savedPath != null) {
        setState(() {
          _selectedImagePath = savedPath;
        });
      }
    }
  }

  Future<void> _onImageRemoved() async {
    setState(() {
      _selectedImage = null;
      _selectedImagePath = null;
    });
  }

  Future<void> _saveProduct() async {
    if (!_validateForm()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Record activity before saving to prevent timeout
      final sessionService = SessionService();
      sessionService.recordActivity();

      final name = _nameController.text.trim();
      final categoryId = _selectedCategoryId!;
      final sellingPrice = double.parse(_sellingPriceController.text);
      final costPrice = double.parse(_costPriceController.text);
      final minStock = double.parse(_minStockController.text);
      final quantity = double.parse(_quantityController.text);

      if (widget.product == null) {
        // Add mode
        await _repository.createProduct(
          name: name,
          categoryId: categoryId,
          sellingPrice: sellingPrice,
          costPrice: costPrice,
          minStockLevel: minStock,
          quantity: quantity,
          imagePath: _selectedImagePath,
        );

        // Record activity after successful save
        sessionService.recordActivity();

        // Refresh product list
        await ref.refresh(allProductsProvider.future);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$name added successfully with quantity $quantity'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        // Edit mode
        await _repository.updateProduct(
          productId: widget.product!.id,
          name: name,
          categoryId: categoryId,
          sellingPrice: sellingPrice,
          costPrice: costPrice,
          minStockLevel: minStock,
          quantity: quantity,
          imagePath: _selectedImagePath,
        );

        // Record activity after successful save
        sessionService.recordActivity();

        // Refresh product data
        await ref.refresh(singleProductProvider(widget.product!.id).future);
        await ref.refresh(allProductsProvider.future);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$name updated successfully'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context);
        }
      }
    } on ValidationException catch (e) {
      _showError(e.message);
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      _showError('Failed to save product: $e');
      AppLogger.error('Failed to save product', e);
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.product == null ? 'Add Product' : 'Edit Product',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
        ),
        backgroundColor: AppColors.primary,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error message
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    border: Border.all(
                      color: AppColors.error.withOpacity(0.3),
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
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
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Product image picker
              ProductImagePicker(
                productName: _nameController.text.isNotEmpty 
                    ? _nameController.text 
                    : 'Product',
                initialImage: _selectedImage,
                initialImagePath: _selectedImagePath,
                onImageSelected: _onImageSelected,
                onImageRemoved: _onImageRemoved,
              ),
              const SizedBox(height: 24),

              // Form fields
              _buildProductNameField(context),
              const SizedBox(height: 16),

              _buildCategorySelector(context),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _buildPriceField(
                      context,
                      'Selling Price',
                      _sellingPriceController,
                      AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPriceField(
                      context,
                      'Cost Price',
                      _costPriceController,
                      AppColors.info,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _buildQuantityField(
                context,
                'Minimum Stock Level',
                _minStockController,
                AppColors.primary,
              ),
              const SizedBox(height: 16),

              _buildQuantityField(
                context,
                'Initial Quantity',
                _quantityController,
                AppColors.warning,
              ),
              const SizedBox(height: 24),

              // Profit calculation preview
              _buildProfitPreview(context),
              const SizedBox(height: 24),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveProduct,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  AppColors.white,
                                ),
                              ),
                            )
                          : Text(widget.product == null ? 'Add Product' : 'Update Product'),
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

  Widget _buildProductNameField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Product Name',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          enabled: !_isLoading,
          decoration: InputDecoration(
            hintText: 'Enter product name',
            prefixIcon: const Icon(Icons.shopping_bag, color: AppColors.primary),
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
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.gray300),
            borderRadius: BorderRadius.circular(8),
            color: AppColors.gray50,
          ),
          child: _categories.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No categories available. Please create one first.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                )
              : DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedCategoryId,
                  hint: const Text('Select a category'),
                  underline: const SizedBox(),
                  onChanged: _isLoading
                      ? null
                      : (value) {
                          setState(() {
                            _selectedCategoryId = value;
                          });
                        },
                  items: _categories
                      .map((category) => DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          ))
                      .toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildPriceField(
    BuildContext context,
    String label,
    TextEditingController controller,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: !_isLoading,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: '0.00',
            prefixIcon: Icon(Icons.attach_money, color: color),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: color,
                width: 2,
              ),
            ),
            filled: true,
            fillColor: AppColors.gray50,
          ),
        ),
      ],
    );
  }

  Widget _buildQuantityField(
    BuildContext context,
    String label,
    TextEditingController controller,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: !_isLoading,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: '0',
            prefixIcon: Icon(Icons.inventory_2, color: color),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: color,
                width: 2,
              ),
            ),
            filled: true,
            fillColor: AppColors.gray50,
          ),
        ),
      ],
    );
  }

  Widget _buildProfitPreview(BuildContext context) {
    try {
      final selling = double.tryParse(_sellingPriceController.text) ?? 0;
      final cost = double.tryParse(_costPriceController.text) ?? 0;
      final profit = selling - cost;
      final margin = selling > 0 ? ((profit / selling) * 100) : 0;

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.success.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.success.withOpacity(0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profit Summary',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Profit per Unit:',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'USD${profit.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Profit Margin:',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${margin.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                ),
              ],
            ),
          ],
        ),
      );
    } catch (e) {
      return const SizedBox.shrink();
    }
  }
}
