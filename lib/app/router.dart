import 'package:flutter/material.dart';

/// Navigation routes for TuckPro application
class AppRoutes {
  // Authentication Routes
  static const String login = '/login';
  static const String splash = '/';

  // Dashboard Routes
  static const String ownerDashboard = '/owner-dashboard';
  static const String employeeDashboard = '/employee-dashboard';

  // Product Management Routes
  static const String products = '/products';
  static const String productDetail = '/products/:id';
  static const String addProduct = '/products/add';
  static const String editProduct = '/products/edit/:id';

  // Category Management Routes
  static const String categories = '/categories';
  static const String addCategory = '/categories/add';
  static const String editCategory = '/categories/edit/:id';

  // Inventory Routes
  static const String inventory = '/inventory';
  static const String lowStock = '/low-stock';
  static const String stockMovements = '/stock-movements';

  // Stock Purchases Routes
  static const String purchases = '/purchases';
  static const String addPurchase = '/purchases/add';
  static const String purchaseDetail = '/purchases/:id';

  // Sales/POS Routes
  static const String pos = '/pos';
  static const String sales = '/sales';
  static const String saleDetail = '/sales/:id';

  // Supplier Routes
  static const String suppliers = '/suppliers';
  static const String addSupplier = '/suppliers/add';
  static const String editSupplier = '/suppliers/edit/:id';

  // Expense Routes
  static const String expenses = '/expenses';
  static const String addExpense = '/expenses/add';

  // Reports Routes
  static const String reports = '/reports';
  static const String financialReport = '/reports/financial';
  static const String stockReport = '/reports/stock';
  static const String employeePerformance = '/reports/employee-performance';

  // Employee Management Routes
  static const String employees = '/employees';
  static const String addEmployee = '/employees/add';
  static const String editEmployee = '/employees/edit/:id';

  // Shift Routes
  static const String shifts = '/shifts';
  static const String shiftDetail = '/shifts/:id';

  // Settings Routes
  static const String settings = '/settings';
  static const String backup = '/settings/backup';

  // Error Routes
  static const String notFound = '/404';
}

/// Named route parameters
class RouteParams {
  static const String id = 'id';
}
