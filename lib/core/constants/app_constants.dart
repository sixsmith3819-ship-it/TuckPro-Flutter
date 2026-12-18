/// Application-wide constants for TuckPro Business Manager
class AppConstants {
  /// App Name
  static const String appName = 'TuckPro';
  static const String appFullName = 'TuckPro Business Manager';
  
  /// App Version
  static const String appVersion = '1.0.0';
  
  /// User Types
  static const String userTypeOwner = 'owner';
  static const String userTypeEmployee = 'employee';
  
  /// PIN Configuration
  static const int minPinLength = 4;
  static const int maxPinLength = 6;
  
  /// Default Values
  static const double defaultMinStockLevel = 10.0;
  static const String defaultCurrency = 'USD';
  
  /// UI Constants
  static const double defaultPadding = 16.0;
  static const double defaultBorderRadius = 12.0;
  
  /// Database
  static const String databaseName = 'tuckpro.db';
  static const int databaseVersion = 1;
}
