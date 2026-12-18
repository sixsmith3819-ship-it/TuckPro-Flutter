import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../services/permission_service.dart';
import '../../../app/theme/colors.dart';

/// Authentication guard widget
/// Protects screens that require authentication
class AuthGuard extends ConsumerWidget {
  final Widget child;
  final UserRole? requiredRole;
  final List<Permission>? requiredPermissions;
  final bool requireAllPermissions;
  final Widget? fallback;

  const AuthGuard({
    Key? key,
    required this.child,
    this.requiredRole,
    this.requiredPermissions,
    this.requireAllPermissions = false,
    this.fallback,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final currentUser = authState.whenData((user) => user).value;

    // Check if user is logged in
    if (currentUser == null) {
      return fallback ??
          _buildAccessDenied(
            context,
            'Please log in to continue',
            'You need to be logged in to access this screen.',
          );
    }

    // Check role requirement
    if (requiredRole != null && currentUser.role != requiredRole) {
      return fallback ??
          _buildAccessDenied(
            context,
            'Access Denied',
            'You do not have the required role to access this screen.',
          );
    }

    // Check permissions requirement
    if (requiredPermissions != null && requiredPermissions!.isNotEmpty) {
      final permissionService = ref.watch(permissionServiceProvider);

      late bool hasRequiredPermissions;
      if (requireAllPermissions) {
        hasRequiredPermissions =
            permissionService.hasAllPermissions(currentUser, requiredPermissions!);
      } else {
        hasRequiredPermissions =
            permissionService.hasAnyPermission(currentUser, requiredPermissions!);
      }

      if (!hasRequiredPermissions) {
        return fallback ??
            _buildAccessDenied(
              context,
              'Permission Denied',
              'You do not have permission to access this screen.',
            );
      }
    }

    // All checks passed
    return child;
  }

  /// Build access denied screen
  Widget _buildAccessDenied(BuildContext context, String title, String message) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Access Denied'),
        backgroundColor: AppColors.white,
        elevation: 1,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 64,
                color: AppColors.error,
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                ),
                child: Text(
                  'Go Back',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.white,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Role-based access guard
/// Only allows users with specific role
class RoleGuard extends ConsumerWidget {
  final Widget child;
  final UserRole requiredRole;
  final Widget? fallback;

  const RoleGuard({
    Key? key,
    required this.child,
    required this.requiredRole,
    this.fallback,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AuthGuard(
      requiredRole: requiredRole,
      fallback: fallback,
      child: child,
    );
  }
}

/// Owner-only access guard
class OwnerGuard extends ConsumerWidget {
  final Widget child;
  final Widget? fallback;

  const OwnerGuard({
    Key? key,
    required this.child,
    this.fallback,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RoleGuard(
      requiredRole: UserRole.owner,
      fallback: fallback,
      child: child,
    );
  }
}

/// Permission-based access guard
class PermissionGuard extends ConsumerWidget {
  final Widget child;
  final List<Permission> requiredPermissions;
  final bool requireAll;
  final Widget? fallback;

  const PermissionGuard({
    Key? key,
    required this.child,
    required this.requiredPermissions,
    this.requireAll = false,
    this.fallback,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AuthGuard(
      requiredPermissions: requiredPermissions,
      requireAllPermissions: requireAll,
      fallback: fallback,
      child: child,
    );
  }
}

/// Session timeout guard
/// Logs out user if session has timed out
class SessionTimeoutGuard extends ConsumerWidget {
  final Widget child;

  const SessionTimeoutGuard({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionTimeout = ref.watch(sessionTimeoutProvider);

    return sessionTimeout.when(
      data: (hasTimedOut) {
        if (hasTimedOut) {
          // Auto-logout on timeout
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final authNotifier = ref.read(authStateProvider.notifier);
            authNotifier.logout();

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Your session has expired. Please log in again.',
                ),
                backgroundColor: AppColors.warning,
              ),
            );
          });

          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          );
        }

        return child;
      },
      loading: () => child,
      error: (error, stackTrace) => child,
    );
  }
}
