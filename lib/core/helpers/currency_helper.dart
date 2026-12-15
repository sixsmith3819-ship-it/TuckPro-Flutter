import 'package:intl/intl.dart';

/// Currency formatting helper for TuckPro
class CurrencyHelper {
  static const String _currencySymbol = '\$';
  static const String _currencyCode = 'USD';
  static const int _decimalPlaces = 2;

  /// Format amount as currency
  /// Example: 1234.56 -> "$1,234.56"
  static String formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      symbol: _currencySymbol,
      decimalDigits: _decimalPlaces,
    );
    return formatter.format(amount);
  }

  /// Format amount as currency with custom symbol
  static String formatCurrencyWithSymbol(double amount, String symbol) {
    final formatter = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: _decimalPlaces,
    );
    return formatter.format(amount);
  }

  /// Format amount without symbol
  /// Example: 1234.56 -> "1,234.56"
  static String formatCurrencyNoSymbol(double amount) {
    final formatter = NumberFormat('###,##0.00', 'en_US');
    return formatter.format(amount);
  }

  /// Parse currency string to double
  /// Example: "$1,234.56" -> 1234.56
  static double parseCurrency(String value) {
    // Remove currency symbol and spaces
    String cleaned = value.replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }

  /// Format amount as compact currency
  /// Example: 1234567 -> "$1.2M"
  static String formatCompactCurrency(double amount) {
    if (amount >= 1000000) {
      return '${_currencySymbol}${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '${_currencySymbol}${(amount / 1000).toStringAsFixed(1)}K';
    }
    return formatCurrency(amount);
  }

  /// Format percentage
  /// Example: 0.1234 -> "12.34%"
  static String formatPercentage(double value, {int decimals = 2}) {
    final formatter = NumberFormat.percentPattern('en_US');
    return value.toStringAsFixed(decimals) + '%';
  }

  /// Calculate markup percentage
  /// Example: costPrice: 100, sellingPrice: 150 -> "50%"
  static String calculateMarkupPercentage(double costPrice, double sellingPrice) {
    if (costPrice == 0) return '0%';
    final markup = ((sellingPrice - costPrice) / costPrice * 100);
    return '${markup.toStringAsFixed(2)}%';
  }

  /// Calculate profit margin percentage
  static String calculateProfitMargin(double revenue, double costOfGoods) {
    if (revenue == 0) return '0%';
    final margin = ((revenue - costOfGoods) / revenue * 100);
    return '${margin.toStringAsFixed(2)}%';
  }

  /// Round to 2 decimal places
  static double roundToTwoDecimals(double value) {
    return (value * 100).round() / 100;
  }

  /// Format quantity (without decimal if whole number)
  static String formatQuantity(double quantity) {
    if (quantity == quantity.toInt()) {
      return quantity.toInt().toString();
    }
    return quantity.toStringAsFixed(2);
  }

  /// Convert to decimal places (for database storage)
  static double toDecimal(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
