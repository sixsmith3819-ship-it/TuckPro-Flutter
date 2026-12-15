# TuckPro Feature Development Template

This template provides a standardized structure for developing new features in TuckPro Business Manager.

---

## Directory Structure

```
lib/features/[feature_name]/
├── models/
│   ├── [entity]_model.dart           # Data model
│   └── [entity]_dto.dart             # DTO for API/DB transfer (optional)
│
├── repositories/
│   └── [feature_name]_repository.dart  # Data access layer
│
├── providers/
│   ├── [feature_name]_provider.dart    # Riverpod providers
│   └── [entity]_notifier.dart          # State notifiers (optional)
│
├── screens/
│   ├── [feature_name]_list_screen.dart
│   ├── [feature_name]_detail_screen.dart
│   ├── [entity]_form_screen.dart
│   └── [other_screens].dart
│
├── widgets/
│   ├── [entity]_card.dart
│   ├── [entity]_tile.dart
│   └── [other_widgets].dart
│
└── [feature_name]_module.dart        # Feature exports (optional)
```

---

## Model Template

**File: `models/[entity]_model.dart`**

```dart
import 'package:uuid/uuid.dart';

/// Data model for [Entity]
class MyEntity {
  final String id;
  final String name;
  final String description;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MyEntity({
    required this.id,
    required this.name,
    required this.description,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from map (database or API)
  factory MyEntity.fromMap(Map<String, dynamic> map) {
    return MyEntity(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      isActive: map['is_active'] == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Convert to map (for database insert/update)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  MyEntity copyWith({
    String? id,
    String? name,
    String? description,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MyEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Create a new entity with generated ID
  static MyEntity create({
    required String name,
    required String description,
    bool isActive = true,
  }) {
    final now = DateTime.now();
    return MyEntity(
      id: const Uuid().v4(),
      name: name,
      description: description,
      isActive: isActive,
      createdAt: now,
      updatedAt: now,
    );
  }
}
```

---

## Repository Template

**File: `repositories/[feature_name]_repository.dart`**

```dart
import 'package:sqflite/sqflite.dart';
import '../../../core/constants/database_constants.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/[entity]_model.dart';

/// Repository for [Feature] database operations
class MyRepository {
  final Database _db;

  MyRepository(this._db);

  /// Get all items
  Future<List<MyEntity>> getAll({bool activeOnly = true}) async {
    try {
      AppLogger.database('Fetching all items');
      
      final where = activeOnly ? 'is_active = ?' : null;
      final whereArgs = activeOnly ? [1] : null;
      
      final result = await _db.query(
        DatabaseConstants.tableMyEntity,
        where: where,
        whereArgs: whereArgs,
        orderBy: 'created_at DESC',
      );
      
      return result.map((map) => MyEntity.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch items', e, stackTrace);
      throw DatabaseQueryException('Failed to fetch items: $e');
    }
  }

  /// Get item by ID
  Future<MyEntity?> getById(String id) async {
    try {
      AppLogger.database('Fetching item: $id');
      
      final result = await _db.query(
        DatabaseConstants.tableMyEntity,
        where: 'id = ?',
        whereArgs: [id],
      );
      
      if (result.isEmpty) return null;
      return MyEntity.fromMap(result.first);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch item by ID', e, stackTrace);
      throw DatabaseQueryException('Failed to fetch item: $e');
    }
  }

  /// Create new item
  Future<String> create(MyEntity entity) async {
    try {
      AppLogger.database('Creating new item: ${entity.name}');
      
      await _db.insert(
        DatabaseConstants.tableMyEntity,
        entity.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      
      return entity.id;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create item', e, stackTrace);
      throw DatabaseQueryException('Failed to create item: $e');
    }
  }

  /// Update item
  Future<void> update(MyEntity entity) async {
    try {
      AppLogger.database('Updating item: ${entity.id}');
      
      final updated = entity.copyWith(updatedAt: DateTime.now());
      
      final result = await _db.update(
        DatabaseConstants.tableMyEntity,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [entity.id],
      );
      
      if (result == 0) {
        throw NotFoundException('Item not found');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update item', e, stackTrace);
      throw DatabaseQueryException('Failed to update item: $e');
    }
  }

  /// Delete item (soft delete)
  Future<void> delete(String id) async {
    try {
      AppLogger.database('Deleting item: $id');
      
      final result = await _db.update(
        DatabaseConstants.tableMyEntity,
        {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );
      
      if (result == 0) {
        throw NotFoundException('Item not found');
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to delete item', e, stackTrace);
      throw DatabaseQueryException('Failed to delete item: $e');
    }
  }

  /// Search items by name
  Future<List<MyEntity>> search(String query) async {
    try {
      AppLogger.database('Searching items: $query');
      
      final result = await _db.query(
        DatabaseConstants.tableMyEntity,
        where: 'name LIKE ? AND is_active = ?',
        whereArgs: ['%$query%', 1],
        orderBy: 'name ASC',
      );
      
      return result.map((map) => MyEntity.fromMap(map)).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to search items', e, stackTrace);
      throw DatabaseQueryException('Failed to search items: $e');
    }
  }
}
```

