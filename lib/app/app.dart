import 'package:flutter/material.dart';
import '../app/theme/theme.dart';
import '../core/constants/app_constants.dart';
import '../features/dashboard/screens/splash_screen_modern.dart';
import '../features/dashboard/screens/owner_dashboard_screen.dart';
import '../features/dashboard/screens/employee_dashboard_screen.dart';
import '../features/authentication/screens/login_screen_modern.dart';

/// Main application widget
class TuckProApp extends StatelessWidget {
  const TuckProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: ThemeMode.light,
      debugShowCheckedModeBanner: false,
      home: const ModernSplashScreen(),
      routes: {
        '/login': (context) => const ModernLoginScreen(),
        '/dashboard': (context) => const OwnerDashboardScreen(),
        '/employee-dashboard': (context) => const EmployeeDashboardScreen(),
      },
    );
  }
}
