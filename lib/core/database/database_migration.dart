import 'dart:io';

import 'package:sqflite/sqflite.dart';
import '../utils/logger.dart';

/// Database migration version
class MigrationVersion {
  final int version;
  final String description;
  final Future<void> Function(Database db) migration;

  MigrationVersion({
    required this.version,
    required this.description,
    required this.migration,
  });
}

/// Database migration manager
/// Handles versioning and schema evolution
class DatabaseMigrationManager {
  static const int currentVersion = 6;

  /// All available migrations
  static final List<MigrationVersion> migrations = [
    MigrationVersion(
      version: 1,
      description: 'Initial schema',
      migration: _migrationV1,
    ),
    MigrationVersion(
      version: 2,
      description: 'Add notes column to stock_movements table',
      migration: _migrationV2,
    ),
    MigrationVersion(
      version: 3,
      description: 'Add image_path column to products table',
      migration: _migrationV3,
    ),
    MigrationVersion(
      version: 4,
      description: 'Add profile picture columns to users table',
      migration: _migrationV4,
    ),
    MigrationVersion(
      version: 5,
      description: 'Add left_change table for change tracking',
      migration: _migrationV5,
    ),
    MigrationVersion(
      version: 6,
      description: 'Add change_given and change_pending columns to left_change table',
      migration: _migrationV6,
    ),
  ];

  /// Execute migrations up to target version
  static Future<void> executeMigrations(
    Database db,
    int fromVersion,
    int toVersion,
  ) async {
    try {
      AppLogger.database(
        'Starting database migrations from v$fromVersion to v$toVersion',
      );

      for (final migration in migrations) {
        if (migration.version > fromVersion && migration.version <= toVersion) {
          AppLogger.database(
            'Executing migration v${migration.version}: ${migration.description}',
          );
          await migration.migration(db);
          AppLogger.database('Migration v${migration.version} completed');
        }
      }

      AppLogger.database('All migrations completed successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Migration failed', e, stackTrace);
      rethrow;
    }
  }

  /// V1: Initial schema creation
  static Future<void> _migrationV1(Database db) async {
    // This is called by onCreate, so tables already exist
    AppLogger.database('V1 Migration: Initial schema');
  }

  /// V2: Add notes column to stock_movements table
  static Future<void> _migrationV2(Database db) async {
    try {
      AppLogger.database('V2 Migration: Adding notes column to stock_movements');
      
      // Check if column already exists
      final tables = await db.rawQuery(
        "PRAGMA table_info(stock_movements)",
      );
      
      final hasNotesColumn = tables.any((col) => col['name'] == 'notes');
      
      if (!hasNotesColumn) {
        await db.execute(
          'ALTER TABLE stock_movements ADD COLUMN notes TEXT',
        );
        AppLogger.database('Added notes column to stock_movements table');
      } else {
        AppLogger.database('notes column already exists in stock_movements table');
      }
    } catch (e, stackTrace) {
      AppLogger.error('V2 Migration failed', e, stackTrace);
      rethrow;
    }
  }

  /// V3: Add image_path column to products table
  static Future<void> _migrationV3(Database db) async {
    try {
      AppLogger.database('V3 Migration: Adding image_path column to products');
      
      // Check if column already exists
      final tables = await db.rawQuery(
        "PRAGMA table_info(products)",
      );
      
      final hasImagePathColumn = tables.any((col) => col['name'] == 'image_path');
      
      if (!hasImagePathColumn) {
        await db.execute(
          'ALTER TABLE products ADD COLUMN image_path TEXT',
        );
        AppLogger.database('Added image_path column to products table');
      } else {
        AppLogger.database('image_path column already exists in products table');
      }
    } catch (e, stackTrace) {
      AppLogger.error('V3 Migration failed', e, stackTrace);
      rethrow;
    }
  }

  /// V4: Add profile picture columns to users table
  static Future<void> _migrationV4(Database db) async {
    try {
      AppLogger.database('V4 Migration: Adding profile picture columns to users table');
      
      // Check if columns already exist
      final tables = await db.rawQuery(
        "PRAGMA table_info(users)",
      );
      
      final hasProfilePicturePath = tables.any((col) => col['name'] == 'profile_picture_path');
      final hasProfilePictureUpdatedAt = tables.any((col) => col['name'] == 'profile_picture_updated_at');
      
      if (!hasProfilePicturePath) {
        await db.execute(
          'ALTER TABLE users ADD COLUMN profile_picture_path TEXT',
        );
        AppLogger.database('Added profile_picture_path column to users table');
      } else {
        AppLogger.database('profile_picture_path column already exists in users table');
      }

      if (!hasProfilePictureUpdatedAt) {
        await db.execute(
          'ALTER TABLE users ADD COLUMN profile_picture_updated_at TEXT',
        );
        AppLogger.database('Added profile_picture_updated_at column to users table');
      } else {
        AppLogger.database('profile_picture_updated_at column already exists in users table');
      }
    } catch (e, stackTrace) {
      AppLogger.error('V4 Migration failed', e, stackTrace);
      rethrow;
    }
  }

