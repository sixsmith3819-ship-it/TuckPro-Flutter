import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import '../database/database_service.dart';
import '../utils/logger.dart';

/// Backup service for database backups
/// Handles local and cloud backups
class BackupService {
  static const String _backupDir = 'backups';

  /// Create a local backup of the database
  /// Returns the path to the backup file
  Future<String> createLocalBackup() async {
    try {
      AppLogger.info('Creating local database backup...');

      final db = await DatabaseService().database;
      if (db == null) {
        throw Exception('Database not initialized');
      }

      final backupPath = await _getBackupDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final backupFile = path.join(backupPath, 'tuckpro_backup_$timestamp.db');

      // Create backup file
      await db.close();
      
      // Copy database file to backup location
      final dbPath = await getDatabasesPath();
      final originalDb = path.join(dbPath, 'tuckpro.db');
      
      final backupDirectory = Directory(backupPath);
      if (!await backupDirectory.exists()) {
        await backupDirectory.create(recursive: true);
      }

      final originalFile = File(originalDb);
      if (await originalFile.exists()) {
        await originalFile.copy(backupFile);
        AppLogger.info('Local backup created: $backupFile');
      }

      return backupFile;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create local backup', e, stackTrace);
      rethrow;
    }
  }

  /// Restore database from a local backup
  Future<void> restoreLocalBackup(String backupPath) async {
    try {
      AppLogger.info('Restoring database from backup: $backupPath');

      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        throw Exception('Backup file not found: $backupPath');
      }

      final db = await DatabaseService().database;
      await db?.close();

      // Get current database path
      final dbPath = await getDatabasesPath();
      final originalDb = path.join(dbPath, 'tuckpro.db');

      // Replace database with backup
      await backupFile.copy(originalDb);

      AppLogger.info('Database restored from backup');

      // Reopen database
      await DatabaseService().database;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to restore backup', e, stackTrace);
      rethrow;
    }
  }

  /// Get list of all local backups
  Future<List<BackupFile>> getLocalBackups() async {
    try {
      final backupPath = await _getBackupDirectory();
      final backupDir = Directory(backupPath);

      if (!await backupDir.exists()) {
        return [];
      }

      final files = backupDir.listSync();
      final backups = <BackupFile>[];

      for (final file in files) {
        if (file.path.endsWith('.db')) {
          final stat = await file.stat();
          backups.add(
            BackupFile(
              name: path.basename(file.path),
              path: file.path,
              size: stat.size,
              createdAt: stat.modified,
            ),
          );
        }
      }

      // Sort by date descending
      backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return backups;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get local backups', e, stackTrace);
      rethrow;
    }
  }

  /// Delete a local backup
  Future<void> deleteLocalBackup(String backupPath) async {
    try {
      AppLogger.info('Deleting backup: $backupPath');

      final file = File(backupPath);
      if (await file.exists()) {
        await file.delete();
        AppLogger.info('Backup deleted');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete backup', e, stackTrace);
      rethrow;
    }
  }

  /// Get the size of database in MB
  Future<double> getDatabaseSize() async {
    try {
      final dbPath = await getDatabasesPath();
      final originalDb = path.join(dbPath, 'tuckpro.db');
      final file = File(originalDb);

      if (await file.exists()) {
        final size = await file.length();
        return size / (1024 * 1024); // Convert to MB
      }

      return 0;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get database size', e, stackTrace);
      return 0;
    }
  }

  /// Get the number of backups
  Future<int> getBackupCount() async {
    try {
      final backups = await getLocalBackups();
      return backups.length;
    } catch (e) {
      AppLogger.error('Failed to get backup count', e);
      return 0;
    }
  }

  /// Get total backup size in MB
  Future<double> getTotalBackupSize() async {
    try {
      final backups = await getLocalBackups();
      double totalSize = 0;

      for (final backup in backups) {
        totalSize += backup.size;
      }

      return totalSize / (1024 * 1024); // Convert to MB
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get total backup size', e, stackTrace);
      return 0;
    }
  }

  /// Export database as JSON for cloud backup
  /// This creates a lightweight text backup that can be easily transferred
  Future<String> exportDatabaseAsJson() async {
    try {
      AppLogger.info('Exporting database as JSON...');

      final db = await DatabaseService().database;
      if (db == null) {
        throw Exception('Database not initialized');
      }

      // Get all tables
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
      );

      final backupData = <String, List<Map<String, dynamic>>>{};

      for (final table in tables) {
        final tableName = table['name'] as String;
        final rows = await db.query(tableName);
        backupData[tableName] = rows;
      }

      // Convert to JSON string
      final jsonString = _backupDataToJson(backupData);

      // Save to file
      final backupPath = await _getBackupDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final jsonFile = path.join(backupPath, 'tuckpro_backup_$timestamp.json');

      final directory = Directory(backupPath);
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      await File(jsonFile).writeAsString(jsonString);
      AppLogger.info('Database exported as JSON: $jsonFile');

      return jsonFile;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export database as JSON', e, stackTrace);
      rethrow;
    }
  }

  /// Convert backup data to JSON string
  String _backupDataToJson(Map<String, List<Map<String, dynamic>>> data) {
    final buffer = StringBuffer();
    buffer.writeln('{');
    buffer.writeln('  "version": 1,');
    buffer.writeln('  "timestamp": "${DateTime.now().toIso8601String()}",');
    buffer.writeln('  "tables": {');

    final tableNames = data.keys.toList();
    for (int i = 0; i < tableNames.length; i++) {
      final tableName = tableNames[i];
      final rows = data[tableName]!;

      buffer.writeln('    "$tableName": [');
      for (int j = 0; j < rows.length; j++) {
        buffer.write('      ');
        buffer.write(_mapToJson(rows[j]));
        if (j < rows.length - 1) {
          buffer.writeln(',');
        } else {
          buffer.writeln();
        }
      }
      buffer.write('    ]');
      if (i < tableNames.length - 1) {
        buffer.writeln(',');
      } else {
        buffer.writeln();
      }
    }

    buffer.writeln('  }');
    buffer.writeln('}');
    return buffer.toString();
  }

  /// Convert map to JSON
  String _mapToJson(Map<String, dynamic> map) {
    final buffer = StringBuffer('{');
    final keys = map.keys.toList();

    for (int i = 0; i < keys.length; i++) {
      final key = keys[i];
      final value = map[key];

      buffer.write('"$key": ');

      if (value == null) {
        buffer.write('null');
      } else if (value is String) {
        buffer.write('"${value.replaceAll('"', '\\"')}"');
      } else if (value is bool) {
        buffer.write(value ? 'true' : 'false');
      } else {
        buffer.write(value.toString());
      }

      if (i < keys.length - 1) {
        buffer.write(', ');
      }
    }

    buffer.write('}');
    return buffer.toString();
  }

  /// Get backup directory
  Future<String> _getBackupDirectory() async {
    try {
      // Use app's document directory for backups
      final dbPath = await getDatabasesPath();
      return path.join(path.dirname(dbPath), _backupDir);
    } catch (e) {
      AppLogger.error('Failed to get backup directory', e);
      rethrow;
    }
  }

  /// Create automatic daily backup
  /// Call this periodically to maintain backups
  Future<void> createAutoBackup() async {
    try {
      AppLogger.info('Creating automatic backup...');

      // Get existing backups
      final backups = await getLocalBackups();

      // Keep only last 7 backups
      if (backups.length > 7) {
        for (int i = 7; i < backups.length; i++) {
          await deleteLocalBackup(backups[i].path);
        }
      }

      // Create new backup
      await createLocalBackup();
      AppLogger.info('Automatic backup completed');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create automatic backup', e, stackTrace);
    }
  }

  /// Export database statistics
  Future<BackupStats> getBackupStats() async {
    try {
      final dbSize = await getDatabaseSize();
      final backupCount = await getBackupCount();
      final totalBackupSize = await getTotalBackupSize();

      return BackupStats(
        databaseSize: dbSize,
        backupCount: backupCount,
        totalBackupSize: totalBackupSize,
        lastBackupTime: DateTime.now(),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get backup stats', e, stackTrace);
      rethrow;
    }
  }
}

/// Backup file model
class BackupFile {
  final String name;
  final String path;
  final int size;
  final DateTime createdAt;

  BackupFile({
    required this.name,
    required this.path,
    required this.size,
    required this.createdAt,
  });

  /// Get size in MB
  String get sizeInMb => '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';

  /// Get formatted date
  String get formattedDate => '$formattedDateOnly at $formattedTime';
  String get formattedDateOnly => '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
  String get formattedTime => '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
}

/// Backup statistics
class BackupStats {
  final double databaseSize;
  final int backupCount;
  final double totalBackupSize;
  final DateTime lastBackupTime;

  BackupStats({
    required this.databaseSize,
    required this.backupCount,
    required this.totalBackupSize,
    required this.lastBackupTime,
  });

  String get databaseSizeString => '${databaseSize.toStringAsFixed(2)} MB';
  String get totalBackupSizeString => '${totalBackupSize.toStringAsFixed(2)} MB';
}
