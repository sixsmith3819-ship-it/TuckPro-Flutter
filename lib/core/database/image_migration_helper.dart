import 'package:sqflite/sqflite.dart';
import '../utils/logger.dart';

/// Database migration helper for adding image support to products table
class ImageMigrationHelper {
  /// Migrate existing products table to include image_path column
  /// Safe to call multiple times - checks if column already exists
  static Future<void> migrateProductsTableForImages(Database db) async {
    try {
      AppLogger.info('[ImageMigrationHelper] Checking if products table needs migration');

      // Get table info
      final tables = await db.query(
        "sqlite_master",
        where: "type = ? AND name = ?",
        whereArgs: ["table", "products"],
      );

      if (tables.isEmpty) {
        AppLogger.warning('[ImageMigrationHelper] Products table not found');
        return;
      }

      // Check if image_path column already exists
      final columns = await db.rawQuery("PRAGMA table_info(products)");
      final hasImagePath = columns.any((col) => col['name'] == 'image_path');

      if (hasImagePath) {
        AppLogger.info('[ImageMigrationHelper] image_path column already exists');
        return;
      }

      // Add the new column
      await db.execute(
        'ALTER TABLE products ADD COLUMN image_path TEXT',
      );

      AppLogger.info('[ImageMigrationHelper] Successfully added image_path column to products table');
    } catch (e) {
      AppLogger.error('[ImageMigrationHelper] Error during migration', e);
      rethrow;
    }
  }

  /// Verify image_path column exists and is accessible
  static Future<bool> verifyImagePathColumn(Database db) async {
    try {
      final columns = await db.rawQuery("PRAGMA table_info(products)");
      final hasImagePath = columns.any((col) => col['name'] == 'image_path');

      if (!hasImagePath) {
        AppLogger.warning('[ImageMigrationHelper] image_path column missing from products table');
      }

      return hasImagePath;
    } catch (e) {
      AppLogger.error('[ImageMigrationHelper] Error verifying image_path column', e);
      return false;
    }
  }

  /// Get count of products that have images
  static Future<int> getProductsWithImagesCount(Database db) async {
    try {
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM products WHERE image_path IS NOT NULL AND image_path != ""',
      );
      return (result.first['count'] as int?) ?? 0;
    } catch (e) {
      AppLogger.error('[ImageMigrationHelper] Error getting products with images count', e);
      return 0;
    }
  }

  /// Get list of image paths for cleanup verification
  static Future<List<String>> getAllImagePaths(Database db) async {
    try {
      final results = await db.query(
        'products',
        columns: ['image_path'],
        where: 'image_path IS NOT NULL AND image_path != ""',
      );
      
      return results
          .map((row) => row['image_path'] as String)
          .toList();
    } catch (e) {
      AppLogger.error('[ImageMigrationHelper] Error getting all image paths', e);
      return [];
    }
  }

  /// Clear all image paths (for testing or reset)
  static Future<int> clearAllImagePaths(Database db) async {
    try {
      AppLogger.warning('[ImageMigrationHelper] Clearing all image_path values');
      return await db.update(
        'products',
        {'image_path': null},
        where: 'image_path IS NOT NULL',
      );
    } catch (e) {
      AppLogger.error('[ImageMigrationHelper] Error clearing image paths', e);
      return 0;
    }
  }
}
