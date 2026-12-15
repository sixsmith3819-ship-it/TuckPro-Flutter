import '../models/user_model.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';

/// Permission types
enum Permission {
  // User management
  viewUsers,
  createUser,
  editUser,
  deleteUser,
  deactivateUser,

  // Product management
  viewProducts,
  createProduct,
  editProduct,
  deleteProduct,
  viewCostPrice,

  // Category management
  viewCategories,
  createCategory,
  editCategory,
  deleteCategory,

  // Inventory
  viewInventory,
  adjustInventory,
  viewStockMovements,
  recordPurchase,

  // Sales
  processSale,
  viewSales,
  viewOwnSalesOnly,
  voidSale,

  // Suppliers
  viewSuppliers,
  createSupplier,
  editSupplier,
  deleteSupplier,

  // Expenses
  viewExpenses,
  createExpense,
  editExpense,
  deleteExpense,

  // Reports
  viewFinancialReports,
  viewProfitReports,
  viewStockReports,
  viewEmployeePerformance,
  exportReports,

  // Shifts
  startShift,
  endShift,
  viewShifts,

  // Settings
  viewSettings,
  editSettings,
  backupDatabase,
  restoreDatabase,

  // Other
  viewAuditLogs,
}

/// Permission service
/// Manages role-based access control
class PermissionService {
  static final PermissionService _instance = PermissionService._internal();

  PermissionService._internal();

  factory PermissionService() => _instance;

  /// Permission map - defines permissions for each role
  static const Map<UserRole, Set<Permission>> _rolePermissions = {
    UserRole.owner: {
      // Full access
      // User management
      Permission.viewUsers,
      Permission.createUser,
      Permission.editUser,
      Permission.deleteUser,
      Permission.deactivateUser,

      // Product management
      Permission.viewProducts,
      Permission.createProduct,
      Permission.editProduct,
      Permission.deleteProduct,
      Permission.viewCostPrice,

      // Category management
      Permission.viewCategories,
      Permission.createCategory,
      Permission.editCategory,
      Permission.deleteCategory,

      // Inventory
      Permission.viewInventory,
      Permission.adjustInventory,
      Permission.viewStockMovements,
      Permission.recordPurchase,

      // Sales
      Permission.processSale,
      Permission.viewSales,
      Permission.voidSale,

      // Suppliers
      Permission.viewSuppliers,
      Permission.createSupplier,
      Permission.editSupplier,
      Permission.deleteSupplier,

      // Expenses
      Permission.viewExpenses,
      Permission.createExpense,
      Permission.editExpense,
      Permission.deleteExpense,

      // Reports
      Permission.viewFinancialReports,
      Permission.viewProfitReports,
      Permission.viewStockReports,
      Permission.viewEmployeePerformance,
      Permission.exportReports,

      // Shifts
      Permission.startShift,
      Permission.endShift,
      Permission.viewShifts,

      // Settings
      Permission.viewSettings,
      Permission.editSettings,
      Permission.backupDatabase,
      Permission.restoreDatabase,

      // Other
      Permission.viewAuditLogs,
    },
    UserRole.employee: {
      // Limited access - mostly POS operations
      // Product management
      Permission.viewProducts,

      // Inventory
      Permission.viewInventory,

      // Sales
      Permission.processSale,
      Permission.viewOwnSalesOnly,

      // Shifts
      Permission.startShift,
      Permission.endShift,
    },
  };

  /// Check if user has permission
  bool hasPermission(User user, Permission permission) {
    try {
      final userPermissions = _rolePermissions[user.role] ?? {};
      return userPermissions.contains(permission);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check permission', e, stackTrace);
      return false;
    }
  }

  /// Check if user has any of the given permissions
  bool hasAnyPermission(User user, List<Permission> permissions) {
    try {
      final userPermissions = _rolePermissions[user.role] ?? {};
      return permissions.any((p) => userPermissions.contains(p));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check any permission', e, stackTrace);
      return false;
    }
  }

