import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../app/theme/colors.dart';
import '../../../core/services/image_service.dart';
import '../../authentication/providers/auth_provider.dart';

/// Widget for picking and uploading profile picture
class ProfilePicturePicker extends ConsumerStatefulWidget {
  final Function(String picturePath)? onPictureSelected;
  final double size;

  const ProfilePicturePicker({
    Key? key,
    this.onPictureSelected,
    this.size = 100,
  }) : super(key: key);

  @override
  ConsumerState<ProfilePicturePicker> createState() =>
      _ProfilePicturePickerState();
}

class _ProfilePicturePickerState extends ConsumerState<ProfilePicturePicker> {
  bool _isLoading = false;

  Future<void> _pickImage(ImageSource source) async {
    final currentUser = ref.read(currentUserProvider);
    
    if (currentUser == null) {
      _showError('User not found');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final imageService = ImageService();
      final picturePath = await imageService.pickAndSaveProfilePicture(
        userId: currentUser.id,
        source: source,
      );

      if (picturePath != null) {
        // Update user in auth provider
        final authNotifier = ref.read(authStateProvider.notifier);
        await authNotifier.updateUserProfilePicture(currentUser.id, picturePath);

        // Callback to parent
        widget.onPictureSelected?.call(picturePath);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Profile picture updated successfully'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    } catch (e) {
      _showError('Failed to upload profile picture: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Profile Picture'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: const Text('Select image source:'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _pickImage(ImageSource.gallery);
            },
            child: const Text('Gallery'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _pickImage(ImageSource.camera);
            },
            child: const Text('Camera'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider);

    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        // Profile picture or placeholder
        Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.1),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                )
              : _buildProfilePicture(currentUser),
        ),
        // Upload button overlay
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _isLoading ? null : _showImageSourceDialog,
              borderRadius: BorderRadius.circular(18),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: AppColors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfilePicture(currentUser) {
    if (currentUser == null) {
      return _buildPlaceholder();
    }

    if (currentUser.hasProfilePicture) {
      return ClipOval(
        child: Image.file(
          File(currentUser.profilePicturePath),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildPlaceholder();
          },
        ),
      );
    }

    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    final currentUser = ref.watch(currentUserProvider);
    final initials = currentUser?.name[0].toUpperCase() ?? '?';

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.success,
          ],
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w900,
              ),
        ),
      ),
    );
  }
}
