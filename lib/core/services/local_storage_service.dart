import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

/// Local storage service for storing app preferences
class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._internal();
  late SharedPreferences _prefs;
  bool _initialized = false;

  factory LocalStorageService() {
    return _instance;
  }

  LocalStorageService._internal();

  /// Initialize the service
  Future<void> init() async {
    if (!_initialized) {
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
    }
  }

  /// Ensure initialized before use
  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await init();
    }
  }

  /// Get theme mode
  Future<ThemeMode> getTheme() async {
    try {
      await _ensureInitialized();
      final themeStr = _prefs.getString('theme_mode') ?? 'light';
      
      return switch (themeStr) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get theme', e, stackTrace);
      return ThemeMode.light;
    }
  }

  /// Set theme mode
  Future<void> setTheme(ThemeMode mode) async {
    try {
      await _ensureInitialized();
      final themeStr = switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        _ => 'light',
      };
      await _prefs.setString('theme_mode', themeStr);
      AppLogger.info('Theme saved: $themeStr');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set theme', e, stackTrace);
    }
  }

  /// Get language
  Future<String> getLanguage() async {
    try {
      await _ensureInitialized();
      return _prefs.getString('language') ?? 'en';
    } catch (e) {
      return 'en';
    }
  }

  /// Set language
  Future<void> setLanguage(String language) async {
    try {
      await _ensureInitialized();
      await _prefs.setString('language', language);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set language', e, stackTrace);
    }
  }

  /// Get currency
  Future<String> getCurrency() async {
    try {
      await _ensureInitialized();
      return _prefs.getString('currency') ?? 'USD';
    } catch (e) {
      return 'USD';
    }
  }

  /// Set currency
  Future<void> setCurrency(String currency) async {
    try {
      await _ensureInitialized();
      await _prefs.setString('currency', currency);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set currency', e, stackTrace);
    }
  }

  /// Clear all preferences
  Future<void> clear() async {
    try {
      await _ensureInitialized();
      await _prefs.clear();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear preferences', e, stackTrace);
    }
  }

  /// Get business name
  Future<String> getBusinessName() async {
    try {
      await _ensureInitialized();
      return _prefs.getString('business_name') ?? 'TuckPro';
    } catch (e) {
      return 'TuckPro';
    }
  }

  /// Set business name
  Future<void> setBusinessName(String name) async {
    try {
      await _ensureInitialized();
      await _prefs.setString('business_name', name);
      AppLogger.info('Business name saved: $name');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set business name', e, stackTrace);
    }
  }

  /// Get business address
  Future<String> getBusinessAddress() async {
    try {
      await _ensureInitialized();
      return _prefs.getString('business_address') ?? '';
    } catch (e) {
      return '';
    }
  }

  /// Set business address
  Future<void> setBusinessAddress(String address) async {
    try {
      await _ensureInitialized();
      await _prefs.setString('business_address', address);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set business address', e, stackTrace);
    }
  }

  /// Get business phone
  Future<String> getBusinessPhone() async {
    try {
      await _ensureInitialized();
      return _prefs.getString('business_phone') ?? '';
    } catch (e) {
      return '';
    }
  }

  /// Set business phone
  Future<void> setBusinessPhone(String phone) async {
    try {
      await _ensureInitialized();
      await _prefs.setString('business_phone', phone);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set business phone', e, stackTrace);
    }
  }

  /// Get business email
  Future<String> getBusinessEmail() async {
    try {
      await _ensureInitialized();
      return _prefs.getString('business_email') ?? '';
    } catch (e) {
      return '';
    }
  }

  /// Set business email
  Future<void> setBusinessEmail(String email) async {
    try {
      await _ensureInitialized();
      await _prefs.setString('business_email', email);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to set business email', e, stackTrace);
    }
  }
