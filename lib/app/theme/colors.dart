import 'package:flutter/material.dart';

/// Color palette for TuckPro Business Manager
class AppColors {
  // Primary Colors - Professional Blue
  static const Color primary = Color(0xFF1E88E5); // Vibrant Blue
  static const Color primaryLight = Color(0xFF42A5F5);
  static const Color primaryDark = Color(0xFF1565C0);

  // Secondary Colors - Accent Orange
  static const Color secondary = Color(0xFFFF6F00); // Deep Orange
  static const Color secondaryLight = Color(0xFFFF9100);
  static const Color secondaryDark = Color(0xFFE65100);

  // Success Colors - Green
  static const Color success = Color(0xFF4CAF50); // Green
  static const Color successLight = Color(0xFF81C784);
  static const Color successDark = Color(0xFF388E3C);

  // Error Colors - Red
  static const Color error = Color(0xFFF44336); // Red
  static const Color errorLight = Color(0xFFEF5350);
  static const Color errorDark = Color(0xFFC62828);

  // Warning Colors - Amber
  static const Color warning = Color(0xFFFFC107); // Amber
  static const Color warningLight = Color(0xFFFFD54F);
  static const Color warningDark = Color(0xFFFFA000);

  // Info Colors - Cyan
  static const Color info = Color(0xFF00BCD4); // Cyan
  static const Color infoLight = Color(0xFF4DD0E1);
  static const Color infoDark = Color(0xFF0097A7);

  // Neutral Colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color gray900 = Color(0xFF212121); // Almost Black
  static const Color gray800 = Color(0xFF424242);
  static const Color gray700 = Color(0xFF616161);
  static const Color gray600 = Color(0xFF757575);
  static const Color gray500 = Color(0xFF9E9E9E);
  static const Color gray400 = Color(0xFFBDBDBD);
  static const Color gray300 = Color(0xFFE0E0E0);
  static const Color gray200 = Color(0xFFEEEEEE);
  static const Color gray100 = Color(0xFFF5F5F5);
  static const Color gray50 = Color(0xFFFAFAFA);

  // Semantic Colors
  static const Color divider = gray300;
  static const Color border = gray300;
  static const Color background = gray50;
  static const Color surface = white;
  static const Color surfaceVariant = gray100;
  static const Color textPrimary = gray900;
  static const Color textSecondary = gray600;
  static const Color textTertiary = gray500;
  static const Color textDisabled = gray400;
  static const Color hintText = gray500;

  // Status Colors
  static const Color statusInStock = success;
  static const Color statusLowStock = warning;
  static const Color statusOutOfStock = error;

  // Business Specific Colors
  static const Color revenue = success;
  static const Color expense = error;
  static const Color profit = primary;
  static const Color loss = error;
}
