import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../../../app/theme/colors.dart';
import '../../../core/utils/logger.dart';
import '../../../core/services/product_image_service.dart';

typedef ImagePickerCallback = Future<void> Function(File? imageFile);

/// Reusable product image picker widget
/// Allows capturing photo or selecting from gallery with optional cropping
class ProductImagePicker extends StatefulWidget {
  final String productName;
  final File? initialImage;
  final String? initialImagePath;
  final ImagePickerCallback onImageSelected;
  final VoidCallback? onImageRemoved;

  const ProductImagePicker({
    Key? key,
    required this.productName,
    this.initialImage,
    this.initialImagePath,
    required this.onImageSelected,
    this.onImageRemoved,
  }) : super(key: key);

  @override
  State<ProductImagePicker> createState() => _ProductImagePickerState();
}

class _ProductImagePickerState extends State<ProductImagePicker> {
  late File? _selectedImage;
  late String? _selectedImagePath;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedImage = widget.initialImage;
    _selectedImagePath = widget.initialImagePath;
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      setState(() => _isLoading = true);

      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Crop the image to 1:1 aspect ratio
        final croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop Product Image',
              toolbarColor: AppColors.primary,
              toolbarWidgetColor: Colors.white,
              lockAspectRatio: true,
              showCropGrid: true,
            ),
            IOSUiSettings(
              title: 'Crop Product Image',
              aspectRatioLockEnabled: true,
              resetButtonHidden: false,
              rotateButtonsHidden: false,
            ),
          ],
        );

        if (croppedFile != null) {
          setState(() {
            _selectedImage = File(croppedFile.path);
            _selectedImagePath = null; // Clear old path since we have new image
          });

          // Compress and save the image
          await widget.onImageSelected(_selectedImage);
        }
      }
    } catch (e) {
      AppLogger.error('[ProductImagePicker] Error picking image', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting image: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _removeImage() async {
    // Delete the saved image if it exists
    if (_selectedImagePath != null) {
      await ProductImageService.deleteImage(_selectedImagePath);
    }

    setState(() {
      _selectedImage = null;
      _selectedImagePath = null;
    });

    widget.onImageRemoved?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Text(
          'Product Image (Optional)',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 12),

        // Image preview or placeholder
        Container(
          width: double.infinity,
          height: 200,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.gray300, width: 1.5),
            borderRadius: BorderRadius.circular(12),
            color: AppColors.gray100,
          ),
          child: _selectedImage != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        _selectedImage!,
                        fit: BoxFit.cover,
                      ),
                    ),
                    // Overlay with action buttons
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Row(
                        children: [
                          // Retake button
                          FloatingActionButton.small(
                            heroTag: 'retake_${widget.productName}',
                            backgroundColor: AppColors.primary,
                            child: const Icon(Icons.refresh),
                            onPressed: _isLoading
                                ? null
                                : () => _pickImage(ImageSource.camera),
                          ),
                          const SizedBox(width: 8),
                          // Remove button
                          FloatingActionButton.small(
                            heroTag: 'remove_${widget.productName}',
                            backgroundColor: AppColors.danger,
                            child: const Icon(Icons.delete),
                            onPressed: _isLoading ? null : _removeImage,
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image_outlined,
                      size: 48,
                      color: AppColors.gray400,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No image selected',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap a button below to add one',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.gray500,
                          ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),

        // Action buttons
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Take Photo'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Choose'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.info,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                ),
              ),
            ),
          ],
        ),

        // Info text
        const SizedBox(height: 8),
        Text(
          '• Image will be cropped to square format\n• Max size: 50KB (auto-compressed)\n• Optional - product will work without an image',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.gray600,
                height: 1.5,
              ),
        ),
      ],
    );
  }
}
