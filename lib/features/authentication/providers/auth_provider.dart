import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/session_service.dart';
import '../services/permission_service.dart';
import '../../../core/utils/logger.dart';
export '../services/permission_service.dart' show Permission;

// Initialize database early to avoid async issues
Future<void> _initializeDatabase() async {
  try {
    final db = await DatabaseService().database;
    if (db == null) {
      throw Exception('Failed to initialize database');
    }
  } catch (e) {
    AppLogger.error('Database initialization failed', e);
    rethrow;
  }
}

/// Auth state notifier using Notifier (supports async build)
class AuthStateNotifierClass extends AsyncNotifier<User?> {
  late final AuthRepository _authRepository;
  late final SessionService _sessionService;
  late final PermissionService _permissionService;

  @override
  Future<User?> build() async {
    // Initialize all dependencies asynchronously
    final db = await DatabaseService().database;
    if (db == null) {
      throw Exception('Failed to initialize database');
    }
    
    _authRepository = AuthRepository(db);
    _sessionService = SessionService();
    _permissionService = PermissionService();
    
    // Initial state is no user logged in
    return null;
  }

  /// Create new user
  Future<String> createUser({
    required String name,
    required UserRole role,
    required String pin,
  }) async {
    try {
      AppLogger.authentication('Creating new user via provider');
      final userId = await _authRepository.createUser(
        name: name,
        role: role,
        pin: pin,
      );
      AppLogger.authentication('User created successfully: $userId');
      return userId;
    } catch (e) {
      AppLogger.error('Failed to create user', e);
      rethrow;
    }
  }

  /// Authenticate user and start session
  Future<void> login({
    required String userId,
    required String pin,
  }) async {
    state = const AsyncValue.loading();
    try {
      AppLogger.authentication('Logging in user: $userId');

      // Authenticate user
      final user = await _authRepository.authenticate(
        userId: userId,
        pin: pin,
      );

      // Start session
      _sessionService.startSession(user);

      AppLogger.authentication('User logged in successfully: $userId');
      state = AsyncValue.data(user);
    } catch (e) {
      AppLogger.error('Login failed', e);
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  /// Switch to different user (for multi-user sessions)
  Future<void> switchUser({
    required String userId,
    required String pin,
  }) async {
    try {
      AppLogger.authentication('Switching user to: $userId');

      // Authenticate the new user
      final user = await _authRepository.authenticate(
        userId: userId,
        pin: pin,
      );

      // Switch session
      _sessionService.switchUser(user);

      AppLogger.authentication('User switched successfully to: $userId');
      state = AsyncValue.data(user);
    } catch (e) {
      AppLogger.error('User switch failed', e);
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  /// Logout current user
  Future<void> logout() async {
    try {
      final currentUser = state.whenData((user) => user?.id).value;
      AppLogger.authentication('Logging out user: $currentUser');

      _sessionService.endSession();

      AppLogger.authentication('User logged out successfully');
      state = const AsyncValue.data(null);
    } catch (e) {
      AppLogger.error('Logout failed', e);
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  /// Change PIN for current user
  Future<void> changePin({
    required String oldPin,
    required String newPin,
  }) async {
    try {
      final user = state.whenData((u) => u).value;
      if (user == null) {
        throw Exception('No user logged in');
      }

      AppLogger.authentication('Changing PIN for user: ${user.id}');

      await _authRepository.changePinForUser(
        userId: user.id,
        oldPin: oldPin,
        newPin: newPin,
      );

      AppLogger.authentication('PIN changed successfully for user: ${user.id}');
    } catch (e) {
      AppLogger.error('Failed to change PIN', e);
      rethrow;
    }
  }

  /// Get all active users
  Future<List<User>> getAllActiveUsers() async {
    try {
      return await _authRepository.getAllActiveUsers();
    } catch (e) {
      AppLogger.error('Failed to get active users', e);
      rethrow;
    }
  }

  /// Get owner user
  Future<User?> getOwner() async {
    try {
      return await _authRepository.getOwner();
    } catch (e) {
      AppLogger.error('Failed to get owner', e);
      rethrow;
    }
  }

  /// Get all employees
  Future<List<User>> getAllEmployees() async {
    try {
      return await _authRepository.getAllEmployees();
    } catch (e) {
      AppLogger.error('Failed to get employees', e);
      rethrow;
    }
  }

  /// Deactivate user
  Future<void> deactivateUser(String userId) async {
    try {
      AppLogger.authentication('Deactivating user: $userId');
      await _authRepository.deactivateUser(userId);
      AppLogger.authentication('User deactivated: $userId');
    } catch (e) {
      AppLogger.error('Failed to deactivate user', e);
      rethrow;
    }
  }

  /// Reactivate user
  Future<void> reactivateUser(String userId) async {
    try {
      AppLogger.authentication('Reactivating user: $userId');
      await _authRepository.reactivateUser(userId);
      AppLogger.authentication('User reactivated: $userId');
    } catch (e) {
      AppLogger.error('Failed to reactivate user', e);
      rethrow;
    }
  }

  /// Check if owner account exists
  Future<bool> hasOwnerAccount() async {
    try {
      return await _authRepository.hasOwnerAccount();
    } catch (e) {
      AppLogger.error('Failed to check owner account', e);
      return false;
    }
  }

  /// Update user profile picture
  Future<void> updateUserProfilePicture(
    String userId,
    String profilePicturePath,
  ) async {
    try {
      AppLogger.authentication('Updating profile picture for user: $userId');
      await _authRepository.updateUserProfilePicture(
        userId: userId,
        profilePicturePath: profilePicturePath,
      );

      // If updating current user, update state
      final currentUser = state.whenData((u) => u).value;
      if (currentUser != null && currentUser.id == userId) {
        final updatedUser = currentUser.copyWith(
          profilePicturePath: profilePicturePath,
          profilePictureUpdatedAt: DateTime.now(),
        );
        state = AsyncValue.data(updatedUser);
      }

      AppLogger.authentication('Profile picture updated successfully for user: $userId');
    } catch (e) {
      AppLogger.error('Failed to update profile picture', e);
      rethrow;
    }
  }
}

// ==============================================================================
// RIVERPOD PROVIDERS
// ==============================================================================

/// Auth state provider using AsyncNotifier
/// This properly handles async initialization of the database before creating the notifier
final authStateProvider = AsyncNotifierProvider<AuthStateNotifierClass, User?>(() {
  return AuthStateNotifierClass();
});

/// Session service provider (singleton)
final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService();
});

/// Permission service provider
final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionService();
});

/// Current user provider
final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).whenData((user) => user).value;
});