  /// Check if user has all of the given permissions
  bool hasAllPermissions(User user, List<Permission> permissions) {
    try {
      final userPermissions = _rolePermissions[user.role] ?? {};
      return permissions.every((p) => userPermissions.contains(p));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to check all permissions', e, stackTrace);
      return false;
    }
  }

  /// Verify permission or throw exception
  /// Used in business logic to enforce permissions
  void verifyPermission(User user, Permission permission) {
    if (!hasPermission(user, permission)) {
      AppLogger.authentication(
        'Permission denied for user ${user.id}: $permission',
      );
      throw AccessDeniedException(
        'You do not have permission to perform this action',
      );
    }
  }

  /// Get all permissions for a user
  Set<Permission> getUserPermissions(User user) {
    return _rolePermissions[user.role] ?? {};
  }

  /// Get permission descriptions for UI display
  static String getPermissionDescription(Permission permission) {
    switch (permission) {
      // User management
      case Permission.viewUsers:
        return 'View Users';
      case Permission.createUser:
        return 'Create User';
      case Permission.editUser:
        return 'Edit User';
      case Permission.deleteUser:
        return 'Delete User';
      case Permission.deactivateUser:
        return 'Deactivate User';

      // Product management
      case Permission.viewProducts:
        return 'View Products';
      case Permission.createProduct:
        return 'Create Product';
      case Permission.editProduct:
        return 'Edit Product';
      case Permission.deleteProduct:
        return 'Delete Product';
      case Permission.viewCostPrice:
        return 'View Cost Price';

      // Category management
      case Permission.viewCategories:
        return 'View Categories';
      case Permission.createCategory:
        return 'Create Category';
      case Permission.editCategory:
        return 'Edit Category';
      case Permission.deleteCategory:
        return 'Delete Category';

      // Inventory
      case Permission.viewInventory:
        return 'View Inventory';
      case Permission.adjustInventory:
        return 'Adjust Inventory';
      case Permission.viewStockMovements:
        return 'View Stock Movements';
      case Permission.recordPurchase:
        return 'Record Purchase';

      // Sales
      case Permission.processSale:
        return 'Process Sale';
      case Permission.viewSales:
        return 'View All Sales';
      case Permission.viewOwnSalesOnly:
        return 'View Own Sales Only';
      case Permission.voidSale:
        return 'Void Sale';

      // Suppliers
      case Permission.viewSuppliers:
        return 'View Suppliers';
      case Permission.createSupplier:
        return 'Create Supplier';
      case Permission.editSupplier:
        return 'Edit Supplier';
      case Permission.deleteSupplier:
        return 'Delete Supplier';

      // Expenses
      case Permission.viewExpenses:
        return 'View Expenses';
      case Permission.createExpense:
        return 'Create Expense';
      case Permission.editExpense:
        return 'Edit Expense';
      case Permission.deleteExpense:
        return 'Delete Expense';

      // Reports
      case Permission.viewFinancialReports:
        return 'View Financial Reports';
      case Permission.viewProfitReports:
        return 'View Profit Reports';
      case Permission.viewStockReports:
        return 'View Stock Reports';
      case Permission.viewEmployeePerformance:
        return 'View Employee Performance';
      case Permission.exportReports:
        return 'Export Reports';

      // Shifts
      case Permission.startShift:
        return 'Start Shift';
      case Permission.endShift:
        return 'End Shift';
      case Permission.viewShifts:
        return 'View Shifts';

      // Settings
      case Permission.viewSettings:
        return 'View Settings';
      case Permission.editSettings:
        return 'Edit Settings';
      case Permission.backupDatabase:
        return 'Backup Database';
      case Permission.restoreDatabase:
        return 'Restore Database';

      // Other
      case Permission.viewAuditLogs:
        return 'View Audit Logs';
    }
  }

  /// Get role description
  static String getRoleDescription(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return 'Business Owner - Full Access';
      case UserRole.employee:
        return 'Employee/Cashier - Limited Access';
    }
  }
}
