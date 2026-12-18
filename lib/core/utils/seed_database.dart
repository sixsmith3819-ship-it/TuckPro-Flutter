import '../database/database_service.dart';
import '../../features/authentication/repositories/auth_repository.dart';
import '../../features/authentication/models/user_model.dart';
import '../../features/products/repositories/category_repository.dart';
import 'logger.dart';

/// Seed database with initial users and categories
Future<void> seedDatabase() async {
  try {
    final db = await DatabaseService().database;
    if (db == null) {
      throw Exception('Failed to initialize database');
    }

    final authRepo = AuthRepository(db);
    final categoryRepo = CategoryRepository(db);

    // Check if users already exist
    final hasUsers = await authRepo.hasAnyUsers();
    if (hasUsers) {
      AppLogger.info('Database already seeded with users');
    } else {
      AppLogger.info('Seeding database with initial users...');

      // Create owner account
      final ownerId = await authRepo.createUser(
        name: 'Owner',
        role: UserRole.owner,
        pin: '123456',
      );
      AppLogger.info('Owner account created: $ownerId');

      // Create employee account
      final employeeId = await authRepo.createUser(
        name: 'Employee',
        role: UserRole.employee,
        pin: '123456',
      );
      AppLogger.info('Employee account created: $employeeId');

      // Verify accounts were created
      final allUsers = await authRepo.getAllActiveUsers();
      AppLogger.info('Total users in database: ${allUsers.length}');
      for (final user in allUsers) {
        AppLogger.info('  - ${user.name} (${user.getRoleString()})');
      }
    }

    // Check if categories already exist
    final categoryCount = await categoryRepo.getCategoryCount();
    if (categoryCount > 0) {
      AppLogger.info('Database already seeded with categories');
      return;
    }

    AppLogger.info('Seeding database with initial categories...');

    // Create default categories
    final defaultCategories = [
      'General',
      'Food & Beverages',
      'Electronics',
      'Clothing',
      'Health & Beauty',
      'Home & Garden',
      'Books & Media',
      'Sports & Outdoors',
    ];

    for (final categoryName in defaultCategories) {
      try {
        final categoryId = await categoryRepo.createCategory(
          name: categoryName,
          description: 'Default $categoryName category',
        );
        AppLogger.info('Category created: $categoryName ($categoryId)');
      } catch (e) {
        // Category might already exist, continue
        AppLogger.warning('Failed to create category $categoryName: $e');
      }
    }

    // Verify categories were created
    final allCategories = await categoryRepo.getAllCategories();
    AppLogger.info('Total categories in database: ${allCategories.length}');
    for (final category in allCategories) {
      AppLogger.info('  - ${category.name}');
    }
  } catch (e) {
    AppLogger.error('Failed to seed database', e);
    rethrow;
  }
}
