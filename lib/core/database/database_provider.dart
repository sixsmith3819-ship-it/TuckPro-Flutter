import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'database_service.dart';

/// Provider for database instance
/// Usage: ref.watch(databaseProvider)
final databaseProvider = FutureProvider<Database>((ref) async {
  final databaseService = DatabaseService();
  return databaseService.database;
});

/// Provider for database service
/// Usage: ref.watch(databaseServiceProvider)
final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});
