import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/google_drive_backup_service.dart';
import '../screens/backup_screen.dart';
import '../screens/general_settings_screen.dart';
import '../screens/business_settings_screen.dart';
import '../screens/account_settings_screen.dart';

/// Settings Screen
/// Allows users to configure app settings
class SettingsScreen extends ConsumerWidget {
  final bool showCloudOnly;
  
  const SettingsScreen({
    Key? key,
    this.showCloudOnly = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Settings',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // General Section
            _buildSettingsSection(
              context,
              'General',
              [
                _buildSettingsTile(
                  context,
                  Icons.language,
                  'Language',
                  'English',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GeneralSettingsScreen(),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.brightness_6,
                  'Theme',
                  'Light',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GeneralSettingsScreen(),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.currency_exchange,
                  'Currency',
                  'USD',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GeneralSettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),

            // Business Section
            _buildSettingsSection(
              context,
              'Business',
              [
                _buildSettingsTile(
                  context,
                  Icons.store,
                  'Business Name',
                  'Your Business',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BusinessSettingsScreen(),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.location_on,
                  'Business Address',
                  'Configure',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BusinessSettingsScreen(),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.phone,
                  'Business Phone',
                  'Configure',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BusinessSettingsScreen(),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.email,
                  'Business Email',
                  'Configure',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BusinessSettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),

            // Data & Privacy Section
            _buildSettingsSection(
              context,
              'Data & Privacy',
              [
                _buildSettingsTile(
                  context,
                  Icons.backup,
                  'Backup Data',
                  'Create and manage backups',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BackupScreen(),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.cloud_upload,
                  'Google Drive Sync',
                  'Upload backups to cloud',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BackupScreen(showCloudOnly: true),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.lock,
                  'Privacy Policy',
                  'View',
                  () => _showPrivacyPolicy(context),
                ),
              ],
            ),

            // Account Section
            _buildSettingsSection(
              context,
              'Account',
              [
                _buildSettingsTile(
                  context,
                  Icons.vpn_key,
                  'Change PIN',
                  'Update your PIN',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AccountSettingsScreen(),
                    ),
                  ),
                ),
                _buildSettingsTile(
                  context,
                  Icons.logout,
                  'Logout',
                  'Sign out of your account',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AccountSettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),

            // About Section
            _buildSettingsSection(
              context,
              'About',
              [
                _buildSettingsTile(
                  context,
                  Icons.info,
                  'App Version',
                  'v${AppConstants.appVersion}',
                  null,
                ),
                _buildSettingsTile(
                  context,
                  Icons.copyright,
                  'About TuckPro',
                  'Business Management System',
                  () => _showAbout(context),
                ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gray200),
          ),
          child: Column(
            children: List.generate(
              children.length,
              (index) => Column(
                children: [
                  children[index],
                  if (index < children.length - 1)
                    Divider(
                      height: 1,
                      color: AppColors.gray200,
                      indent: 60,
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildSettingsTile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.textSecondary,
              ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your data is secure',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'TuckPro respects your privacy. All business data is stored locally on your device and backed up securely. We do not share your personal or business information with third parties.',
              ),
              const SizedBox(height: 16),
              Text(
                'Data Storage',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                '• All data is stored locally on your device\n'
                '• Optional cloud backups are encrypted\n'
                '• You have full control over your data\n'
                '• No tracking or analytics',
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'TuckPro',
      applicationVersion: 'v${AppConstants.appVersion}',
      applicationLegalese:
          'TuckPro is a comprehensive business management system designed to help you manage your inventory, sales, and operations efficiently.',
      children: [
        const SizedBox(height: 16),
        Text(
          'Features:',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          '• Product & Inventory Management\n'
          '• Sales & Point of Sale (POS)\n'
          '• Supplier Management\n'
          '• Expense Tracking\n'
          '• Employee Management\n'
          '• Business Analytics & Reports',
        ),
      ],
    );
  }
}