---

## Provider Template

**File: `providers/[feature_name]_provider.dart`**

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../models/[entity]_model.dart';
import '../repositories/[feature_name]_repository.dart';

/// Provider for MyRepository
final myRepositoryProvider = Provider((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return MyRepository(db);
});

/// Provider for all items
final myListProvider = AsyncNotifierProvider<MyListNotifier, List<MyEntity>>(
  () => MyListNotifier(),
);

/// Notifier for managing list state
class MyListNotifier extends AsyncNotifier<List<MyEntity>> {
  late MyRepository _repository;

  @override
  Future<List<MyEntity>> build() async {
    final db = await ref.watch(databaseProvider.future);
    _repository = MyRepository(db);
    return _repository.getAll();
  }

  /// Add new item
  Future<void> addItem(MyEntity item) async {
    try {
      await _repository.create(item);
      ref.invalidateSelf();
    } catch (e) {
      rethrow;
    }
  }

  /// Update item
  Future<void> updateItem(MyEntity item) async {
    try {
      await _repository.update(item);
      ref.invalidateSelf();
    } catch (e) {
      rethrow;
    }
  }

  /// Delete item
  Future<void> deleteItem(String id) async {
    try {
      await _repository.delete(id);
      ref.invalidateSelf();
    } catch (e) {
      rethrow;
    }
  }
}

/// Provider for single item
final myDetailProvider = FutureProvider.family<MyEntity?, String>((ref, id) async {
  final db = await ref.watch(databaseProvider.future);
  final repository = MyRepository(db);
  return repository.getById(id);
});

/// Provider for search results
final mySearchProvider = StateNotifierProvider<SearchNotifier, String>(
  (ref) => SearchNotifier(),
);

class SearchNotifier extends StateNotifier<String> {
  SearchNotifier() : super('');

  void setQuery(String query) {
    state = query;
  }
}

/// Provider for filtered list based on search
final myFilteredListProvider = FutureProvider<List<MyEntity>>((ref) async {
  final query = ref.watch(mySearchProvider);
  
  if (query.isEmpty) {
    return ref.watch(myListProvider.future);
  }
  
  final db = await ref.watch(databaseProvider.future);
  final repository = MyRepository(db);
  return repository.search(query);
});
```

---

## Screen Template

**File: `screens/[feature_name]_list_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/[feature_name]_provider.dart';
import '../widgets/[entity]_card.dart';

