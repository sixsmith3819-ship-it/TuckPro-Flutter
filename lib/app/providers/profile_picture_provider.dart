import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/image_service.dart';
import '../../features/authentication/providers/auth_provider.dart';

/// Provider for getting profile picture file for current user
final currentUserProfilePictureProvider = FutureProvider<File?>((ref) async {
  final currentUser = ref.watch(currentUserProvider);
  
  if (currentUser == null) {
    return null;
  }

  if (!currentUser.hasProfilePicture) {
    return null;
  }

  final imageService = ImageService();
  return await imageService.getProfilePicture(currentUser.id);
});

/// Provider for checking if current user has profile picture
final currentUserHasProfilePictureProvider = FutureProvider<bool>((ref) async {
  final currentUser = ref.watch(currentUserProvider);
  
  if (currentUser == null) {
    return false;
  }

  final imageService = ImageService();
  return await imageService.hasProfilePicture(currentUser.id);
});

/// Provider for getting profile picture for a specific user
final userProfilePictureProvider = FutureProvider.family<File?, String>((ref, userId) async {
  final imageService = ImageService();
  return await imageService.getProfilePicture(userId);
});

/// Provider for checking if a specific user has profile picture
final userHasProfilePictureProvider = FutureProvider.family<bool, String>((ref, userId) async {
  final imageService = ImageService();
  return await imageService.hasProfilePicture(userId);
});

/// State notifier for uploading profile picture
class ProfilePictureUploadNotifier extends StateNotifier<AsyncValue<String?>> {
  ProfilePictureUploadNotifier() : super(const AsyncValue.data(null));

  Future<void> uploadProfilePicture(String userId) async {
    state = const AsyncValue.loading();
    
    try {
      final imageService = ImageService();
      
      // This should be called from UI with image source
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

/// Provider for profile picture upload state
final profilePictureUploadProvider = StateNotifierProvider<ProfilePictureUploadNotifier, AsyncValue<String?>>((ref) {
  return ProfilePictureUploadNotifier();
});
