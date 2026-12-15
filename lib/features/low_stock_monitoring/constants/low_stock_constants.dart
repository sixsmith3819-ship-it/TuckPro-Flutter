/// Constants for low stock monitoring feature
class LowStockConstants {
  // Snooze durations
  static const Duration snooze1Hour = Duration(hours: 1);
  static const Duration snooze8Hours = Duration(hours: 8);
  static const Duration snooze24Hours = Duration(hours: 24);
  static const Duration snooze7Days = Duration(days: 7);

  // Default snooze duration
  static const Duration defaultSnoozeDuration = snooze24Hours;

  // Cleanup duration (remove resolved alerts older than 30 days)
  static const Duration cleanupDuration = Duration(days: 30);

  // Critical stock threshold (percentage of minimum stock level)
  static const double criticalThreshold = 0.5; // 50%

  // Default minimum stock level if not set
  static const int defaultMinStockLevel = 10;

  // UI constants
  static const int topCriticalProductsToShow = 3;
  static const int alertsPerPage = 20;

  // Sort options
  static const List<String> sortOptions = ['alertLevel', 'quantity', 'date'];
  static const Map<String, String> sortOptionLabels = {
    'alertLevel': 'Alert Level',
    'quantity': 'Quantity',
    'date': 'Date Created',
  };
}
