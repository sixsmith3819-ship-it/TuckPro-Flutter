/// Database table names and column names for TuckPro
class DatabaseConstants {
  // Table Names
  static const String tableUsers = 'users';
  static const String tableProducts = 'products';
  static const String tableCategories = 'categories';
  static const String tableSales = 'sales';
  static const String tableSaleItems = 'sale_items';
  static const String tablePurchases = 'purchases';
  static const String tablePurchaseItems = 'purchase_items';
  static const String tableStockMovements = 'stock_movements';
  static const String tableSuppliers = 'suppliers';
  static const String tableExpenses = 'expenses';
  static const String tableBusinessSettings = 'business_settings';
  static const String tableShifts = 'shifts';
  static const String tableAuditLogs = 'audit_logs';
  static const String tableLowStockAlerts = 'low_stock_alerts';
  static const String tableSaleReversals = 'sale_reversals';

  // Common Column Names
  static const String columnId = 'id';
  static const String columnCreatedAt = 'created_at';
  static const String columnUpdatedAt = 'updated_at';

  // Users Table Columns
  static const String columnUsersPin = 'pin_hash';
  static const String columnUsersSalt = 'pin_salt';
  static const String columnUsersType = 'user_type';
  static const String columnUsersName = 'name';
  static const String columnUsersActive = 'is_active';
  static const String columnUsersLastLogin = 'last_login';

  // Products Table Columns
  static const String columnProductsName = 'name';
  static const String columnProductsCategoryId = 'category_id';
  static const String columnProductsSellingPrice = 'selling_price';
  static const String columnProductsCostPrice = 'cost_price';
  static const String columnProductsQuantity = 'quantity';
  static const String columnProductsMinStock = 'min_stock_level';
  static const String columnProductsActive = 'is_active';

  // Categories Table Columns
  static const String columnCategoriesName = 'name';
  static const String columnCategoriesDescription = 'description';

  // Sales Table Columns
  static const String columnSalesUserId = 'user_id';
  static const String columnSalesTotalAmount = 'total_amount';
  static const String columnSalesPaymentMethod = 'payment_method';
  static const String columnSalesNotes = 'notes';

  // Sale Items Table Columns
  static const String columnSaleItemsSalesId = 'sale_id';
  static const String columnSaleItemsProductId = 'product_id';
  static const String columnSaleItemsQuantity = 'quantity';
  static const String columnSaleItemsUnitPrice = 'unit_price';
  static const String columnSaleItemsSubtotal = 'subtotal';
  static const String columnSaleItemsCostPrice = 'cost_price_at_sale';

  // Purchases Table Columns
  static const String columnPurchasesUserId = 'user_id';
  static const String columnPurchasesSupplierId = 'supplier_id';
  static const String columnPurchasesTotalAmount = 'total_amount';
  static const String columnPurchasesPurchaseDate = 'purchase_date';
  static const String columnPurchasesNotes = 'notes';

  // Stock Movements Table Columns
  static const String columnStockMovementsProductId = 'product_id';
  static const String columnStockMovementsPreviousQuantity = 'previous_quantity';
  static const String columnStockMovementsNewQuantity = 'new_quantity';
  static const String columnStockMovementsReason = 'reason';
  static const String columnStockMovementsUserId = 'user_id';

  // Suppliers Table Columns
  static const String columnSuppliersName = 'name';
  static const String columnSuppliersPhone = 'phone';
  static const String columnSuppliersAddress = 'address';
  static const String columnSuppliersNotes = 'notes';

  // Expenses Table Columns
  static const String columnExpensesTitle = 'title';
  static const String columnExpensesCategory = 'category';
  static const String columnExpensesAmount = 'amount';
  static const String columnExpensesDescription = 'description';
  static const String columnExpensesExpenseDate = 'expense_date';
  static const String columnExpensesUserId = 'user_id';

  // Shifts Table Columns
  static const String columnShiftsUserId = 'user_id';
  static const String columnShiftsStartTime = 'start_time';
  static const String columnShiftsEndTime = 'end_time';
  static const String columnShiftsTotalTransactions = 'total_transactions';
  static const String columnShiftsTotalSales = 'total_sales';
  static const String columnShiftsStatus = 'status';

  // Audit Logs Table Columns
  static const String columnAuditLogsUserId = 'user_id';
  static const String columnAuditLogsAction = 'action';
  static const String columnAuditLogsTableName = 'table_name';
  static const String columnAuditLogsRecordId = 'record_id';
  static const String columnAuditLogsOldValue = 'old_value';
  static const String columnAuditLogsNewValue = 'new_value';

  // Sale Reversals Table Columns
  static const String columnSaleReversalsSaleId = 'sale_id';
  static const String columnSaleReversalsReversedBy = 'reversed_by';
  static const String columnSaleReversalsReason = 'reason';
  static const String columnSaleReversalsNotes = 'notes';
}