/// Is user logged in provider
final isUserLoggedInProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user != null;
});

/// Current user role provider
final currentUserRoleProvider = Provider<UserRole?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.role;
});

/// Is current user owner provider
final isCurrentUserOwnerProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.isOwner ?? false;
});

/// Is current user employee provider
final isCurrentUserEmployeeProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.isEmployee ?? false;
});

/// All active users provider
final allActiveUsersProvider = FutureProvider<List<User>>((ref) async {
  // Wait for auth state to be initialized first
  final authState = await ref.watch(authStateProvider.future);
  final authNotifier = ref.watch(authStateProvider.notifier);
  return authNotifier.getAllActiveUsers();
});

/// Owner user provider
final ownerUserProvider = FutureProvider<User?>((ref) async {
  // Wait for auth state to be initialized first
  final authState = await ref.watch(authStateProvider.future);
  final authNotifier = ref.watch(authStateProvider.notifier);
  return authNotifier.getOwner();
});

/// All employees provider
final allEmployeesProvider = FutureProvider<List<User>>((ref) async {
  // Wait for auth state to be initialized first
  final authState = await ref.watch(authStateProvider.future);
  final authNotifier = ref.watch(authStateProvider.notifier);
  return authNotifier.getAllEmployees();
});

/// Has owner account provider
final hasOwnerAccountProvider = FutureProvider<bool>((ref) async {
  // Wait for auth state to be initialized first
  final authState = await ref.watch(authStateProvider.future);
  final authNotifier = ref.watch(authStateProvider.notifier);
  return authNotifier.hasOwnerAccount();
});

/// Has any users provider
final hasAnyUsersProvider = FutureProvider<bool>((ref) async {
  // Wait for auth state to be initialized first
  final authState = await ref.watch(authStateProvider.future);
  final authNotifier = ref.watch(authStateProvider.notifier);
  final allUsers = await authNotifier.getAllActiveUsers();
  return allUsers.isNotEmpty;
});

/// Session timeout provider
final sessionTimeoutProvider = StreamProvider<bool>((ref) async* {
  final sessionService = ref.watch(sessionServiceProvider);
  while (true) {
    await Future.delayed(const Duration(seconds: 1));
    yield sessionService.hasTimedOut;
  }
});

/// User permissions provider
final userPermissionsProvider = Provider.family<Set<Permission>, User?>((ref, user) {
  if (user == null) return {};
  final permissionService = ref.watch(permissionServiceProvider);
  return permissionService.getUserPermissions(user);
});

/// Has permission provider
final hasPermissionProvider = Provider.family<bool, Permission>((ref, permission) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  final permissionService = ref.watch(permissionServiceProvider);
  return permissionService.hasPermission(user, permission);
});
