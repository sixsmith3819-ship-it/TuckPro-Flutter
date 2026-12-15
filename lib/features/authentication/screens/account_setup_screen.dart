import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../widgets/pin_keypad.dart';
import '../../../core/database/database_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/security/pin_service.dart';

/// Account setup screen for initial owner account creation
/// Only shown on first app launch
class AccountSetupScreen extends ConsumerStatefulWidget {
  const AccountSetupScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AccountSetupScreen> createState() => _AccountSetupScreenState();
}

class _AccountSetupScreenState extends ConsumerState<AccountSetupScreen> {
  late AuthRepository _authRepository;
  final _nameController = TextEditingController();
  String _pin = '';
  String _confirmPin = '';
  bool _showPinKeypad = false;
  bool _showConfirmKeypad = false;
  bool _isLoading = false;
  String? _errorMessage;
  int _currentStep = 0; // 0: name, 1: PIN, 2: confirm PIN, 3: create

  @override
  void initState() {
    super.initState();
    _initializeRepository();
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

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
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

  /// Validate owner name
  bool _validateName() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showError('Business owner name is required');
      return false;
    }

    if (name.length < 2) {
      _showError('Name must be at least 2 characters');
      return false;
    }

    if (name.length > 100) {
      _showError('Name is too long (max 100 characters)');
      return false;
    }

    _clearError();
    return true;
  }

  /// Move to PIN entry step
  void _proceedToPin() {
    if (_validateName()) {
      setState(() {
        _currentStep = 1;
        _showPinKeypad = true;
      });
    }
  }

  /// Handle initial PIN entry
  void _onPinChanged(String pin) {
    setState(() {
      _pin = pin;
      _clearError();
    });
  }

  /// Handle initial PIN complete
  void _onPinComplete(String pin) {
    if (_validatePin(pin)) {
      setState(() {
        _currentStep = 2;
        _showPinKeypad = false;
        _showConfirmKeypad = true;
      });
    }
  }

  /// Validate PIN format
  bool _validatePin(String pin) {
    final validation = PinService.validatePinFormat(pin);
    if (validation != null) {
      _showError(validation);
      return false;
    }
    _clearError();
    return true;
  }

  /// Handle confirm PIN entry
  void _onConfirmPinChanged(String pin) {
    setState(() {
      _confirmPin = pin;
      _clearError();
    });
  }

  /// Handle confirm PIN complete
  void _onConfirmPinComplete(String pin) {
    if (_validatePin(pin)) {
      if (pin != _pin) {
        _showError('PINs do not match. Please try again.');
        setState(() {
          _confirmPin = '';
        });
      } else {
        // PINs match, proceed to create account
        _createOwnerAccount();
      }
    }
  }

  /// Create the owner account
  void _createOwnerAccount() async {
    setState(() {
      _isLoading = true;
      _currentStep = 3;
    });

    try {
      AppLogger.authentication('Creating owner account');

      final name = _nameController.text.trim();

      final userId = await _authRepository.createUser(
        name: name,
        role: UserRole.owner,
        pin: _pin,
      );

      AppLogger.authentication('Owner account created successfully: $userId');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Show success and navigate back to login
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Owner account created successfully!'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 2),
          ),
        );

        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            // Navigate back to login screen
            Navigator.of(context).pop();
          }
        });
      }
    } on ValidationException catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
      AppLogger.error('Validation error', e);
    } on AppException catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to create account: ${e.message}';
      });
      AppLogger.error('Account creation error', e);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'An unexpected error occurred. Please try again.';
      });
      AppLogger.error('Unexpected account creation error', e);
    }
  }

  /// Build name entry step
  Widget _buildNameStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business Owner Name',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          enabled: !_isLoading && _currentStep == 0,
          decoration: InputDecoration(
            hintText: 'Enter your name',
            prefixIcon: const Icon(Icons.person, color: AppColors.primary),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 2,
              ),
            ),
            filled: true,
            fillColor: AppColors.gray50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          onChanged: (value) {
            _clearError();
          },
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _currentStep == 0 && !_isLoading ? _proceedToPin : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Next',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ),
      ],
    );
  }

  /// Build PIN entry step
  Widget _buildPinStep() {
    return Column(
      children: [
        Text(
          'Create Your PIN',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose a 6-digit PIN to secure your account',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        if (_showPinKeypad)
          PinKeypad(
            maxLength: 6,
            title: 'Enter PIN',
            onPinChanged: _onPinChanged,
            onComplete: _onPinComplete,
          ),
      ],
    );
  }

  /// Build confirm PIN step
  Widget _buildConfirmPinStep() {
    return Column(
      children: [
        Text(
          'Confirm Your PIN',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Enter your PIN again to confirm',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        if (_showConfirmKeypad)
          PinKeypad(
            maxLength: 6,
            title: 'Confirm PIN',
            onPinChanged: _onConfirmPinChanged,
            onComplete: _onConfirmPinComplete,
          ),
      ],
    );
  }

  /// Build loading step
  Widget _buildLoadingStep() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(
          color: AppColors.primary,
        ),
        const SizedBox(height: 20),
        Text(
          'Creating your account...',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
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

  /// Build progress indicator
  Widget _buildProgressIndicator() {
    return Column(
      children: [
        Row(
          children: [
            _buildStepCircle(0, 'Name'),
            Expanded(
              child: Container(
                height: 2,
                color: _currentStep > 0 ? AppColors.primary : AppColors.gray300,
              ),
            ),
            _buildStepCircle(1, 'PIN'),
            Expanded(
              child: Container(
                height: 2,
                color: _currentStep > 1 ? AppColors.primary : AppColors.gray300,
              ),
            ),
            _buildStepCircle(2, 'Confirm'),
          ],
        ),
      ],
    );
  }

  /// Build individual step circle
  Widget _buildStepCircle(int step, String label) {
    final isActive = _currentStep >= step;
    final isComplete = _currentStep > step;

    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? AppColors.primary : AppColors.gray300,
          ),
          child: Center(
            child: isComplete
                ? const Icon(Icons.check, color: AppColors.white, size: 20)
                : Text(
                    '${step + 1}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: isActive ? AppColors.primary : AppColors.gray500,
                fontSize: 11,
              ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 1,
        title: Text(
          'Create Owner Account',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        centerTitle: true,
        leading: _currentStep == 0 && !_isLoading
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Progress indicator
                _buildProgressIndicator(),
                const SizedBox(height: 32),

                // Header
                Icon(
                  Icons.shopping_cart,
                  size: 48,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Setup TuckPro',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Set up your business account to get started',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  textAlign: TextAlign.center,
                ),

                // Error message
                const SizedBox(height: 20),
                _buildErrorMessage(),

                // Step content
                const SizedBox(height: 32),
                if (_currentStep == 0) _buildNameStep(),
                if (_currentStep == 1) _buildPinStep(),
                if (_currentStep == 2) _buildConfirmPinStep(),
                if (_currentStep == 3) _buildLoadingStep(),

                // Helper text
                if (_currentStep > 0 && _currentStep < 3)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: AppColors.info,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _currentStep == 1
                                ? 'Your PIN must be 6 digits long'
                                : 'Make sure your PIN is correct',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                          ),
                        ),
                      ],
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