  /// V5: Add left_change table for tracking customer left change
  static Future<void> _migrationV5(Database db) async {
    try {
      AppLogger.database('V5 Migration: Creating left_change table');

      // Check if table already exists
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='left_change'",
      );

      if (tables.isEmpty) {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS left_change (
            id TEXT PRIMARY KEY,
            sale_id TEXT NOT NULL UNIQUE,
            amount_left REAL NOT NULL,
            change_type TEXT NOT NULL,
            notes TEXT,
            status TEXT NOT NULL DEFAULT 'pending',
            cashier_id TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY (sale_id) REFERENCES sales(id),
            FOREIGN KEY (cashier_id) REFERENCES users(id)
          )
        ''');
        AppLogger.database('Created left_change table');
      } else {
        AppLogger.database('left_change table already exists');
      }
    } catch (e, stackTrace) {
      AppLogger.error('V5 Migration failed', e, stackTrace);
      rethrow;
    }
  }

  /// V6: Add change_given and change_pending columns to left_change table
  static Future<void> _migrationV6(Database db) async {
    try {
      AppLogger.database('V6 Migration: Adding change_given and change_pending columns to left_change table');

      // Check if columns already exist
      final tableInfo = await db.rawQuery(
        "PRAGMA table_info(left_change)",
      );

      final hasChangeGiven = tableInfo.any((col) => col['name'] == 'change_given');
      final hasChangePending = tableInfo.any((col) => col['name'] == 'change_pending');

      if (!hasChangeGiven) {
        await db.execute(
          'ALTER TABLE left_change ADD COLUMN change_given REAL NOT NULL DEFAULT 0',
        );
        AppLogger.database('Added change_given column to left_change table');
      } else {
        AppLogger.database('change_given column already exists in left_change table');
      }

      if (!hasChangePending) {
        await db.execute(
          'ALTER TABLE left_change ADD COLUMN change_pending REAL NOT NULL DEFAULT 0',
        );
        AppLogger.database('Added change_pending column to left_change table');
      } else {
        AppLogger.database('change_pending column already exists in left_change table');
      }
    } catch (e, stackTrace) {
      AppLogger.error('V6 Migration failed', e, stackTrace);
      rethrow;
    }
  }
}

/// Database backup and restore utilities
class DatabaseBackupManager {
  /// Create a backup of the database
  /// Returns backup file path
  static Future<String> createBackup(
    String databasePath,
    String backupDirectory,
  ) async {
    try {
      AppLogger.database('Creating database backup');

      final sourceFile = File(databasePath);
      if (!await sourceFile.exists()) {
        throw Exception('Database file not found');
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final backupFile = File('$backupDirectory/tuckpro_backup_$timestamp.db');

      await sourceFile.copy(backupFile.path);
      AppLogger.database('Backup created: ${backupFile.path}');

      return backupFile.path;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create backup', e, stackTrace);
      rethrow;
    }
  }

  /// Restore database from backup
  static Future<void> restoreFromBackup(
    String backupPath,
    String databasePath,
  ) async {
    try {
      AppLogger.database('Restoring database from backup: $backupPath');

      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        throw Exception('Backup file not found');
      }

      // Close current database connection
      final db = await getDatabasesPath();
      final dbFile = File(databasePath);

      // Replace database file
      if (await dbFile.exists()) {
        await dbFile.delete();
      }

      await backupFile.copy(databasePath);
      AppLogger.database('Database restored successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to restore backup', e, stackTrace);
      rethrow;
    }
  }

  /// List all backups
  static Future<List<String>> listBackups(String backupDirectory) async {
    try {
      final dir = Directory(backupDirectory);
      if (!await dir.exists()) {
        return [];
      }

      final files = dir.listSync();
      final backups = files
          .where((file) => file.path.endsWith('.db') && file.path.contains('backup'))
          .map((file) => file.path)
          .toList();

      return backups;
    } catch (e) {
      AppLogger.error('Failed to list backups', e);
      return [];
    }
  }

  /// Delete old backups (keep last N)
  static Future<void> cleanupOldBackups(
    String backupDirectory,
    int keepCount,
  ) async {
    try {
      final backups = await listBackups(backupDirectory);
      if (backups.length <= keepCount) return;

      // Sort by date (newest first)
      backups.sort((a, b) => b.compareTo(a));

      // Delete old backups
      for (int i = keepCount; i < backups.length; i++) {
        await File(backups[i]).delete();
        AppLogger.database('Deleted old backup: ${backups[i]}');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to cleanup old backups', e, stackTrace);
    }
  }
}
