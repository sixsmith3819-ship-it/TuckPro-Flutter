import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import '../utils/logger.dart';

/// Google Drive backup service
/// Handles backup upload and restoration using Google Drive
class GoogleDriveBackupService {
  static const String _appFolderName = 'TuckPro Backups';
  static const String _scopes = 'https://www.googleapis.com/auth/drive.file';

  late final GoogleSignIn _googleSignIn;

  GoogleDriveBackupService() {
    _googleSignIn = GoogleSignIn(
      scopes: [_scopes],
      signInOption: SignInOption.standard,
    );
  }

  /// Check if user is already signed in
  Future<bool> isSignedIn() async {
    try {
      final account = await _googleSignIn.signInSilently();
      return account != null;
    } catch (e) {
      AppLogger.error('Failed to check Google Sign-In status', e);
      return false;
    }
  }

  /// Sign in with Google
  Future<bool> signIn() async {
    try {
      AppLogger.info('Signing in with Google...');
      final account = await _googleSignIn.signIn();

      if (account == null) {
        AppLogger.info('Google Sign-In cancelled by user');
        return false;
      }

      AppLogger.info('Google Sign-In successful: ${account.email}');
      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Google Sign-In failed', e, stackTrace);
      rethrow;
    }
  }

  /// Sign out from Google
  Future<void> signOut() async {
    try {
      AppLogger.info('Signing out from Google...');
      await _googleSignIn.signOut();
      AppLogger.info('Google Sign-Out successful');
    } catch (e, stackTrace) {
      AppLogger.error('Google Sign-Out failed', e, stackTrace);
      rethrow;
    }
  }

  /// Create authenticated HTTP client
  Future<http.Client> _getAuthenticatedClient() async {
    final account = await _googleSignIn.signInSilently();
    if (account == null) {
      throw Exception('Not signed in to Google');
    }

    final authHeaders = await account.authHeaders;
    return _AuthenticatedClient(http.Client(), authHeaders);
  }

