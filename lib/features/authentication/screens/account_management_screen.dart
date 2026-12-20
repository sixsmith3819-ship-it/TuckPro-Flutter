import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../providers/auth_provider.dart';
import '../widgets/pin_keypad.dart';
import '../../../core/database/database_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../services/permission_service.dart';

/// Account management and switching screen
/// Allows viewing current account info, switching accounts, and managing employees
class AccountManagementScreen extends ConsumerStatefulWidget {
  const AccountManagementScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AccountManagementScreen> createState() =>
      _AccountManagementScreenState();
}

class _AccountManagementScreenState
    extends ConsumerState<AccountManagementScreen> {
  late AuthRepository _authRepository;
  List<User> _activeUsers = [];
  bool _isLoading = false;
  String? _errorMessage;
  int _selectedTab = 0; // 0: current user, 1: all users, 2: settings

  @override
  void initState() {
    super.initState();
    _initializeAndLoad();
  }

  /// Initialize repository and load users
  Future<void> _initializeAndLoad() async {
    try {
      final db = await DatabaseService().database;
      _authRepository = AuthRepository(db);
      await _loadActiveUsers();
    } catch (e) {
      AppLogger.error('Failed to initialize', e);
      _showError('Failed to initialize application');
    }
  }

  /// Initialize the auth repository
  void _initializeRepository() async {
    try {
      final db = await DatabaseService().database;
      _authRepository = AuthRepository(db);
    } catch (e) {
      AppLogger.error('Failed to initialize auth repository', e);
      _showError('Failed to initialize application');
    }
  }

  /// Load all active users
  Future<void> _loadActiveUsers() async {
    if (!mounted) return;

    try {
      setState(() {
        _isLoading = true;
      });

      final users = await _authRepository.getAllActiveUsers();

      if (mounted) {
        setState(() {
          _activeUsers = users;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      AppLogger.error('Failed to load active users', e);
      if (mounted) {
        _showError('Failed to load user list: $e');
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Show error message
  void _showError(String message) {
    setState(() {
      _errorMessage = message;
    });
  }

  /// Clear error message
  void _clearError() {
    setState(() {
      _errorMessage = null;
    });
  }

  /// Build current user section
  Widget _buildCurrentUserSection(User currentUser) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
                child: Center(
                  child: Icon(
                    currentUser.isOwner ? Icons.person_4 : Icons.person,
                    size: 32,
                    color: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                currentUser.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: currentUser.isOwner
                      ? AppColors.success.withOpacity(0.2)
                      : AppColors.info.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  currentUser.getRoleString(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: currentUser.isOwner
                        ? AppColors.success
                        : AppColors.info,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // User info grid
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                title: 'User Type',
                value: currentUser.isOwner ? 'Owner' : 'Employee',
                icon: Icons.badge,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInfoCard(
                title: 'Status',
                value: currentUser.isActive ? 'Active' : 'Inactive',
                icon: Icons.check_circle,
              ),
            ),
          ],
        ),
        if (currentUser.lastLogin != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _buildInfoCard(
              title: 'Last Login',
              value: _formatDate(currentUser.lastLogin!),
              icon: Icons.history,
            ),
          ),
        const SizedBox(height: 24),
        // Action buttons
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  // TODO: Navigate to change PIN screen
                  _showChangePin(currentUser);
                },
                icon: const Icon(Icons.lock),
                label: const Text('Change PIN'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  _showLogoutConfirmation();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
        if (currentUser.isOwner) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              _showDeleteAccountDialog(currentUser);
            },
            icon: const Icon(Icons.delete_forever),
            label: const Text('Delete My Account'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: AppColors.white,
              minimumSize: const Size(double.infinity, 44),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ],
    );
  }

  /// Build info card
  Widget _buildInfoCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.gray300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Build all users section
  Widget _buildAllUsersSection(User currentUser) {
    if (_activeUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 48, color: AppColors.gray400),
            const SizedBox(height: 12),
            Text(
              'No users available',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Add new employee button (owner only)
        if (currentUser.isOwner)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _showCreateEmployeeDialog(),
              icon: const Icon(Icons.person_add),
              label: const Text('Add New Employee'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: AppColors.white,
                minimumSize: const Size(double.infinity, 44),
              ),
            ),
          ),
        // User list
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _activeUsers.length,
          itemBuilder: (context, index) {
            final user = _activeUsers[index];
            return _buildUserTile(user, currentUser);
          },
        ),
      ],
    );
  }

  /// Build user tile
  Widget _buildUserTile(User user, User currentUser) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.gray300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: user.isOwner ? AppColors.success : AppColors.info,
          ),
          child: Center(
            child: Icon(
              user.isOwner ? Icons.person_4 : Icons.person,
              color: AppColors.white,
              size: 20,
            ),
          ),
        ),
        title: Text(
          user.name,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          user.getRoleString(),
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
        trailing: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: 'Switch User',
                child: IconButton(
                  icon: const Icon(Icons.login, size: 20),
                  onPressed: () {
                    _showSwitchUserDialog(user);
                  },
                  color: AppColors.primary,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  padding: EdgeInsets.zero,
                ),
              ),
              // Owner can modify employee passwords and delete employees
              if (currentUser.isOwner && user.isEmployee) ...[
                Tooltip(
                  message: 'Change Password',
                  child: IconButton(
                    icon: const Icon(Icons.vpn_key, size: 20),
                    onPressed: _isLoading
                        ? null
                        : () {
                            _showChangeEmployeePasswordDialog(user);
                          },
                    color: AppColors.primary,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                  ),
                ),
                Tooltip(
                  message: 'Delete Employee',
                  child: IconButton(
                    icon: const Icon(Icons.delete, size: 20),
                    onPressed: _isLoading
                        ? null
                        : () {
                            _showDeleteEmployeeDialog(user);
                          },
                    color: AppColors.error,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ],
              // Deactivate/reactivate option
              if (user.isActive && currentUser.isOwner)
                Tooltip(
                  message: 'Deactivate',
                  child: IconButton(
                    icon: const Icon(Icons.block, size: 20),
                    onPressed: () {
                      _showDeactivateUserDialog(user);
                    },
                    color: AppColors.error,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                  ),
                )
              else if (!user.isActive && currentUser.isOwner)
                Tooltip(
                  message: 'Reactivate',
                  child: IconButton(
                    icon: const Icon(Icons.check_circle, size: 20),
                    onPressed: () {
                      _showReactivateUserDialog(user);
                    },
                    color: AppColors.success,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Show switch user dialog
  void _showSwitchUserDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => SwitchUserDialog(user: user),
    );
  }

  /// Show deactivate user dialog
  void _showDeactivateUserDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate User'),
        content: Text(
          'Are you sure you want to deactivate ${user.name}? '
          'They will not be able to log in until reactivated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deactivateUser(user);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
  }

  /// Show reactivate user dialog
  void _showReactivateUserDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reactivate User'),
        content: Text('Are you sure you want to reactivate ${user.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _reactivateUser(user);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text('Reactivate'),
          ),
        ],
      ),
    );
  }

  /// Deactivate user
  Future<void> _deactivateUser(User user) async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _authRepository.deactivateUser(user.id);
      _loadActiveUsers();
      _clearError();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.name} has been deactivated'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      _showError('Failed to deactivate user: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Reactivate user
  Future<void> _reactivateUser(User user) async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _authRepository.reactivateUser(user.id);
      _loadActiveUsers();
      _clearError();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.name} has been reactivated'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      _showError('Failed to reactivate user: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Show change PIN dialog
  void _showChangePin(User user) {
    final oldPinController = TextEditingController();
    final newPinController = TextEditingController();
    final confirmPinController = TextEditingController();
    bool _changingPin = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Change PIN'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: oldPinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'Current PIN',
                      hintText: 'Enter 6-digit PIN',
                      prefixIcon: const Icon(Icons.lock),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: newPinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'New PIN',
                      hintText: 'Enter 6-digit PIN',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: confirmPinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'Confirm New PIN',
                      hintText: 'Re-enter new PIN',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _changingPin
                  ? null
                  : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _changingPin
                  ? null
                  : () async {
                      setDialogState(() {
                        _changingPin = true;
                      });

                      try {
                        final oldPin = oldPinController.text.trim();
                        final newPin = newPinController.text.trim();
                        final confirmPin = confirmPinController.text.trim();

                        if (oldPin.isEmpty ||
                            newPin.isEmpty ||
                            confirmPin.isEmpty) {
                          _showError('All fields are required');
                          setDialogState(() {
                            _changingPin = false;
                          });
                          return;
                        }

                        if (newPin != confirmPin) {
                          _showError('New PINs do not match');
                          setDialogState(() {
                            _changingPin = false;
                          });
                          return;
                        }

                        if (oldPin == newPin) {
                          _showError(
                            'New PIN must be different from current PIN',
                          );
                          setDialogState(() {
                            _changingPin = false;
                          });
                          return;
                        }

                        if (newPin.length != 6 || confirmPin.length != 6) {
                          _showError('PIN must be exactly 6 digits');
                          setDialogState(() {
                            _changingPin = false;
                          });
                          return;
                        }

                        final authNotifier = ref.read(
                          authStateProvider.notifier,
                        );
                        await authNotifier.changePin(
                          oldPin: oldPin,
                          newPin: newPin,
                        );

                        if (mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('PIN changed successfully'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        _showError('Failed to change PIN: $e');
                        setDialogState(() {
                          _changingPin = false;
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: _changingPin
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.white),
                      ),
                    )
                  : const Text('Change PIN'),
            ),
          ],
        ),
      ),
    );
  }

  /// Show create employee dialog
  void _showCreateEmployeeDialog() {
    final nameController = TextEditingController();
    final pinController = TextEditingController();
    final confirmPinController = TextEditingController();
    bool _isCreating = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create New Employee'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    enabled: !_isCreating,
                    decoration: InputDecoration(
                      labelText: 'Employee Name',
                      hintText: 'Enter full name',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pinController,
                    enabled: !_isCreating,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'PIN',
                      hintText: 'Enter 6-digit PIN',
                      prefixIcon: const Icon(Icons.lock),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: confirmPinController,
                    enabled: !_isCreating,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'Confirm PIN',
                      hintText: 'Re-enter PIN',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isCreating ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _isCreating
                  ? null
                  : () async {
                      setDialogState(() {
                        _isCreating = true;
                      });

                      try {
                        final name = nameController.text.trim();
                        final pin = pinController.text.trim();
                        final confirmPin = confirmPinController.text.trim();

                        // Validation
                        if (name.isEmpty) {
                          _showError('Name is required');
                          setDialogState(() {
                            _isCreating = false;
                          });
                          return;
                        }

                        if (pin.isEmpty || confirmPin.isEmpty) {
                          _showError('PIN is required');
                          setDialogState(() {
                            _isCreating = false;
                          });
                          return;
                        }

                        if (pin != confirmPin) {
                          _showError('PINs do not match');
                          setDialogState(() {
                            _isCreating = false;
                          });
                          return;
                        }

                        if (pin.length != 6 || confirmPin.length != 6) {
                          _showError('PIN must be exactly 6 digits');
                          setDialogState(() {
                            _isCreating = false;
                          });
                          return;
                        }

                        // Create employee
                        await _authRepository.createEmployee(
                          name: name,
                          pin: pin,
                        );

                        _loadActiveUsers();
                        _clearError();

                        if (mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Employee $name created successfully',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        _showError('Failed to create employee: $e');
                        setDialogState(() {
                          _isCreating = false;
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
              ),
              child: _isCreating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.white),
                      ),
                    )
                  : const Text('Create Employee'),
            ),
          ],
        ),
      ),
    );
  }

  /// Show change employee password dialog
  void _showChangeEmployeePasswordDialog(User employee) {
    final newPinController = TextEditingController();
    final confirmPinController = TextEditingController();
    bool _isChanging = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Change PIN for ${employee.name}'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: newPinController,
                    enabled: !_isChanging,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'New PIN',
                      hintText: 'Enter 6-digit PIN',
                      prefixIcon: const Icon(Icons.lock),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: confirmPinController,
                    enabled: !_isChanging,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: 'Confirm PIN',
                      hintText: 'Re-enter PIN',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isChanging ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _isChanging
                  ? null
                  : () async {
                      setDialogState(() {
                        _isChanging = true;
                      });

                      try {
                        final newPin = newPinController.text.trim();
                        final confirmPin = confirmPinController.text.trim();

                        if (newPin.isEmpty || confirmPin.isEmpty) {
                          _showError('PIN is required');
                          setDialogState(() {
                            _isChanging = false;
                          });
                          return;
                        }

                        if (newPin != confirmPin) {
                          _showError('PINs do not match');
                          setDialogState(() {
                            _isChanging = false;
                          });
                          return;
                        }

                        if (newPin.length != 6) {
                          _showError('PIN must be exactly 6 digits');
                          setDialogState(() {
                            _isChanging = false;
                          });
                          return;
                        }

                        // Update password
                        await _authRepository.updateEmployeePassword(
                          employeeId: employee.id,
                          newPin: newPin,
                        );

                        _clearError();

                        if (mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('PIN updated for ${employee.name}'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        _showError('Failed to update PIN: $e');
                        setDialogState(() {
                          _isChanging = false;
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: _isChanging
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.white),
                      ),
                    )
                  : const Text('Update PIN'),
            ),
          ],
        ),
      ),
    );
  }

  /// Show delete employee dialog
  void _showDeleteEmployeeDialog(User employee) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Employee'),
        content: RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.bodyMedium,
            children: [
              const TextSpan(
                text: 'Are you sure you want to permanently delete ',
              ),
              TextSpan(
                text: employee.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(
                text:
                    '? This action cannot be undone and will remove all associated data.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteEmployee(employee);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Delete employee
  Future<void> _deleteEmployee(User employee) async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _authRepository.deleteEmployee(employee.id);
      _loadActiveUsers();
      _clearError();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${employee.name} has been deleted'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      _showError('Failed to delete employee: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Show logout confirmation
  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final authNotifier = ref.read(authStateProvider.notifier);
              await authNotifier.logout();
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  /// Show delete account confirmation dialog (Owner only)
  void _showDeleteAccountDialog(User currentUser) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.bodyMedium,
            children: [
              const TextSpan(
                text: 'Are you sure you want to permanently delete your account? ',
              ),
              TextSpan(
                text: 'This action cannot be undone',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const TextSpan(
                text: ' and will remove all your data, products, sales history, and employees from the system.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteOwnAccount(currentUser);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            child: const Text('Delete My Account'),
          ),
        ],
      ),
    );
  }

  /// Delete owner's own account
  Future<void> _deleteOwnAccount(User currentUser) async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Delete the owner account
      await _authRepository.deleteUser(currentUser.id);
      _clearError();

      if (mounted) {
        // Logout and redirect to login
        final authNotifier = ref.read(authStateProvider.notifier);
        await authNotifier.logout();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Account deleted successfully'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.of(context).pushReplacementNamed('/login');
        }
      }
    } catch (e) {
      _showError('Failed to delete account: ${e.toString()}');
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Format date string
  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Account Management'),
        backgroundColor: AppColors.white,
        elevation: 1,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Error message
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight.withOpacity(0.1),
                      border: Border.all(
                        color: AppColors.error.withOpacity(0.3),
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // Current user section
                if (currentUser != null) ...[
                  Text(
                    'Current Account',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildCurrentUserSection(currentUser),
                ],
                const SizedBox(height: 32),
                // All users section
                Text(
                  'All Users (${_activeUsers.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (currentUser != null) _buildAllUsersSection(currentUser!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Switch user dialog
class SwitchUserDialog extends ConsumerStatefulWidget {
  final User user;

  const SwitchUserDialog({Key? key, required this.user}) : super(key: key);

  @override
  ConsumerState<SwitchUserDialog> createState() => _SwitchUserDialogState();
}

class _SwitchUserDialogState extends ConsumerState<SwitchUserDialog> {
  String _pin = '';
  bool _isLoading = false;
  String? _errorMessage;

  void _onPinComplete(String pin) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authNotifier = ref.read(authStateProvider.notifier);
      await authNotifier.switchUser(userId: widget.user.id, pin: pin);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Switched to ${widget.user.name}'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Invalid PIN';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Switch to ${widget.user.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (!_isLoading)
            SizedBox(
              height: 300,
              child: PinKeypad(
                maxLength: 6,
                title: 'Enter PIN to switch',
                onPinChanged: (pin) {
                  setState(() => _pin = pin);
                },
                onComplete: _onPinComplete,
              ),
            )
          else
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text('Authenticating...'),
              ],
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
