import 'package:sqflite/sqflite.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/database/base_repository.dart';
import '../../../core/database/uuid_service.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/security/pin_service.dart';
import '../../../core/utils/logger.dart';
import '../models/user_model.dart';

/// Authentication repository
/// Handles all user authentication operations
class AuthRepository extends BaseRepository<User> {
  AuthRepository(Database db)
    : super(db: db, tableName: DatabaseConstants.tableUsers);

  @override
  User fromMap(Map<String, dynamic> map) => User.fromMap(map);

  @override
  Map<String, dynamic> toMap(User item) => item.toMap();

  /// Create a new user account
  /// Takes name, role, and PIN (unhashed)
  /// Returns the user ID
  Future<String> createUser({
    required String name,
    required UserRole role,
    required String pin,
  }) async {
    try {
      AppLogger.authentication('Creating new user: $name');

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('User name cannot be empty');
      }
      if (name.length > 100) {
        throw ValidationException('User name too long');
      }

      // Validate PIN
      final pinValidation = PinService.validatePinFormat(pin);
      if (pinValidation != null) {
        throw ValidationException(pinValidation);
      }

      // Generate PIN hash and salt
      final pinHash = PinService.createPinHash(pin);

      // Create user
      final user = User.create(
        name: name.trim(),
        role: role,
        pinHash: pinHash['hash']!,
        pinSalt: pinHash['salt']!,
      );

      // Save to database
      final id = await super.create(user);

      AppLogger.authentication('User created successfully: $id');
      return id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create user', e, stackTrace);
      rethrow;
    }
  }

  /// Authenticate user with PIN
  /// Returns user if authentication succeeds
  /// Throws exception if authentication fails
  Future<User> authenticate({
    required String userId,
    required String pin,
  }) async {
    try {
      AppLogger.authentication('Attempting authentication for user: $userId');

      // Validate PIN format
      final pinValidation = PinService.validatePinFormat(pin);
      if (pinValidation != null) {
        throw InvalidCredentialsException('Invalid PIN format');
      }

      // Get user from database
      final user = await read(userId);
      if (user == null) {
        throw UserNotFoundException('User not found');
      }

      // Check if user is active
      if (!user.isActive) {
        throw InvalidCredentialsException('User account is deactivated');
      }

      // Verify PIN
      final pinMatches = PinService.verifyPin(pin, user.pinHash, user.pinSalt);
      if (!pinMatches) {
        AppLogger.authentication('Authentication failed for user: $userId');
        throw InvalidCredentialsException('Invalid PIN');
      }

      // Update last login
      final updatedUser = user.recordLogin();
      await update(updatedUser);

      AppLogger.authentication('User authenticated successfully: $userId');
      return updatedUser;
    } catch (e, stackTrace) {
      AppLogger.error('Authentication failed', e, stackTrace);
      rethrow;
    }
  }

  /// Get user by ID
  Future<User?> getUserById(String userId) async {
    try {
      return await read(userId);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get user by ID', e, stackTrace);
      rethrow;
    }
  }

  /// Get all active users
  Future<List<User>> getAllActiveUsers() async {
    try {
      return await readWhere(
        where: 'is_active = ?',
        whereArgs: [1],
        orderBy: 'name ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get active users', e, stackTrace);
      rethrow;
    }
  }

  /// Get owner user (should only be one)
  Future<User?> getOwner() async {
    try {
      final owners = await readWhere(
        where: 'user_type = ? AND is_active = ?',
        whereArgs: ['owner', 1],
      );
      return owners.isNotEmpty ? owners.first : null;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get owner', e, stackTrace);
      rethrow;
    }
  }

  /// Get all employees
  Future<List<User>> getAllEmployees() async {
    try {
      return await readWhere(
        where: 'user_type = ? AND is_active = ?',
        whereArgs: ['employee', 1],
        orderBy: 'name ASC',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get employees', e, stackTrace);
      rethrow;
    }
  }

  /// Change user PIN
  /// Requires old PIN for verification
  Future<void> changePinForUser({
    required String userId,
    required String oldPin,
    required String newPin,
  }) async {
    try {
      AppLogger.authentication('Changing PIN for user: $userId');

      // Get user
      final user = await read(userId);
      if (user == null) {
        throw UserNotFoundException('User not found');
      }

      // Verify old PIN
      final oldPinMatches = PinService.verifyPin(
        oldPin,
        user.pinHash,
        user.pinSalt,
      );
      if (!oldPinMatches) {
        throw InvalidCredentialsException('Current PIN is incorrect');
      }

      // Validate new PIN format
      final newPinValidation = PinService.validatePinFormat(newPin);
      if (newPinValidation != null) {
        throw ValidationException(newPinValidation);
      }

      // Check that new PIN is different from old PIN
      if (oldPin == newPin) {
        throw ValidationException('New PIN must be different from current PIN');
      }

      // Generate new hash
      final newPinHash = PinService.createPinHash(newPin);

      // Update user
      final updatedUser = user.copyWith(
        pinHash: newPinHash['hash']!,
        pinSalt: newPinHash['salt']!,
        updatedAt: DateTime.now(),
      );
      await update(updatedUser);

      AppLogger.authentication('PIN changed successfully for user: $userId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to change PIN', e, stackTrace);
      rethrow;
    }
  }

  /// Deactivate user account
  /// Used for disabling employee accounts
  Future<void> deactivateUser(String userId) async {
    try {
      AppLogger.authentication('Deactivating user: $userId');

      final user = await read(userId);
      if (user == null) {
        throw UserNotFoundException('User not found');
      }

      final deactivatedUser = user.deactivate();
      await update(deactivatedUser);

      AppLogger.authentication('User deactivated: $userId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to deactivate user', e, stackTrace);
      rethrow;
    }
  }

  /// Reactivate user account
  Future<void> reactivateUser(String userId) async {
    try {
      AppLogger.authentication('Reactivating user: $userId');

      final user = await read(userId);
      if (user == null) {
        throw UserNotFoundException('User not found');
      }

      final reactivatedUser = user.copyWith(
        isActive: true,
        updatedAt: DateTime.now(),
      );
      await update(reactivatedUser);

      AppLogger.authentication('User reactivated: $userId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to reactivate user', e, stackTrace);
      rethrow;
    }
  }

  /// Update user name
  Future<void> updateUserName({
    required String userId,
    required String newName,
  }) async {
    try {
      AppLogger.authentication('Updating user name for: $userId');

      if (newName.trim().isEmpty) {
        throw ValidationException('User name cannot be empty');
      }

      final user = await read(userId);
      if (user == null) {
        throw UserNotFoundException('User not found');
      }

      final updatedUser = user.copyWith(
        name: newName.trim(),
        updatedAt: DateTime.now(),
      );
      await update(updatedUser);

      AppLogger.authentication('User name updated: $userId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update user name', e, stackTrace);
      rethrow;
    }
  }

  /// Update user profile picture
  Future<void> updateUserProfilePicture({
    required String userId,
    required String profilePicturePath,
  }) async {
    try {
      AppLogger.authentication('Updating profile picture for user: $userId');

      final user = await getUserById(userId);
      if (user == null) {
        throw Exception('User not found: $userId');
      }

      final updatedUser = user.copyWith(
        profilePicturePath: profilePicturePath,
        profilePictureUpdatedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await update(updatedUser);

      AppLogger.authentication('Profile picture updated for user: $userId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update profile picture', e, stackTrace);
      rethrow;
    }
  }

  /// Check if owner account exists
  Future<bool> hasOwnerAccount() async {
    try {
      final count = await this.count(
        where: 'user_type = ?',
        whereArgs: ['owner'],
      );
      return count > 0;
    } catch (e) {
      AppLogger.error('Failed to check for owner account', e);
      return false;
    }
  }

  /// Check if any users exist
  Future<bool> hasAnyUsers() async {
    try {
      final count = await this.count();
      return count > 0;
    } catch (e) {
      AppLogger.error('Failed to check for users', e);
      return false;
    }
  }

  /// Get user count
  Future<int> getUserCount({bool activeOnly = true}) async {
    try {
      if (activeOnly) {
        return await count(where: 'is_active = ?', whereArgs: [1]);
      }
      return await count();
    } catch (e) {
      AppLogger.error('Failed to get user count', e);
      return 0;
    }
  }

  /// Delete user (hard delete - for admin reset only)
  /// This should rarely be used in production
  Future<void> deleteUserPermanently(String userId) async {
    try {
      AppLogger.authentication('Permanently deleting user: $userId');
      await delete(userId);
      AppLogger.authentication('User permanently deleted: $userId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete user', e, stackTrace);
      rethrow;
    }
  }

  /// Create new employee (owner only)
  /// Creates an employee account with the given name and PIN
  Future<String> createEmployee({
    required String name,
    required String pin,
  }) async {
    try {
      AppLogger.authentication('Creating new employee: $name');

      // Validate inputs
      if (name.trim().isEmpty) {
        throw ValidationException('Employee name cannot be empty');
      }
      if (name.length > 100) {
        throw ValidationException('Employee name too long');
      }

      // Validate PIN
      final pinValidation = PinService.validatePinFormat(pin);
      if (pinValidation != null) {
        throw ValidationException(pinValidation);
      }

      // Check if employee with same name already exists
      final existing = await readWhere(
        where: 'name = ? AND user_type = ? AND is_active = ?',
        whereArgs: [name.trim(), 'employee', 1],
      );
      if (existing.isNotEmpty) {
        throw ValidationException(
          'An active employee with this name already exists',
        );
      }

      // Generate PIN hash and salt
      final pinHash = PinService.createPinHash(pin);

      // Create employee user
      final employee = User.create(
        name: name.trim(),
        role: UserRole.employee,
        pinHash: pinHash['hash']!,
        pinSalt: pinHash['salt']!,
      );

      // Save to database
      final id = await super.create(employee);

      AppLogger.authentication('Employee created successfully: $id');
      return id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create employee', e, stackTrace);
      rethrow;
    }
  }

  /// Delete employee account (hard delete - owner only)
  /// Permanently removes an employee's account and all associated data
  /// Also removes all related records (sales, purchases, stock movements, expenses, etc.)
  Future<void> deleteEmployee(String employeeId) async {
    try {
      AppLogger.authentication('Deleting employee and associated data: $employeeId');

      final employee = await read(employeeId);
      if (employee == null) {
        throw UserNotFoundException('Employee not found');
      }

      if (!employee.isEmployee) {
        throw ValidationException('Can only delete employee accounts');
      }

      // Start a transaction to ensure all-or-nothing deletion
      await db.transaction<void>((txn) async {
        // 1. Delete related sales reversals (references sales)
        await txn.delete(
          DatabaseConstants.tableSaleReversals,
          where: '${DatabaseConstants.columnSaleReversalsSaleId} IN ('
            'SELECT ${DatabaseConstants.columnId} FROM ${DatabaseConstants.tableSales} '
            'WHERE ${DatabaseConstants.columnSalesUserId} = ?)',
          whereArgs: [employeeId],
        );

        // 2. Delete related sale items (references sales)
        await txn.delete(
          DatabaseConstants.tableSaleItems,
          where: '${DatabaseConstants.columnSaleItemsSalesId} IN ('
            'SELECT ${DatabaseConstants.columnId} FROM ${DatabaseConstants.tableSales} '
            'WHERE ${DatabaseConstants.columnSalesUserId} = ?)',
          whereArgs: [employeeId],
        );

        // 3. Delete sales
        await txn.delete(
          DatabaseConstants.tableSales,
          where: '${DatabaseConstants.columnSalesUserId} = ?',
          whereArgs: [employeeId],
        );

        // 4. Delete related purchase items (references purchases)
        await txn.delete(
          DatabaseConstants.tablePurchaseItems,
          where: 'purchase_id IN ('
            'SELECT ${DatabaseConstants.columnId} FROM ${DatabaseConstants.tablePurchases} '
            'WHERE ${DatabaseConstants.columnPurchasesUserId} = ?)',
          whereArgs: [employeeId],
        );

        // 5. Delete purchases
        await txn.delete(
          DatabaseConstants.tablePurchases,
          where: '${DatabaseConstants.columnPurchasesUserId} = ?',
          whereArgs: [employeeId],
        );

        // 6. Delete stock movements
        await txn.delete(
          DatabaseConstants.tableStockMovements,
          where: '${DatabaseConstants.columnStockMovementsUserId} = ?',
          whereArgs: [employeeId],
        );

        // 7. Delete audit logs
        await txn.delete(
          DatabaseConstants.tableAuditLogs,
          where: '${DatabaseConstants.columnAuditLogsUserId} = ?',
          whereArgs: [employeeId],
        );

        // 8. Delete shifts
        await txn.delete(
          DatabaseConstants.tableShifts,
          where: '${DatabaseConstants.columnShiftsUserId} = ?',
          whereArgs: [employeeId],
        );

        // 9. Finally, delete the employee user
        await txn.delete(
          DatabaseConstants.tableUsers,
          where: '${DatabaseConstants.columnId} = ?',
          whereArgs: [employeeId],
        );

        AppLogger.authentication('Employee and all associated data deleted: $employeeId');
      });
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete employee', e, stackTrace);
      rethrow;
    }
  }

  /// Delete user account (any user - hard delete)
  /// Permanently removes a user's account and all associated data
  /// Also removes all related records (sales, purchases, stock movements, expenses, etc.)
  /// Can be used for owner self-deletion or admin deletion
  Future<void> deleteUser(String userId) async {
    try {
      AppLogger.authentication('Deleting user account and associated data: $userId');

      final user = await read(userId);
      if (user == null) {
        throw UserNotFoundException('User not found');
      }

      // Start a transaction to ensure all-or-nothing deletion
      await db.transaction<void>((txn) async {
        // 1. Delete related sales reversals (references sales)
        await txn.delete(
          DatabaseConstants.tableSaleReversals,
          where: '${DatabaseConstants.columnSaleReversalsSaleId} IN ('
            'SELECT ${DatabaseConstants.columnId} FROM ${DatabaseConstants.tableSales} '
            'WHERE ${DatabaseConstants.columnSalesUserId} = ?)',
          whereArgs: [userId],
        );

        // 2. Delete related sale items (references sales)
        await txn.delete(
          DatabaseConstants.tableSaleItems,
          where: '${DatabaseConstants.columnSaleItemsSalesId} IN ('
            'SELECT ${DatabaseConstants.columnId} FROM ${DatabaseConstants.tableSales} '
            'WHERE ${DatabaseConstants.columnSalesUserId} = ?)',
          whereArgs: [userId],
        );

        // 3. Delete sales
        await txn.delete(
          DatabaseConstants.tableSales,
          where: '${DatabaseConstants.columnSalesUserId} = ?',
          whereArgs: [userId],
        );

        // 4. Delete related purchase items (references purchases)
        await txn.delete(
          DatabaseConstants.tablePurchaseItems,
          where: 'purchase_id IN ('
            'SELECT ${DatabaseConstants.columnId} FROM ${DatabaseConstants.tablePurchases} '
            'WHERE ${DatabaseConstants.columnPurchasesUserId} = ?)',
          whereArgs: [userId],
        );

        // 5. Delete purchases
        await txn.delete(
          DatabaseConstants.tablePurchases,
          where: '${DatabaseConstants.columnPurchasesUserId} = ?',
          whereArgs: [userId],
        );

        // 6. Delete stock movements
        await txn.delete(
          DatabaseConstants.tableStockMovements,
          where: '${DatabaseConstants.columnStockMovementsUserId} = ?',
          whereArgs: [userId],
        );

        // 7. Delete audit logs
        await txn.delete(
          DatabaseConstants.tableAuditLogs,
          where: '${DatabaseConstants.columnAuditLogsUserId} = ?',
          whereArgs: [userId],
        );

        // 8. Delete shifts
        await txn.delete(
          DatabaseConstants.tableShifts,
          where: '${DatabaseConstants.columnShiftsUserId} = ?',
          whereArgs: [userId],
        );

        // 9. Delete expenses
        await txn.delete(
          DatabaseConstants.tableExpenses,
          where: '${DatabaseConstants.columnExpensesUserId} = ?',
          whereArgs: [userId],
        );

        // 10. Finally, delete the user
        await txn.delete(
          DatabaseConstants.tableUsers,
          where: '${DatabaseConstants.columnId} = ?',
          whereArgs: [userId],
        );

        AppLogger.authentication('User account and all associated data deleted: $userId');
      });
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete user account', e, stackTrace);
      rethrow;
    }
  }

  /// Update employee password (owner only or employee their own)
  /// Allows changing an employee's PIN without verification of old PIN
  /// Used by owner for password resets
  Future<void> updateEmployeePassword({
    required String employeeId,
    required String newPin,
  }) async {
    try {
      AppLogger.authentication('Updating password for employee: $employeeId');

      // Get employee
      final employee = await read(employeeId);
      if (employee == null) {
        throw UserNotFoundException('Employee not found');
      }

      // Validate new PIN format
      final newPinValidation = PinService.validatePinFormat(newPin);
      if (newPinValidation != null) {
        throw ValidationException(newPinValidation);
      }

      // Generate new hash
      final newPinHash = PinService.createPinHash(newPin);

      // Update employee
      final updatedEmployee = employee.copyWith(
        pinHash: newPinHash['hash']!,
        pinSalt: newPinHash['salt']!,
        updatedAt: DateTime.now(),
      );
      await update(updatedEmployee);

      AppLogger.authentication('Password updated for employee: $employeeId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update employee password', e, stackTrace);
      rethrow;
    }
  }
}