  /// Upload backup to Google Drive
  Future<String> uploadBackup(String backupPath) async {
    try {
      AppLogger.info('Uploading backup to Google Drive...');

      final client = await _getAuthenticatedClient();
      final driveApi = drive.DriveApi(client);

      // Create app folder if it doesn't exist
      final folderId = await _getOrCreateAppFolder(driveApi);

      // Upload backup file
      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        throw Exception('Backup file not found');
      }

      final fileName = path.basename(backupPath);
      final fileMetadata = drive.File()
        ..name = fileName
        ..parents = [folderId];

      final fileSize = await backupFile.length();
      final mediaUpload = drive.Media(
        backupFile.openRead(),
        fileSize,
      );

      final uploadedFile = await driveApi.files.create(
        fileMetadata,
        uploadMedia: mediaUpload,
      );

      AppLogger.info('Backup uploaded successfully: ${uploadedFile.id}');
      return uploadedFile.id ?? '';
    } catch (e, stackTrace) {
      AppLogger.error('Failed to upload backup to Google Drive', e, stackTrace);
      rethrow;
    }
  }

  /// Get list of backups from Google Drive
  Future<List<GoogleDriveBackup>> getCloudBackups() async {
    try {
      AppLogger.info('Fetching backups from Google Drive...');

      final client = await _getAuthenticatedClient();
      final driveApi = drive.DriveApi(client);

      // Get app folder
      final folderId = await _getOrCreateAppFolder(driveApi);

      // List files in app folder
      final fileList = await driveApi.files.list(
        q: "'$folderId' in parents and trashed=false",
        $fields: 'files(id, name, createdTime, size, mimeType)',
        orderBy: 'createdTime desc',
      );

      final backups = <GoogleDriveBackup>[];

      if (fileList.files != null) {
        for (final file in fileList.files!) {
          if (file.name != null && (file.name!.endsWith('.db') || file.name!.endsWith('.json'))) {
            backups.add(
              GoogleDriveBackup(
                id: file.id ?? '',
                name: file.name ?? 'Unknown',
                size: (file.size as int?) ?? 0,
                createdAt: file.createdTime ?? DateTime.now(),
                mimeType: file.mimeType ?? 'application/octet-stream',
              ),
            );
          }
        }
      }

      AppLogger.info('Found ${backups.length} backups on Google Drive');
      return backups;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch backups from Google Drive', e, stackTrace);
      rethrow;
    }
  }

  /// Download backup from Google Drive
  Future<String> downloadBackup(String fileId, String fileName) async {
    try {
      AppLogger.info('Downloading backup from Google Drive: $fileId');

      final client = await _getAuthenticatedClient();
      final driveApi = drive.DriveApi(client);

      // Download file
      final media = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      // Save to local backup directory
      final dbPath = await getDatabasesPath();
      final backupDirPath = dbPath.substring(0, dbPath.lastIndexOf('/'));
      final backupDir = Directory('$backupDirPath/backups');
      
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final filePath = '${backupDir.path}/$fileName';
      final file = File(filePath);
      
      // Write stream to file
      final sink = file.openWrite();
      await media.stream.pipe(sink);
      await sink.close();

      AppLogger.info('Backup downloaded successfully: $filePath');
      return filePath;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to download backup from Google Drive', e, stackTrace);
      rethrow;
    }
  }

  /// Delete backup from Google Drive
  Future<void> deleteCloudBackup(String fileId) async {
    try {
      AppLogger.info('Deleting backup from Google Drive: $fileId');

      final client = await _getAuthenticatedClient();
      final driveApi = drive.DriveApi(client);

      await driveApi.files.delete(fileId);

      AppLogger.info('Backup deleted from Google Drive');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete backup from Google Drive', e, stackTrace);
      rethrow;
    }
  }

  /// Get or create app folder in Google Drive
  Future<String> _getOrCreateAppFolder(drive.DriveApi driveApi) async {
    try {
      // Search for existing folder
      final fileList = await driveApi.files.list(
        q: "name='$_appFolderName' and mimeType='application/vnd.google-apps.folder' and trashed=false",
        spaces: 'drive',
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        return fileList.files!.first.id ?? '';
      }

      // Create new folder
      final folderMetadata = drive.File()
        ..name = _appFolderName
        ..mimeType = 'application/vnd.google-apps.folder';

      final folder = await driveApi.files.create(folderMetadata);
      AppLogger.info('Created Google Drive folder: ${folder.id}');

      return folder.id ?? '';
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get or create app folder', e, stackTrace);
      rethrow;
    }
  }

  /// Get current signed-in account
  Future<GoogleSignInAccount?> getCurrentAccount() async {
    try {
      return await _googleSignIn.signInSilently();
    } catch (e) {
      AppLogger.error('Failed to get current account', e);
      return null;
    }
  }

  /// Get current account email
  Future<String?> getCurrentAccountEmail() async {
    try {
      final account = await getCurrentAccount();
      return account?.email;
    } catch (e) {
      AppLogger.error('Failed to get account email', e);
      return null;
    }
  }
}

/// Authenticated HTTP client
class _AuthenticatedClient extends http.BaseClient {
  final http.Client _inner;
  final Map<String, String> _headers;

  _AuthenticatedClient(this._inner, this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }
}

/// Google Drive backup model
class GoogleDriveBackup {
  final String id;
  final String name;
  final int size;
  final DateTime createdAt;
  final String mimeType;

  GoogleDriveBackup({
    required this.id,
    required this.name,
    required this.size,
    required this.createdAt,
    required this.mimeType,
  });

  /// Get size in MB
  String get sizeInMb {
    final mb = size / (1024 * 1024);
    return '${mb.toStringAsFixed(2)} MB';
  }

  /// Get formatted date
  String get formattedDate => '$formattedDateOnly at $formattedTime';
  String get formattedDateOnly => '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
  String get formattedTime => '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';

  /// Check if it's a database backup
  bool get isDatabase => name.endsWith('.db');

  /// Check if it's a JSON backup
  bool get isJson => name.endsWith('.json');
}
