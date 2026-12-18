import '../exceptions/app_exceptions.dart';

/// Validation helper functions for TuckPro
class Validators {
  /// Validate PIN format
  /// - Length must be between 4 and 6 digits
  /// - Must contain only numbers
  static String? validatePin(String? value) {
    if (value == null || value.isEmpty) {
      return 'PIN is required';
    }
    if (value.length < 4) {
      return 'PIN must be at least 4 digits';
    }
    if (value.length > 6) {
      return 'PIN must not exceed 6 digits';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return 'PIN must contain only numbers';
    }
    return null;
  }

  /// Validate product name
  static String? validateProductName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Product name is required';
    }
    if (value.trim().length < 2) {
      return 'Product name must be at least 2 characters';
    }
    if (value.length > 100) {
      return 'Product name must not exceed 100 characters';
    }
    return null;
  }

  /// Validate price
  static String? validatePrice(String? value, {String fieldName = 'Price'}) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    final price = double.tryParse(value);
    if (price == null) {
      return '$fieldName must be a valid number';
    }
    if (price < 0) {
      return '$fieldName cannot be negative';
    }
    if (price == 0) {
      return '$fieldName cannot be zero';
    }
    return null;
  }

  /// Validate quantity
  static String? validateQuantity(String? value, {String fieldName = 'Quantity'}) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    final quantity = double.tryParse(value);
    if (quantity == null) {
      return '$fieldName must be a valid number';
    }
    if (quantity < 0) {
      return '$fieldName cannot be negative';
    }
    return null;
  }

  /// Validate minimum stock level
  static String? validateMinStock(String? value) {
    if (value == null || value.isEmpty) {
      return 'Minimum stock level is required';
    }
    final minStock = double.tryParse(value);
    if (minStock == null) {
      return 'Minimum stock must be a valid number';
    }
    if (minStock < 0) {
      return 'Minimum stock cannot be negative';
    }
    return null;
  }

  /// Validate supplier name
  static String? validateSupplierName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Supplier name is required';
    }
    if (value.trim().length < 2) {
      return 'Supplier name must be at least 2 characters';
    }
    if (value.length > 100) {
      return 'Supplier name must not exceed 100 characters';
    }
    return null;
  }

  /// Validate phone number (basic validation)
  static String? validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Optional field
    }
    if (value.length < 7) {
      return 'Phone number must be at least 7 digits';
    }
    if (!RegExp(r'^[0-9\+\-\s]+$').hasMatch(value)) {
      return 'Phone number contains invalid characters';
    }
    return null;
  }

  /// Validate expense title
  static String? validateExpenseTitle(String? value) {
    if (value == null || value.isEmpty) {
      return 'Expense title is required';
    }
    if (value.trim().length < 2) {
      return 'Expense title must be at least 2 characters';
    }
    if (value.length > 100) {
      return 'Expense title must not exceed 100 characters';
    }
    return null;
  }

  /// Validate amount
  static String? validateAmount(String? value) {
    if (value == null || value.isEmpty) {
      return 'Amount is required';
    }
    final amount = double.tryParse(value);
    if (amount == null) {
      return 'Amount must be a valid number';
    }
    if (amount < 0) {
      return 'Amount cannot be negative';
    }
    if (amount == 0) {
      return 'Amount cannot be zero';
    }
    return null;
  }

  /// Validate that selling price is greater than cost price
  static String? validatePriceRelationship(
    double costPrice,
    double sellingPrice,
  ) {
    if (sellingPrice <= costPrice) {
      return 'Selling price must be greater than cost price';
    }
    return null;
  }

  /// Validate cart is not empty
  static void validateCartNotEmpty(List<dynamic> cartItems) {
    if (cartItems.isEmpty) {
      throw ValidationException('Cart is empty');
    }
  }

  /// Validate sufficient stock
  static void validateSufficientStock(
    double requestedQuantity,
    double availableQuantity,
  ) {
    if (requestedQuantity > availableQuantity) {
      throw InsufficientStockException(
        requested: requestedQuantity,
        available: availableQuantity,
      );
    }
  }

  /// Validate transaction total
  static void validateTransactionTotal(double total) {
    if (total <= 0) {
      throw InvalidSaleDataException('Transaction total must be greater than zero');
    }
  }

  /// Parse and validate a numeric string
  static double parseNumericValue(String value, String fieldName) {
    final parsed = double.tryParse(value);
    if (parsed == null) {
      throw InvalidInputException('$fieldName must be a valid number');
    }
    return parsed;
  }
}
