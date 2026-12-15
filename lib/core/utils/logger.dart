import 'package:flutter/foundation.dart';

/// Logger utility for TuckPro application
class AppLogger {
  static const String _tag = 'TuckPro';

  /// Log info level messages
  static void info(String message, [String? title]) {
    if (kDebugMode) {
      final logTitle = title ?? 'INFO';
      print('[$_tag:$logTitle] $message');
    }
  }

  /// Log debug level messages
  static void debug(String message, [String? title]) {
    if (kDebugMode) {
      final logTitle = title ?? 'DEBUG';
      print('[$_tag:$logTitle] $message');
    }
  }

  /// Log warning level messages
  static void warning(String message, [String? title]) {
    if (kDebugMode) {
      final logTitle = title ?? 'WARNING';
      print('[$_tag:$logTitle] ⚠️ $message');
    }
  }

  /// Log error level messages
  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      print('[$_tag:ERROR] ❌ $message');
      if (error != null) {
        print('[$_tag:ERROR] Error: $error');
      }
      if (stackTrace != null) {
        print('[$_tag:ERROR] StackTrace:\n$stackTrace');
      }
    }
  }

  /// Log critical error
  static void critical(String message, [dynamic error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      print('[$_tag:CRITICAL] 🔴 $message');
      if (error != null) {
        print('[$_tag:CRITICAL] Error: $error');
      }
      if (stackTrace != null) {
        print('[$_tag:CRITICAL] StackTrace:\n$stackTrace');
      }
    }
  }

  /// Log method entry
  static void methodEntry(String methodName) {
    if (kDebugMode) {
      print('[$_tag:METHOD] ▶️ Entering: $methodName');
    }
  }

  /// Log method exit
  static void methodExit(String methodName) {
    if (kDebugMode) {
      print('[$_tag:METHOD] ◀️ Exiting: $methodName');
    }
  }

  /// Log database operation
  static void database(String operation, [String? details]) {
    if (kDebugMode) {
      final message = details != null ? '$operation - $details' : operation;
      print('[$_tag:DATABASE] 🗄️ $message');
    }
  }

  /// Log authentication event
  static void authentication(String event) {
    if (kDebugMode) {
      print('[$_tag:AUTH] 🔐 $event');
    }
  }

  /// Log transaction
  static void transaction(String description) {
    if (kDebugMode) {
      print('[$_tag:TRANSACTION] 💳 $description');
    }
  }

  /// Log performance metric
  static void performance(String metric, Duration duration) {
    if (kDebugMode) {
      print('[$_tag:PERF] ⏱️ $metric completed in ${duration.inMilliseconds}ms');
    }
  }
}
