/// Application-wide exceptions for TuckPro
abstract class AppException implements Exception {
  final String message;
  
  AppException(this.message);
  
  @override
  String toString() => message;
}

/// Authentication-related exceptions
class AuthenticationException extends AppException {
  AuthenticationException(String message) : super(message);
}

/// Invalid credentials exception
class InvalidCredentialsException extends AuthenticationException {
  InvalidCredentialsException([String message = 'Invalid credentials'])
      : super(message);
}

/// User not found exception
class UserNotFoundException extends AuthenticationException {
  UserNotFoundException([String message = 'User not found'])
      : super(message);
}

/// Database-related exceptions
class DatabaseException extends AppException {
  DatabaseException(String message) : super(message);
}

/// Database initialization exception
class DatabaseInitializationException extends DatabaseException {
  DatabaseInitializationException([String message = 'Failed to initialize database'])
      : super(message);
}

/// Database query exception
class DatabaseQueryException extends DatabaseException {
  DatabaseQueryException([String message = 'Database query failed'])
      : super(message);
}

/// Product-related exceptions
class ProductException extends AppException {
  ProductException(String message) : super(message);
}

/// Product not found exception
class ProductNotFoundException extends ProductException {
  ProductNotFoundException([String message = 'Product not found'])
      : super(message);
}

/// Inventory-related exceptions
class InventoryException extends AppException {
  InventoryException(String message) : super(message);
}

/// Insufficient stock exception
class InsufficientStockException extends InventoryException {
  final double requested;
  final double available;

  InsufficientStockException({
    required this.requested,
    required this.available,
  }) : super('Insufficient stock. Requested: $requested, Available: $available');
}

/// Sales-related exceptions
class SalesException extends AppException {
  SalesException(String message) : super(message);
}

/// Invalid sale data exception
class InvalidSaleDataException extends SalesException {
  InvalidSaleDataException([String message = 'Invalid sale data'])
      : super(message);
}

/// Sale not found exception
class SaleNotFoundException extends SalesException {
  SaleNotFoundException([String message = 'Sale not found'])
      : super(message);
}

/// Permission-related exceptions
class PermissionException extends AppException {
  PermissionException(String message) : super(message);
}

/// Access denied exception
class AccessDeniedException extends PermissionException {
  AccessDeniedException([String message = 'Access denied'])
      : super(message);
}

/// Validation-related exceptions
class ValidationException extends AppException {
  ValidationException(String message) : super(message);
}

/// Invalid input exception
class InvalidInputException extends ValidationException {
  InvalidInputException(String message) : super(message);
}

/// File operation exceptions
class FileOperationException extends AppException {
  FileOperationException(String message) : super(message);
}

/// Backup creation exception
class BackupCreationException extends FileOperationException {
  BackupCreationException([String message = 'Failed to create backup'])
      : super(message);
}

/// Restore operation exception
class RestoreOperationException extends FileOperationException {
  RestoreOperationException([String message = 'Failed to restore backup'])
      : super(message);
}

/// PDF generation exception
class PdfGenerationException extends AppException {
  PdfGenerationException([String message = 'Failed to generate PDF'])
      : super(message);
}

/// Network exception (for future online features)
class NetworkException extends AppException {
  NetworkException([String message = 'Network error'])
      : super(message);
}
