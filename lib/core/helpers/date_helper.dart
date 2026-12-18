import 'package:intl/intl.dart';

/// Date and time formatting helper for TuckPro
class DateHelper {
  /// Format date as "dd/MM/yyyy"
  /// Example: 2024-01-15 -> "15/01/2024"
  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// Format date as "MMM dd, yyyy"
  /// Example: 2024-01-15 -> "Jan 15, 2024"
  static String formatDateLong(DateTime date) {
    return DateFormat('MMM dd, yyyy').format(date);
  }

  /// Format date as "MMM dd"
  /// Example: 2024-01-15 -> "Jan 15"
  static String formatDateShort(DateTime date) {
    return DateFormat('MMM dd').format(date);
  }

  /// Format date as "EEEE, MMM dd, yyyy"
  /// Example: 2024-01-15 -> "Monday, Jan 15, 2024"
  static String formatDateWithDay(DateTime date) {
    return DateFormat('EEEE, MMM dd, yyyy').format(date);
  }

  /// Format time as "HH:mm"
  /// Example: 14:30:45 -> "14:30"
  static String formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  /// Format time as "HH:mm:ss"
  static String formatTimeWithSeconds(DateTime dateTime) {
    return DateFormat('HH:mm:ss').format(dateTime);
  }

  /// Format date and time as "dd/MM/yyyy HH:mm"
  /// Example: 2024-01-15 14:30:45 -> "15/01/2024 14:30"
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
  }

  /// Format date and time with seconds
  static String formatDateTimeWithSeconds(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy HH:mm:ss').format(dateTime);
  }

  /// Format as ISO 8601 format for database storage
  static String formatISO8601(DateTime dateTime) {
    return dateTime.toIso8601String();
  }

  /// Parse ISO 8601 date string
  static DateTime parseISO8601(String dateString) {
    return DateTime.parse(dateString);
  }

  /// Get the start of today
  static DateTime getTodayStart() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Get the end of today
  static DateTime getTodayEnd() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  /// Get the start of a specific date
  static DateTime getDateStart(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Get the end of a specific date
  static DateTime getDateEnd(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59);
  }

  /// Get the start of this week (Monday)
  static DateTime getWeekStart({DateTime? referenceDate}) {
    final date = referenceDate ?? DateTime.now();
    return date.subtract(Duration(days: date.weekday - 1));
  }

  /// Get the end of this week (Sunday)
  static DateTime getWeekEnd({DateTime? referenceDate}) {
    final date = referenceDate ?? DateTime.now();
    return date.add(Duration(days: 7 - date.weekday));
  }

  /// Get the start of this month
  static DateTime getMonthStart({DateTime? referenceDate}) {
    final date = referenceDate ?? DateTime.now();
    return DateTime(date.year, date.month, 1);
  }

  /// Get the end of this month
  static DateTime getMonthEnd({DateTime? referenceDate}) {
    final date = referenceDate ?? DateTime.now();
    return DateTime(date.year, date.month + 1, 0, 23, 59, 59);
  }

  /// Check if two dates are the same day
  static bool isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  /// Get number of days between two dates
  static int daysBetween(DateTime from, DateTime to) {
    return to.difference(from).inDays;
  }

  /// Get time ago string
  /// Example: "2 hours ago", "1 day ago"
  static String getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} year${(difference.inDays / 365).floor() > 1 ? 's' : ''} ago';
    }
    if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} month${(difference.inDays / 30).floor() > 1 ? 's' : ''} ago';
    }
    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    }
    if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    }
    if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    }
    return 'Just now';
  }

  /// Format duration
  /// Example: Duration(hours: 1, minutes: 30) -> "1h 30m"
  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours h ${minutes} m';
    } else if (minutes > 0) {
      return '$minutes m ${seconds} s';
    } else {
      return '${seconds} s';
    }
  }

  /// Get month name
  /// Example: 1 -> "January"
  static String getMonthName(int month) {
    return DateFormat('MMMM').format(DateTime(2024, month));
  }

  /// Get day name
  /// Example: 1 -> "Monday"
  static String getDayName(int day) {
    // day: 1 = Monday, 7 = Sunday
    const dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return dayNames[day - 1];
  }
}
