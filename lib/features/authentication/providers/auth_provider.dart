import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/session_service.dart';
import '../services/permission_service.dart';
import '../../../core/utils/logger.dart';
export '../services/permission_service.dart' show Permission;

/// Authentication state notifier
/// Manages the current authentication state
class AuthStateNotifier extends StateNotifier<AsyncValue<User?>> {
  final AuthRepository _authRepository;
  final SessionService _sessionService;

  AuthStateNotifier({
    required AuthRepository authRepository,
    required SessionService sessionService,
    required PermissionService permissionService,
  })  : _authRepository = authRepository,
        _sessionService = sessionService,
        super(const AsyncValue.data(null));

  /// Check if owner account exists
  Future<bool> hasOwnerAccount() async {
    try {
      return await _authRepository.hasOwnerAccount();
    } catch (e) {
      AppLogger.error('Failed to check owner account', e);
      return false;
    }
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
}

// ==============================================================================
// RIVERPOD PROVIDERS
// ==============================================================================

/// Auth repository provider
final authRepositoryProvider = FutureProvider<AuthRepository>((ref) async {
  final db = await DatabaseService().database;
  return AuthRepository(db);
});

/// Session service provider (singleton)
final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService();
});

/// Permission service provider
final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionService();
});

/// Auth state provider
/// Manages current user authentication state
final authStateProvider = StateNotifierProvider<AuthStateNotifier, AsyncValue<User?>>(
  (ref) {
    final authRepo = ref.watch(authRepositoryProvider);
    final sessionService = ref.watch(sessionServiceProvider);
    final permissionService = ref.watch(permissionServiceProvider);

    return authRepo.whenData((repo) {
      return AuthStateNotifier(
        authRepository: repo,
        sessionService: sessionService,
        permissionService: permissionService,
      );
    }).whenData((notifier) => notifier).maybeWhen(
          error: (error, stackTrace) {
            AppLogger.error('Failed to initialize auth provider', error, stackTrace);
            return AuthStateNotifier(
              authRepository: AuthRepository(null as dynamic),
              sessionService: sessionService,
              permissionService: permissionService,
            );
          },
          orElse: () {
            return AuthStateNotifier(
              authRepository: AuthRepository(null as dynamic),
              sessionService: sessionService,
              permissionService: permissionService,
            );
          },
        );
  },
);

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
  final authRepo = await ref.watch(authRepositoryProvider.future);
  return authRepo.getAllActiveUsers();
});

/// Owner user provider
final ownerUserProvider = FutureProvider<User?>((ref) async {
  final authRepo = await ref.watch(authRepositoryProvider.future);
  return authRepo.getOwner();
});

/// All employees provider
final allEmployeesProvider = FutureProvider<List<User>>((ref) async {
  final authRepo = await ref.watch(authRepositoryProvider.future);
  return authRepo.getAllEmployees();
});

/// Has owner account provider
final hasOwnerAccountProvider = FutureProvider<bool>((ref) async {
  final authRepo = await ref.watch(authRepositoryProvider.future);
  return authRepo.hasOwnerAccount();
});

/// Has any users provider
final hasAnyUsersProvider = FutureProvider<bool>((ref) async {
  final authRepo = await ref.watch(authRepositoryProvider.future);
  return authRepo.hasAnyUsers();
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
