import 'dart:io';
import 'package:flutter/material.dart';
import '../../../app/theme/colors.dart';
import '../../../core/helpers/currency_helper.dart';
import '../../../core/services/product_image_service.dart';
import '../../products/models/product_model.dart';

/// Product card widget for POS grid display
/// Shows product image/placeholder with name and price
class ProductGridCard extends StatefulWidget {
  final Product product;
  final VoidCallback onTap;
  final bool isSelected;

  const ProductGridCard({
    Key? key,
    required this.product,
    required this.onTap,
    this.isSelected = false,
  }) : super(key: key);

  @override
  State<ProductGridCard> createState() => _ProductGridCardState();
}

class _ProductGridCardState extends State<ProductGridCard> {
  late Future<String?> _imagePathFuture;

  @override
  void initState() {
    super.initState();
    _imagePathFuture = ProductImageService.getFullImagePath(widget.product.imagePath);
  }

  String _getPlaceholderInitials() {
    final words = widget.product.name.split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return widget.product.name.substring(0, 2).toUpperCase();
  }

  Color _getPlaceholderColor() {
    // Generate a consistent color based on product name
    final hash = widget.product.name.hashCode;
    final colors = [
      AppColors.primary,
      AppColors.success,
      AppColors.info,
      AppColors.warning,
      AppColors.danger,
    ];
    return colors[hash.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: widget.isSelected ? AppColors.primary : AppColors.gray300,
            width: widget.isSelected ? 2 : 1.5,
          ),
          color: widget.isSelected ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
          boxShadow: widget.isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    spreadRadius: 0,
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image or Placeholder
            Expanded(
              flex: 3,
              child: FutureBuilder<String?>(
                future: _imagePathFuture,
                builder: (context, snapshot) {
                  // If we have a valid image path
                  if (snapshot.connectionState == ConnectionState.done &&
                      snapshot.hasData &&
                      snapshot.data != null) {
                    return ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(10),
                        topRight: Radius.circular(10),
                      ),
                      child: Image.file(
                        File(snapshot.data!),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildPlaceholder();
                        },
                      ),
                    );
                  }

                  // Loading state
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      color: AppColors.gray100,
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primary.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  // No image or error - show placeholder
                  return _buildPlaceholder();
                },
              ),
            ),

            // Product Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Product name
                    Text(
                      widget.product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                    ),

                    // Price and stock status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Price
                        Expanded(
                          child: Text(
                            CurrencyHelper.formatPrice(widget.product.sellingPrice),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  fontSize: 12,
                                ),
                          ),
                        ),
                        const SizedBox(width: 4),

                        // Stock indicator
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: widget.product.isOutOfStock
                                ? AppColors.danger.withValues(alpha: 0.1)
                                : widget.product.isLowStock
                                    ? AppColors.warning.withValues(alpha: 0.1)
                                    : AppColors.success.withValues(alpha: 0.1),
                          ),
                          child: Text(
                            widget.product.quantity.toInt().toString(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: widget.product.isOutOfStock
                                      ? AppColors.danger
                                      : widget.product.isLowStock
                                          ? AppColors.warning
                                          : AppColors.success,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build placeholder widget when no image available
  Widget _buildPlaceholder() {
    final bgColor = _getPlaceholderColor();
    final initials = _getPlaceholderInitials();

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(10),
        topRight: Radius.circular(10),
      ),
      child: Container(
        color: bgColor.withValues(alpha: 0.15),
        child: Center(
          child: Text(
            initials,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: bgColor,
                  letterSpacing: 1,
                ),
          ),
        ),
      ),
    );
  }
}
