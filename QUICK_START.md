# TuckPro Business Manager - Quick Start Guide

## Project Setup

### First Time Setup
```bash
cd tuckpro_app
flutter pub get
```

### Running the App
```bash
# Debug mode
flutter run

# Release mode
flutter run --release

# On specific device
flutter run -d <device_id>
```

### Code Analysis
```bash
flutter analyze
```

---

## Project Structure Quick Reference

### Core Directories
```
lib/app/           → Application theme, routing
lib/core/          → Database, exceptions, helpers, logging
lib/features/      → Feature modules (to be created)
lib/shared/        → Shared models and widgets
```

### Core Files Location
| What | Where |
|------|-------|
| **Colors** | `lib/app/theme/colors.dart` |
| **Typography** | `lib/app/theme/text_themes.dart` |
| **Theme** | `lib/app/theme/theme.dart` |
| **Routes** | `lib/app/router.dart` |
| **Constants** | `lib/core/constants/` |
| **Database** | `lib/core/database/database_service.dart` |
| **Exceptions** | `lib/core/exceptions/app_exceptions.dart` |
| **Validators** | `lib/core/helpers/validators.dart` |
| **Currency** | `lib/core/helpers/currency_helper.dart` |
| **Date/Time** | `lib/core/helpers/date_helper.dart` |
| **Logger** | `lib/core/utils/logger.dart` |

---

## Development Workflows

### Creating a New Feature

1. **Create feature directory structure:**
```bash
mkdir -p lib/features/[feature_name]/{models,repositories,providers,screens,widgets}
```

2. **Create data model** (`models/[name]_model.dart`):
```dart
class MyModel {
  final String id;
  final String name;
  
  MyModel({required this.id, required this.name});
  
  Map<String, dynamic> toMap() => {'id': id, 'name': name};
  factory MyModel.fromMap(Map<String, dynamic> map) => 
    MyModel(id: map['id'], name: map['name']);
}
```

3. **Create repository** (`repositories/[feature_name]_repository.dart`):
```dart
class MyRepository {
  final Database db;
  
  MyRepository(this.db);
  
  Future<List<MyModel>> getAll() async {
    // Database query logic
  }
  
  Future<void> create(MyModel item) async {
    // Insert logic
  }
}
```

4. **Create providers** (`providers/[feature_name]_provider.dart`):
```dart
final myListProvider = AsyncNotifierProvider<MyListNotifier, List<MyModel>>(
  () => MyListNotifier(),
);

class MyListNotifier extends AsyncNotifier<List<MyModel>> {
  @override
  Future<List<MyModel>> build() async {
    // Load data
  }
}
```

5. **Create screens and widgets** in `screens/` and `widgets/`

### Using Database

**Get database instance:**
```dart
final db = await DatabaseService().database;
```

**Execute query:**
```dart
final result = await db.query(DatabaseConstants.tableProducts);
```

**Insert record:**
```dart
await db.insert(
  DatabaseConstants.tableProducts,
  {'id': uuid.v4(), 'name': 'Product', ...},
);
```

**Use transaction:**
```dart
await db.transaction((txn) async {
  // Multiple operations
  // All-or-nothing execution
});
```

### Using Riverpod

**Watch a provider:**
```dart
final items = ref.watch(myListProvider);

items.when(
  loading: () => CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
  data: (data) => ListView(children: [...]),
);
```

**Update state:**
```dart
ref.read(myListProvider.notifier).add(item);
```

**Invalidate cache:**
```dart
ref.invalidate(myListProvider);
```

### Using Helpers

**Format currency:**
```dart
import 'package:tuckpro_app/core/helpers/currency_helper.dart';

String formatted = CurrencyHelper.formatCurrency(1234.56);  // $1,234.56
```

**Format date:**
```dart
import 'package:tuckpro_app/core/helpers/date_helper.dart';

String date = DateHelper.formatDate(DateTime.now());  // 15/12/2024
```

**Validate input:**
```dart
import 'package:tuckpro_app/core/helpers/validators.dart';

String? error = Validators.validatePin('1234');
if (error != null) print(error);
```

**Log message:**
```dart
import 'package:tuckpro_app/core/utils/logger.dart';

AppLogger.info('User logged in');
AppLogger.error('Database error', exception, stackTrace);
AppLogger.database('Created product');
```

---

## Color Reference

