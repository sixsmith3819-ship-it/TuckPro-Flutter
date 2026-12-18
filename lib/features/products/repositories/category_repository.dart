import 'package:sqflite/sqflite.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/base_repository.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/category_model.dart';

/// Category repository for CRUD operations
class CategoryRepository extends BaseRepository<Category> {
  CategoryRepository(Database db)
      : super(
          db: db,
          tableName: DatabaseConstants.tableCategories,
        );

  @override
  Category fromMap(Map<String, dynamic> map) => Category.fromMap(map);

  @override
  Map<String, dynamic> toMap(Category item) => item.toMap();

  /// Create a new category
  Future<String> createCategory({
    required String name,
    String? description,
  }) async {
    try {
      AppLogger.info('Creating new category: $name');

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('Category name cannot be empty');
      }
      if (name.length > 100) {
        throw ValidationException('Category name too long');
      }

      // Check for duplicate category name
      final existing = await readWhere(
        where: '${DatabaseConstants.columnCategoriesName} = ?',
        whereArgs: [name.trim()],
      );

      if (existing.isNotEmpty) {
        throw ValidationException('Category with this name already exists');
      }

      final category = Category.create(
        name: name.trim(),
        description: description?.trim(),
      );

      final id = await super.create(category);
      AppLogger.info('Category created successfully: $id');
      return id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create category', e, stackTrace);
      rethrow;
    }
  }

  /// Update an existing category
  Future<void> updateCategory({
    required String categoryId,
    required String name,
    String? description,
  }) async {
    try {
      AppLogger.info('Updating category: $categoryId');

      // Get existing category
      final category = await read(categoryId);
      if (category == null) {
        throw CategoryNotFoundException('Category not found');
      }

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('Category name cannot be empty');
      }
      if (name.length > 100) {
        throw ValidationException('Category name too long');
      }

      // Check for duplicate category name (excluding current)
      if (name.trim() != category.name) {
        final existing = await readWhere(
          where: '${DatabaseConstants.columnCategoriesName} = ?',
          whereArgs: [name.trim()],
        );

        if (existing.isNotEmpty) {
          throw ValidationException('Category with this name already exists');
        }
      }

      // Update category
      final updated = category.copyWith(
        name: name.trim(),
        description: description?.trim(),
        updatedAt: DateTime.now(),
      );

      await super.update(updated);
      AppLogger.info('Category updated successfully: $categoryId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update category', e, stackTrace);
      rethrow;
    }
  }

  /// Get category by ID
  Future<Category?> getCategory(String categoryId) async {
    try {
      return await read(categoryId);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get category', e, stackTrace);
      rethrow;
    }
  }

  /// Get all categories
  Future<List<Category>> getAllCategories({String? orderBy}) async {
    try {
      return await readAll(orderBy: orderBy ?? '${DatabaseConstants.columnCategoriesName} ASC');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get all categories', e, stackTrace);
      rethrow;
    }
  }

  /// Search categories by name
  Future<List<Category>> searchCategories(String query) async {
    try {
      if (query.trim().isEmpty) {
        return await getAllCategories();
      }

      final searchTerm = '%${query.trim()}%';
      return await readWhere(
        where: '${DatabaseConstants.columnCategoriesName} LIKE ?',
        whereArgs: [searchTerm],
        orderBy: '${DatabaseConstants.columnCategoriesName} ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to search categories', e, stackTrace);
      rethrow;
    }
  }

  /// Delete category (only if no products use it)
  Future<void> deleteCategory(String categoryId) async {
    try {
      AppLogger.info('Deleting category: $categoryId');

      // Check if category has products
      final productCount = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ${DatabaseConstants.tableProducts} '
        'WHERE ${DatabaseConstants.columnProductsCategoryId} = ?',
        [categoryId],
      );

      final count = (productCount.first['count'] as int?) ?? 0;
      if (count > 0) {
        throw ValidationException(
          'Cannot delete category with $count associated products',
        );
      }

      await delete(categoryId);
      AppLogger.info('Category deleted: $categoryId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete category', e, stackTrace);
      rethrow;
    }
  }

  /// Get total categories count
  Future<int> getCategoryCount() async {
    try {
      return await count();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get category count', e, stackTrace);
      rethrow;
    }
  }
}

/// Custom exceptions
class CategoryNotFoundException extends AppException {
  CategoryNotFoundException(String message) : super(message);
}
