import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/google_drive_backup_service.dart';

/// Backup Screen
/// Manage local and cloud backups
class BackupScreen extends ConsumerStatefulWidget {
  final bool showCloudOnly;

  const BackupScreen({
    Key? key,
    this.showCloudOnly = false,
  }) : super(key: key);

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  late final BackupService _backupService;
  late final GoogleDriveBackupService _googleDriveService;
  bool _isLoading = false;
  String? _selectedBackupPath;
  String? _googleAccountEmail;
  bool _isSignedInToGoogle = false;

  @override
  void initState() {
    super.initState();
    _backupService = BackupService();
    _googleDriveService = GoogleDriveBackupService();
    _initializeGoogleSignIn();
  }

  void _initializeGoogleSignIn() async {
    final isSignedIn = await _googleDriveService.isSignedIn();
    final email = await _googleDriveService.getCurrentAccountEmail();
    setState(() {
      _isSignedInToGoogle = isSignedIn;
      _googleAccountEmail = email;
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _createLocalBackup() async {
    setState(() => _isLoading = true);
    try {
      final backupPath = await _backupService.createLocalBackup();
      _showSuccess('Backup created successfully');
      setState(() {});
    } catch (e) {
      _showError('Failed to create backup: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _signInToGoogle() async {
    setState(() => _isLoading = true);
    try {
      final success = await _googleDriveService.signIn();
      if (success) {
        final email = await _googleDriveService.getCurrentAccountEmail();
        setState(() {
          _isSignedInToGoogle = true;
          _googleAccountEmail = email;
        });
        _showSuccess('Signed in with $email');
      }
    } catch (e) {
      _showError('Failed to sign in: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _signOutFromGoogle() async {
    setState(() => _isLoading = true);
    try {
      await _googleDriveService.signOut();
      setState(() {
        _isSignedInToGoogle = false;
        _googleAccountEmail = null;
      });
      _showSuccess('Signed out from Google');
    } catch (e) {
      _showError('Failed to sign out: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadBackupToCloud() async {
    if (!_isSignedInToGoogle) {
      _showError('Please sign in to Google Drive first');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Create backup first
      final backupPath = await _backupService.createLocalBackup();
      
      // Upload to Google Drive
      final fileId = await _googleDriveService.uploadBackup(backupPath);
      _showSuccess('Backup uploaded to Google Drive');
    } catch (e) {
      _showError('Failed to upload backup: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Data Backup',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.showCloudOnly) ...[
                // Local Backups Section
                _buildSectionTitle(context, 'Local Backups'),
                const SizedBox(height: 12),
                _buildLocalBackupInfo(),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _createLocalBackup,
                    icon: const Icon(Icons.backup),
                    label: const Text('Create Backup Now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _buildLocalBackupsList(),
                const SizedBox(height: 24),
              ],

              // Google Drive Section
              _buildSectionTitle(context, 'Google Drive Backup'),
              const SizedBox(height: 12),
              _buildGoogleDriveInfo(),
              const SizedBox(height: 16),
              if (!_isSignedInToGoogle)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _signInToGoogle,
                    icon: const Icon(Icons.login),
                    label: const Text('Connect Google Account'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.verified, color: AppColors.success),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Connected',
                                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _googleAccountEmail ?? 'Google Account',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _uploadBackupToCloud,
                        icon: const Icon(Icons.cloud_upload),
                        label: const Text('Upload Backup to Google Drive'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _signOutFromGoogle,
                        icon: const Icon(Icons.logout),
                        label: const Text('Sign Out'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 24),
              if (_isSignedInToGoogle) ...[
                _buildCloudBackupsList(),
                const SizedBox(height: 24),
              ],

              // Information
              _buildInformationCard(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
    );
  }

  Widget _buildLocalBackupInfo() {
    return FutureBuilder<BackupStats>(
      future: _backupService.getBackupStats(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CircularProgressIndicator();
        }

        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final stats = snapshot.data;
        if (stats == null) {
          return const Text('No backup data available');
        }

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.1),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow('Database Size:', stats.databaseSizeString),
              const SizedBox(height: 8),
              _buildInfoRow('Backup Count:', '${stats.backupCount} backups'),
              const SizedBox(height: 8),
              _buildInfoRow('Total Backup Size:', stats.totalBackupSizeString),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGoogleDriveInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isSignedInToGoogle ? Icons.cloud_done : Icons.cloud_off,
                color: _isSignedInToGoogle ? AppColors.success : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSignedInToGoogle ? 'Connected to Google Drive' : 'Not Connected',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    if (_isSignedInToGoogle)
                      Text(
                        'Email: $_googleAccountEmail',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Automatically backup your data to Google Drive for safe keeping.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocalBackupsList() {
    return FutureBuilder<List<BackupFile>>(
      future: _backupService.getLocalBackups(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final backups = snapshot.data ?? [];

        if (backups.isEmpty) {
          return Text(
            'No backups yet. Create one to get started.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Backups',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: backups.length,
              itemBuilder: (context, index) {
                final backup = backups[index];
                return _buildBackupListItem(backup);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildCloudBackupsList() {
    return FutureBuilder<List<GoogleDriveBackup>>(
      future: _googleDriveService.getCloudBackups(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final backups = snapshot.data ?? [];

        if (backups.isEmpty) {
          return Text(
            'No cloud backups yet. Upload one to get started.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cloud Backups',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: backups.length,
              itemBuilder: (context, index) {
                final backup = backups[index];
                return _buildCloudBackupListItem(backup);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildBackupListItem(BackupFile backup) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        border: Border.all(color: AppColors.gray200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.backup, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  backup.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${backup.formattedDate} • ${backup.sizeInMb}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Row(
                  children: [
                    Icon(Icons.delete, size: 20),
                    SizedBox(width: 8),
                    Text('Delete'),
                  ],
                ),
                onTap: () async {
                  await _backupService.deleteLocalBackup(backup.path);
                  _showSuccess('Backup deleted');
                  setState(() {});
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCloudBackupListItem(GoogleDriveBackup backup) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        border: Border.all(color: AppColors.gray200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  backup.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${backup.formattedDate} • ${backup.sizeInMb}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Row(
                  children: [
                    Icon(Icons.delete, size: 20),
                    SizedBox(width: 8),
                    Text('Delete'),
                  ],
                ),
                onTap: () async {
                  await _googleDriveService.deleteCloudBackup(backup.id);
                  _showSuccess('Backup deleted');
                  setState(() {});
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
      ],
    );
  }

  Widget _buildInformationCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.05),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info, color: AppColors.info),
              const SizedBox(width: 8),
              Text(
                'Backup Information',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoBullet('Local backups are saved on your device'),
          const SizedBox(height: 8),
          _buildInfoBullet('Google Drive backups are secure and accessible from anywhere'),
          const SizedBox(height: 8),
          _buildInfoBullet('Keep regular backups to prevent data loss'),
          const SizedBox(height: 8),
          _buildInfoBullet('Use different backup accounts for extra security'),
        ],
      ),
    );
  }

  Widget _buildInfoBullet(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(top: 8, right: 8),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.info,
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ),
      ],
    );
  }
}