### Primary Colors
- Primary: `AppColors.primary` (#1E88E5)
- Primary Light: `AppColors.primaryLight` (#42A5F5)
- Primary Dark: `AppColors.primaryDark` (#1565C0)

### Secondary Colors
- Secondary: `AppColors.secondary` (#FF6F00)
- Secondary Light: `AppColors.secondaryLight` (#FF9100)
- Secondary Dark: `AppColors.secondaryDark` (#E65100)

### Status Colors
- Success: `AppColors.success` (#4CAF50)
- Error: `AppColors.error` (#F44336)
- Warning: `AppColors.warning` (#FFC107)
- Info: `AppColors.info` (#00BCD4)

### Neutral Colors
- Text Primary: `AppColors.textPrimary` (#212121)
- Text Secondary: `AppColors.textSecondary` (#757575)
- Background: `AppColors.background` (#FAFAFA)
- Surface: `AppColors.surface` (#FFFFFF)

---

## Typography Reference

### Display Styles
```dart
Theme.of(context).textTheme.displayLarge     // 32px, bold
Theme.of(context).textTheme.displayMedium    // 28px, bold
Theme.of(context).textTheme.displaySmall     // 24px, bold
```

### Headline Styles
```dart
Theme.of(context).textTheme.headlineLarge    // 20px, bold
Theme.of(context).textTheme.headlineMedium   // 18px, 600 weight
Theme.of(context).textTheme.headlineSmall    // 16px, 600 weight
```

### Body Styles
```dart
Theme.of(context).textTheme.bodyLarge        // 16px, normal
Theme.of(context).textTheme.bodyMedium       // 14px, normal
Theme.of(context).textTheme.bodySmall        // 12px, normal
```

---

## Common Tasks

### Add New Route
1. Add constant in `lib/app/router.dart`
2. Create screen in feature
3. Add to navigation system

### Add New Database Table
1. Add SQL in `DatabaseService._onCreate()`
2. Add constants in `database_constants.dart`
3. Create model class
4. Create repository

### Add New Helper Function
1. Add to appropriate helper file
2. Document with comments
3. Test with multiple inputs

### Create List Screen
```dart
class MyListScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(myListProvider);
    
    return items.when(
      loading: () => Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
      data: (data) => ListView.builder(
        itemCount: data.length,
        itemBuilder: (context, index) => ListTile(
          title: Text(data[index].name),
        ),
      ),
    );
  }
}
```

---

## Common Exceptions

```dart
// Throw validation error
throw ValidationException('Invalid input');

// Throw insufficient stock
throw InsufficientStockException(requested: 10, available: 5);

// Throw permission error
throw AccessDeniedException('Employee cannot access this');

// Throw database error
throw DatabaseQueryException('Failed to query database');
```

---

## Testing

### Run tests
```bash
flutter test
```

### Run specific test
```bash
flutter test test/features/products/test_name.dart
```

---

## Debugging

### Enable debug mode
```bash
flutter run --debug
```

### View logs
```bash
flutter logs
```

### Hot reload
Press `r` while app is running

### Hot restart
Press `R` while app is running

---

## Important Notes

✓ This is an **offline-first** app - all data stored locally
✓ No internet required for core functionality
✓ All PINs must be hashed before storage
✓ All database operations should use transactions where appropriate
✓ Always check user permissions before operations
✓ Always handle exceptions with proper error messages
✓ Log important operations for audit trail

---

## Resources

- **Architecture:** See `ARCHITECTURE.md`
- **Completion Status:** See `PHASE_1_COMPLETION.md`
- **Flutter Docs:** https://flutter.dev
- **Riverpod Docs:** https://riverpod.dev
- **SQLite Docs:** https://www.sqlite.org

---

## Common Issues

### Database locked
- Check if transaction is properly closed
- Ensure no long-running queries

### Riverpod not updating
- Check if provider is properly invalidated
- Verify AsyncNotifier state changes

### Theme not applying
- Restart app completely (`flutter clean && flutter run`)
- Clear build cache

### Build issues
- Run `flutter clean`
- Run `flutter pub get`
- Check Dart analyzer output

---

## Useful Commands

```bash
# Clean build
flutter clean

# Get dependencies
flutter pub get

# Generate code (if needed in future)
flutter pub run build_runner build

# Format code
dart format lib/

# Analyze code
flutter analyze

# Get package info
flutter pub outdated

# Update packages
flutter pub upgrade
```

---

## Support

For detailed information, refer to:
- `ARCHITECTURE.md` - Complete architecture guide
- `PHASE_1_COMPLETION.md` - Phase 1 completion details
- `pubspec.yaml` - Dependencies and project config
- Dart files in `lib/core/` - Core utilities and documentation

---

**Happy Coding! 🚀**
