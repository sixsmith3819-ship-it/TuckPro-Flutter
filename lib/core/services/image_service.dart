import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../utils/logger.dart';

/// Service for handling image picking, cropping, and compression
class ImageService {
  static final ImageService _instance = ImageService._internal();
  static const String _profilePicturesDir = 'profile_pictures';
  static const int _maxImageSize = 500000; // 500KB max size
  static const int _imageQuality = 85; // JPEG quality 0-100

  ImageService._internal();

  factory ImageService() {
    return _instance;
  }

  static ImageService get instance => _instance;

  /// Get profile pictures directory
  Future<Directory> _getProfilePicturesDirectory() async {
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final profileDir = Directory('${appDocDir.path}/$_profilePicturesDir');

      if (!await profileDir.exists()) {
        await profileDir.create(recursive: true);
        AppLogger.info('Profile pictures directory created');
      }

      return profileDir;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get profile pictures directory', e, stackTrace);
      rethrow;
    }
  }

  /// Pick an image from camera or gallery
  /// Returns the compressed and saved image file path
  Future<String?> pickAndSaveProfilePicture({
    required String userId,
    required ImageSource source,
  }) async {
    try {
      final picker = ImagePicker();
      
      // Pick image
      final pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 85, // Compress while picking
      );

      if (pickedFile == null) {
        AppLogger.info('No image selected');
        return null;
      }

      AppLogger.info('Image picked from ${source.name}');

      // Read the picked image
      final imageFile = File(pickedFile.path);
      
      // Read image bytes
      final imageBytes = await imageFile.readAsBytes();

      // Decode image
      final image = img.decodeImage(imageBytes);
      
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Crop to square (use smaller dimension)
      final size = image.width < image.height ? image.width : image.height;
      final startX = (image.width - size) ~/ 2;
      final startY = (image.height - size) ~/ 2;

      final croppedImage = img.copyCrop(
        image,
        x: startX,
        y: startY,
        width: size,
        height: size,
      );

      AppLogger.info('Image cropped to square: ${size}x${size}');

      // Compress image
      final compressedBytes = img.encodeJpg(croppedImage, quality: _imageQuality);

      // Check file size
      if (compressedBytes.length > _maxImageSize) {
        AppLogger.warning(
          'Compressed image size (${compressedBytes.length} bytes) exceeds max (${_maxImageSize} bytes)',
        );
      }

      // Get profile pictures directory
      final profileDir = await _getProfilePicturesDirectory();

      // Create filename based on user ID
      final fileName = '$userId.jpg';
      final filePath = '${profileDir.path}/$fileName';

      // Delete old picture if exists
      final oldFile = File(filePath);
      if (await oldFile.exists()) {
        await oldFile.delete();
        AppLogger.info('Old profile picture deleted for user: $userId');
      }

      // Save compressed image
      final savedFile = File(filePath);
      await savedFile.writeAsBytes(compressedBytes);

      AppLogger.info(
        'Profile picture saved for user $userId: $filePath (${compressedBytes.length} bytes)',
      );

      return filePath;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to pick and save profile picture', e, stackTrace);
      return null;
    }
  }

  /// Get profile picture file for a user
  Future<File?> getProfilePicture(String userId) async {
    try {
      final profileDir = await _getProfilePicturesDirectory();
      final filePath = '${profileDir.path}/$userId.jpg';
      final file = File(filePath);

      if (await file.exists()) {
        return file;
      }

      return null;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get profile picture', e, stackTrace);
      return null;
    }
  }

  /// Delete profile picture for a user
  Future<bool> deleteProfilePicture(String userId) async {
    try {
      final profileDir = await _getProfilePicturesDirectory();
      final filePath = '${profileDir.path}/$userId.jpg';
      final file = File(filePath);

      if (await file.exists()) {
        await file.delete();
        AppLogger.info('Profile picture deleted for user: $userId');
        return true;
      }

      return false;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete profile picture', e, stackTrace);
      return false;
    }
  }

  /// Check if user has profile picture
  Future<bool> hasProfilePicture(String userId) async {
    try {
      final file = await getProfilePicture(userId);
      return file != null;
    } catch (e) {
      AppLogger.error('Failed to check profile picture', e);
      return false;
    }
  }

  /// Get profile picture as Image widget (with error handling)
  Widget getProfilePictureImage(
    String? picturePath, {
    double size = 60,
    BoxFit fit = BoxFit.cover,
    Widget? errorWidget,
  }) {
    if (picturePath == null || picturePath.isEmpty) {
      return errorWidget ?? _buildPlaceholder(size);
    }

    return ClipOval(
      child: Image.file(
        File(picturePath),
        width: size,
        height: size,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return errorWidget ?? _buildPlaceholder(size);
        },
      ),
    );
  }

  /// Build placeholder widget
  Widget _buildPlaceholder(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.grey[300],
      ),
      child: Center(
        child: Icon(
          Icons.person,
          size: size * 0.6,
          color: Colors.grey[600],
        ),
      ),
    );
  }

  /// Clear all profile pictures (for testing)
  Future<bool> clearAllProfilePictures() async {
    try {
      final profileDir = await _getProfilePicturesDirectory();
      
      if (await profileDir.exists()) {
        profileDir.deleteSync(recursive: true);
        await profileDir.create(recursive: true);
        AppLogger.info('All profile pictures cleared');
        return true;
      }

      return false;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear profile pictures', e, stackTrace);
      return false;
    }
  }
}
