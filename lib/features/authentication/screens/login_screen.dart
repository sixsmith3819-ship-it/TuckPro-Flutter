import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../widgets/pin_keypad.dart';
import '../../../core/database/database_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/exceptions/app_exceptions.dart';

/// Login screen for TuckPro
/// Allows user selection and PIN entry
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late AuthRepository _authRepository;
  String? _selectedUserId;
  String _pin = '';
  bool _isLoading = false;
  String? _errorMessage;
  List<User> _activeUsers = [];

  @override
  void initState() {
    super.initState();
    _initializeRepository();
    _loadActiveUsers();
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

  /// Load all active users from database
  void _loadActiveUsers() async {
    try {
      final users = await _authRepository.getAllActiveUsers();
      setState(() {
        _activeUsers = users;
        // Auto-select first user if available
        if (users.isNotEmpty && _selectedUserId == null) {
          _selectedUserId = users.first.id;
        }
      });
    } catch (e) {
      AppLogger.error('Failed to load active users', e);
      _showError('Failed to load user list');
    }
  }

  /// Handle PIN input change
  void _onPinChanged(String pin) {
    setState(() {
      _pin = pin;
      _errorMessage = null; // Clear error on new input
    });
  }

  /// Handle PIN complete (when user enters full PIN)
  void _onPinComplete(String pin) {
    _authenticateUser(pin);
  }

  /// Authenticate user with PIN
  void _authenticateUser(String pin) async {
    if (_selectedUserId == null) {
      _showError('Please select a user');
      return;
    }

    if (pin.isEmpty) {
      _showError('PIN cannot be empty');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      AppLogger.authentication('Attempting login for user: $_selectedUserId');

      final user = await _authRepository.authenticate(
        userId: _selectedUserId!,
        pin: pin,
      );

      AppLogger.authentication('User authenticated successfully: ${user.id}');

      if (mounted) {
        // Clear PIN on success
        setState(() {
          _pin = '';
          _isLoading = false;
        });

        // Navigate to appropriate dashboard
        // For now, just show success message
        _showSuccessAndNavigate(user);
      }
    } on InvalidCredentialsException catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Invalid PIN. Please try again.';
        _pin = '';
      });
      AppLogger.authentication('Authentication failed: ${e.message}');
    } on UserNotFoundException catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'User not found. Please try again.';
        _pin = '';
      });
      AppLogger.authentication('User not found: ${e.message}');
    } on AppException catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Authentication failed: ${e.message}';
        _pin = '';
      });
      AppLogger.error('Authentication error', e);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'An unexpected error occurred. Please try again.';
        _pin = '';
      });
      AppLogger.error('Unexpected authentication error', e);
    }
  }

  /// Show error message
  void _showError(String message) {
    setState(() {
      _errorMessage = message;
    });
  }

  /// Show success message and navigate
  void _showSuccessAndNavigate(User user) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Welcome, ${user.name}!'),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );

    // TODO: Navigate to appropriate dashboard based on user role
    // if (user.isOwner) {
    //   context.go(AppRoutes.ownerDashboard);
    // } else {
    //   context.go(AppRoutes.employeeDashboard);
    // }

    // For now, just show a message
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.getRoleString()} Dashboard - Coming Soon'),
            backgroundColor: AppColors.info,
          ),
        );
      }
    });
  }

  /// Build user dropdown
  Widget _buildUserSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select User',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.gray300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: _activeUsers.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  child: Text(
                    'No users available',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                )
              : DropdownButton<String>(
                  value: _selectedUserId,
                  isExpanded: true,
                  underline: const SizedBox(),
                  borderRadius: BorderRadius.circular(8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  items: _activeUsers.map((user) {
                    return DropdownMenuItem<String>(
                      value: user.id,
                      child: Row(
                        children: [
                          Icon(
                            user.isOwner ? Icons.person_4 : Icons.person,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              user.name,
                              style: Theme.of(context).textTheme.bodyMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            user.getRoleString(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (userId) {
                    if (userId != null) {
                      setState(() {
                        _selectedUserId = userId;
                        _pin = '';
                        _errorMessage = null;
                      });
                    }
                  },
                ),
        ),
      ],
    );
  }

  /// Build error message display
  Widget _buildErrorMessage() {
    if (_errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.errorLight.withOpacity(0.1),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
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
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build PIN entry status
  Widget _buildPinStatus() {
    if (_pin.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Enter your PIN to continue',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        'PIN: ${_pin.replaceAll(RegExp(r'.'), '•')} (${_pin.length}/6)',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: _isLoading ? AppColors.textSecondary : AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
        textAlign: TextAlign.center,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Header
                const SizedBox(height: 40),
                Icon(
                  Icons.shopping_cart,
                  size: 60,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'TuckPro',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Business Manager',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),

                // Welcome message
                const SizedBox(height: 40),
                Text(
                  'Welcome Back',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Select your account and enter your PIN to continue',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  textAlign: TextAlign.center,
                ),

                // User selector
                const SizedBox(height: 32),
                _buildUserSelector(),

                // Error message
                if (_errorMessage != null) ...[
                  const SizedBox(height: 20),
                  _buildErrorMessage(),
                ],

                // PIN entry status
                const SizedBox(height: 20),
                _buildPinStatus(),

                // PIN Keypad
                const SizedBox(height: 24),
                if (!_isLoading)
                  Opacity(
                    opacity: _selectedUserId != null ? 1.0 : 0.5,
                    child: IgnorePointer(
                      ignoring: _selectedUserId == null,
                      child: PinKeypad(
                        maxLength: 6,
                        title: 'Enter PIN',
                        onPinChanged: _onPinChanged,
                        onComplete: _onPinComplete,
                      ),
                    ),
                  )
                else
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      const CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Authenticating...',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),

                // Footer - Create Account Link
                const SizedBox(height: 32),
                Divider(color: AppColors.gray300, height: 1),
                const SizedBox(height: 20),
                Text(
                  'Need to create an account?',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    // TODO: Navigate to account setup screen
                    // context.go(AppRoutes.accountSetup);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Account Setup - Coming Soon'),
                        backgroundColor: AppColors.info,
                      ),
                    );
                  },
                  child: Text(
                    'Create Owner Account',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
