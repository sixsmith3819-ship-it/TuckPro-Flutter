import 'package:flutter/material.dart';
import '../app/theme/theme.dart';
import '../core/constants/app_constants.dart';
import '../features/dashboard/screens/splash_screen.dart';

/// Main application widget
class TuckProApp extends StatelessWidget {
  const TuckProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appFullName,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: ThemeMode.light,
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}
