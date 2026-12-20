import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/theme/theme.dart';
import '../app/providers/theme_provider.dart';
import '../core/constants/app_constants.dart';
import '../features/dashboard/screens/splash_screen_modern.dart';
import '../features/dashboard/screens/owner_dashboard_screen.dart';
import '../features/dashboard/screens/employee_dashboard_screen.dart';
import '../features/authentication/screens/login_screen_modern.dart';
import '../features/authentication/services/session_service.dart';

/// Main application widget
class TuckProApp extends ConsumerStatefulWidget {
  const TuckProApp({super.key});

  @override
  ConsumerState<TuckProApp> createState() => _TuckProAppState();
}

class _TuckProAppState extends ConsumerState<TuckProApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Record activity when app comes back to foreground
    // This prevents session timeout when user opens camera
    if (state == AppLifecycleState.resumed) {
      SessionService().recordActivity();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: themeMode,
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
