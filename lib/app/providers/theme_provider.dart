import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/local_storage_service.dart';

/// Theme mode provider
/// Manages the app theme (light, dark, system)
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

/// Theme notifier for managing theme changes
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.light) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final storage = LocalStorageService();
      final savedTheme = await storage.getTheme();
      state = savedTheme;
    } catch (e) {
      state = ThemeMode.light;
    }
  }

  Future<void> setTheme(ThemeMode mode) async {
    try {
      final storage = LocalStorageService();
      await storage.setTheme(mode);
      state = mode;
    } catch (e) {
      print('Error saving theme: $e');
    }
  }
}