/// List screen for displaying all items
class MyListScreen extends ConsumerWidget {
  const MyListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(myListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Items'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Open search
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              // Navigate to create screen
            },
          ),
        ],
      ),
      body: itemsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Text('Error: $error'),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inbox,
                    size: 64,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  const Text('No items yet'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppConstants.defaultPadding),
            itemCount: items.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MyEntityCard(
                  item: items[index],
                  onTap: () {
                    // Navigate to detail screen
                  },
                  onDelete: () {
                    _showDeleteDialog(context, ref, items[index].id);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(myListProvider.notifier).deleteItem(id);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
```

---

## Widget Template

**File: `widgets/[entity]_card.dart`**

```dart
import 'package:flutter/material.dart';
import '../../../app/theme/colors.dart';
import '../models/[entity]_model.dart';

/// Card widget for displaying item information
class MyEntityCard extends StatelessWidget {
  final MyEntity item;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const MyEntityCard({
    Key? key,
    required this.item,
    required this.onTap,
    this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: Theme.of(context).textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.description,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      icon: const Icon(Icons.delete, color: AppColors.error),
                      onPressed: onDelete,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

## Form Screen Template

**File: `screens/[entity]_form_screen.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/helpers/validators.dart';
import '../models/[entity]_model.dart';
import '../providers/[feature_name]_provider.dart';

/// Form screen for creating/editing items
class MyEntityFormScreen extends ConsumerStatefulWidget {
  final MyEntity? item;

  const MyEntityFormScreen({Key? key, this.item}) : super(key: key);

  @override
  ConsumerState<MyEntityFormScreen> createState() => _MyEntityFormScreenState();
}

class _MyEntityFormScreenState extends ConsumerState<MyEntityFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.item?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item == null ? 'New Item' : 'Edit Item'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: Validators.validateProductName,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _handleSubmit,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final entity = widget.item?.copyWith(
        name: _nameController.text,
        description: _descriptionController.text,
      ) ?? MyEntity.create(
        name: _nameController.text,
        description: _descriptionController.text,
      );

      if (widget.item == null) {
        await ref.read(myListProvider.notifier).addItem(entity);
      } else {
        await ref.read(myListProvider.notifier).updateItem(entity);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}
```

---

## Module Export Template (Optional)

**File: `[feature_name]_module.dart`**

```dart
// Models
export 'models/[entity]_model.dart';

// Repositories
export 'repositories/[feature_name]_repository.dart';

// Providers
export 'providers/[feature_name]_provider.dart';

// Screens
export 'screens/[feature_name]_list_screen.dart';
export 'screens/[entity]_form_screen.dart';

// Widgets
export 'widgets/[entity]_card.dart';
```

---

## Database Table Template

**Add to `database_service.dart` in `_onCreate` method:**

```dart
await db.execute('''
  CREATE TABLE IF NOT EXISTS my_entity (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
''');
```

---

## Constants Template

**Add to `database_constants.dart`:**

```dart
static const String tableMyEntity = 'my_entity';
static const String columnMyEntityName = 'name';
static const String columnMyEntityDescription = 'description';
```

---

## Development Checklist

When implementing a new feature:

- [ ] Create feature directory structure
- [ ] Define model class with toMap/fromMap
- [ ] Create repository with CRUD operations
- [ ] Create Riverpod providers
- [ ] Create list screen
- [ ] Create form screen
- [ ] Create card/tile widgets
- [ ] Add database table in database_service
- [ ] Add constants in database_constants
- [ ] Add routes in router
- [ ] Test all operations
- [ ] Check error handling
- [ ] Verify logging
- [ ] Test on tablet and phone

---

## Tips & Best Practices

1. **Keep it modular** - Each feature should be independent
2. **Use repositories** - Don't access database directly from UI
3. **Handle errors** - Always use try-catch and proper exceptions
4. **Test thoroughly** - Test on multiple device sizes
5. **Log operations** - Use AppLogger for important operations
6. **Validate inputs** - Use validators for user input
7. **Format data** - Use helpers for dates and currency
8. **Null safety** - Use proper null handling
9. **Async/await** - Properly handle futures
10. **Code comments** - Document complex logic

---

**Use this template as a starting point for each new feature!**
