import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/local_storage_service.dart';

/// Business name provider
final businessNameProvider = FutureProvider<String>((ref) async {
  final storage = LocalStorageService();
  return storage.getBusinessName();
});

/// Business address provider
final businessAddressProvider = FutureProvider<String>((ref) async {
  final storage = LocalStorageService();
  return storage.getBusinessAddress();
});

/// Business phone provider
final businessPhoneProvider = FutureProvider<String>((ref) async {
  final storage = LocalStorageService();
  return storage.getBusinessPhone();
});

/// Business email provider
final businessEmailProvider = FutureProvider<String>((ref) async {
  final storage = LocalStorageService();
  return storage.getBusinessEmail();
});

/// Business settings notifier for updating business info
class BusinessSettingsNotifier extends StateNotifier<AsyncValue<void>> {
  final LocalStorageService _storage;

  BusinessSettingsNotifier(this._storage) : super(const AsyncValue.data(null));

  Future<void> setBusinessName(String name) async {
    state = const AsyncValue.loading();
    try {
      await _storage.setBusinessName(name);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> setBusinessAddress(String address) async {
    state = const AsyncValue.loading();
    try {
      await _storage.setBusinessAddress(address);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> setBusinessPhone(String phone) async {
    state = const AsyncValue.loading();
    try {
      await _storage.setBusinessPhone(phone);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> setBusinessEmail(String email) async {
    state = const AsyncValue.loading();
    try {
      await _storage.setBusinessEmail(email);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }

  Future<void> saveAllSettings({
    required String name,
    required String address,
    required String phone,
    required String email,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _storage.setBusinessName(name);
      await _storage.setBusinessAddress(address);
      await _storage.setBusinessPhone(phone);
      await _storage.setBusinessEmail(email);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
      rethrow;
    }
  }
}

/// Business settings state notifier provider
final businessSettingsProvider = StateNotifierProvider<BusinessSettingsNotifier, AsyncValue<void>>((ref) {
  return BusinessSettingsNotifier(LocalStorageService());
});
