import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import '../utils/logger.dart';

/// Service for handling product image compression, storage, and cleanup
class ProductImageService {
  static const String productImagesDir = 'product_images';
  static const int maxImageDimension = 300;
  static const int jpegQuality = 80;
  static const int maxImageSizeKB = 50;

  /// Get the product images directory
  static Future<Directory> _getProductImagesDirectory() async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final productImgDir = Directory('${appDocDir.path}/$productImagesDir');
    if (!productImgDir.existsSync()) {
      productImgDir.createSync(recursive: true);
    }
    return productImgDir;
  }

  /// Compress and save an image file for a product
  /// Returns the relative path to the saved image, or null if compression failed
  static Future<String?> compressAndSaveImage({
    required File imageFile,
    required String productId,
  }) async {
    try {
      AppLogger.info('[ProductImageService] Compressing image for product: $productId');

      // Read the original image
      final imageBytes = await imageFile.readAsBytes();
      img.Image? originalImage = img.decodeImage(imageBytes);

      if (originalImage == null) {
        AppLogger.error('[ProductImageService] Failed to decode image');
        return null;
      }

      // Resize to max dimensions while maintaining aspect ratio
      final resized = img.copyResize(
        originalImage,
        width: maxImageDimension,
        height: maxImageDimension,
        maintainAspect: true,
        backgroundColor: img.ColorRgba8(255, 255, 255, 255), // White background for transparency
      );

      // Encode as JPEG with quality setting
      final compressedBytes = img.encodeJpg(resized, quality: jpegQuality);

      // Check file size
      final sizeKB = compressedBytes.length / 1024;
      if (sizeKB > maxImageSizeKB) {
        AppLogger.warning('[ProductImageService] Compressed image exceeds ${maxImageSizeKB}KB (${sizeKB.toStringAsFixed(2)}KB), attempting further compression');
        // Further compress by reducing quality
        final furtherCompressed = img.encodeJpg(resized, quality: 60);
        if (furtherCompressed.length / 1024 > maxImageSizeKB) {
          AppLogger.error('[ProductImageService] Cannot compress image below size limit');
          return null;
        }
        // Use further compressed version
        return await _saveCompressedImage(furtherCompressed, productId);
      }

      return await _saveCompressedImage(compressedBytes, productId);
    } catch (e) {
      AppLogger.error('[ProductImageService] Error compressing image', e);
      return null;
    }
  }

  /// Save compressed image bytes and return the relative path
  static Future<String?> _saveCompressedImage(
    List<int> imageBytes,
    String productId,
  ) async {
    try {
      final imagesDir = await _getProductImagesDirectory();
      final filename = '${productId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final file = File('${imagesDir.path}/$filename');

      await file.writeAsBytes(imageBytes);
      
      final sizeKB = imageBytes.length / 1024;
      AppLogger.info('[ProductImageService] Image saved: $filename (${sizeKB.toStringAsFixed(2)}KB)');

      // Return relative path
      return '$productImagesDir/$filename';
    } catch (e) {
      AppLogger.error('[ProductImageService] Error saving compressed image', e);
      return null;
    }
  }

  /// Get the full file path for a stored image
  static Future<String?> getFullImagePath(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) {
      return null;
    }

    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final fullPath = '${appDocDir.path}/$relativePath';
      final file = File(fullPath);

      if (await file.exists()) {
        return fullPath;
      } else {
        AppLogger.warning('[ProductImageService] Image file not found: $relativePath');
        return null;
      }
    } catch (e) {
      AppLogger.error('[ProductImageService] Error getting image path', e);
      return null;
    }
  }

  /// Delete an image file
  static Future<bool> deleteImage(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) {
      return true; // No image to delete
    }

    try {
      final fullPath = await getFullImagePath(imagePath);
      if (fullPath != null) {
        final file = File(fullPath);
        if (await file.exists()) {
          await file.delete();
          AppLogger.info('[ProductImageService] Image deleted: $imagePath');
          return true;
        }
      }
      return true;
    } catch (e) {
      AppLogger.error('[ProductImageService] Error deleting image', e);
      return false;
    }
  }

  /// Delete old image when updating product
  static Future<bool> deleteOldImageIfNew(
    String? oldImagePath,
    String? newImagePath,
  ) async {
    if (oldImagePath != null && oldImagePath != newImagePath) {
      return await deleteImage(oldImagePath);
    }
    return true;
  }

  /// Clean up all orphaned product images (called during maintenance)
  static Future<int> cleanupOrphanedImages(List<String> validProductIds) async {
    int deletedCount = 0;
    try {
      final imagesDir = await _getProductImagesDirectory();
      final files = imagesDir.listSync();

      for (final file in files) {
        if (file is File) {
          final filename = file.path.split('/').last;
          final productId = filename.split('_').first;

          if (!validProductIds.contains(productId)) {
            await file.delete();
            deletedCount++;
            AppLogger.info('[ProductImageService] Cleaned up orphaned image: $filename');
          }
        }
      }
    } catch (e) {
      AppLogger.error('[ProductImageService] Error cleaning up orphaned images', e);
    }

    return deletedCount;
  }

  /// Get storage stats for product images
  static Future<Map<String, dynamic>> getStorageStats() async {
    try {
      final imagesDir = await _getProductImagesDirectory();
      final files = imagesDir.listSync();

      int totalSizeBytes = 0;
      int fileCount = 0;

      for (final file in files) {
        if (file is File) {
          totalSizeBytes += await file.length();
          fileCount++;
        }
      }

      return {
        'fileCount': fileCount,
        'totalSizeBytes': totalSizeBytes,
        'totalSizeMB': totalSizeBytes / (1024 * 1024),
      };
    } catch (e) {
      AppLogger.error('[ProductImageService] Error getting storage stats', e);
      return {'fileCount': 0, 'totalSizeBytes': 0, 'totalSizeMB': 0};
    }
  }
}
