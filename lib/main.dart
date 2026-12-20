import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/services/local_storage_service.dart';
import 'core/utils/seed_database.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize local storage
  await LocalStorageService().init();

  // Seed the database with initial users if needed
  try {
    await seedDatabase();
  } catch (e) {
    print('Warning: Failed to seed database: $e');
    // Continue anyway - database might already be seeded
  }

  runApp(
    const ProviderScope(
      child: TuckProApp(),
    ),
  );
}
