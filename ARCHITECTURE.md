# TuckPro Business Manager - Architecture Documentation

## Project Overview

TuckPro Business Manager is a complete offline Android POS and business management application built with Flutter and Dart. The application supports two user roles (Business Owner and Employee/Cashier) with separate accounts and role-based access control.

## Technology Stack

| Layer | Technology |
|-------|-----------|
| **Framework** | Flutter 3.x |
| **Language** | Dart |
| **State Management** | Riverpod 2.x |
| **Local Database** | SQLite (sqflite) |
| **PDF Generation** | pdf |
| **PDF Printing** | printing |
| **Unique IDs** | UUID v4 |
| **Date/Currency Formatting** | intl |
| **File Operations** | path |

## Project Structure

```
lib/
├── main.dart                           # Application entry point
│
├── app/
│   ├── app.dart                       # Main app widget with theme
│   ├── router.dart                    # Route definitions and constants
│   └── theme/
│       ├── theme.dart                 # Theme configuration
│       ├── colors.dart                # Color palette
│       └── text_themes.dart           # Typography styles
│
├── core/
│   ├── constants/
│   │   ├── app_constants.dart        # App-wide constants
│   │   └── database_constants.dart   # Database table/column names
│   │
│   ├── database/
│   │   ├── database_service.dart     # SQLite service and schema
│   │   └── database_provider.dart    # Riverpod providers
│   │
│   ├── exceptions/
│   │   └── app_exceptions.dart       # Custom exception classes
│   │
│   ├── helpers/
│   │   ├── validators.dart           # Input validation functions
│   │   ├── currency_helper.dart      # Currency formatting
│   │   └── date_helper.dart          # Date/time formatting
│   │
│   ├── utils/
│   │   └── logger.dart               # Logging utility
│   │
│   └── widgets/
│       └── [common_widgets]          # Reusable UI components
│
├── features/
│   ├── authentication/               # Login, PIN management
│   ├── dashboard/                    # Owner and Employee dashboards
│   ├── products/                     # Product CRUD operations
│   ├── categories/                   # Category management
│   ├── inventory/                    # Stock management
│   ├── purchases/                    # Stock purchase recording
│   ├── sales/                        # POS and sales transactions
│   ├── suppliers/                    # Supplier management
│   ├── expenses/                     # Expense tracking
│   ├── reports/                      # Financial and stock reports
│   ├── employees/                    # Employee management
│   ├── shifts/                       # Shift tracking
│   └── settings/                     # App settings and backup
│
└── shared/
    ├── models/                       # Shared data models
    └── widgets/                      # Shared UI components
```

## Core Architecture Patterns

### 1. Feature-Based Structure

Each feature follows a consistent structure:

```
features/[feature_name]/
├── models/                    # Data models for this feature
│   ├── [model_name].dart
│   └── [model_name]_model.dart
├── repositories/              # Data access layer
│   └── [feature_name]_repository.dart
├── providers/                 # Riverpod state management
│   ├── [feature_name]_provider.dart
│   └── [feature_name]_notifier.dart
├── screens/                   # UI screens
│   ├── [screen_name]_screen.dart
│   └── [screen_name]_screen.dart
└── widgets/                   # Feature-specific widgets
    └── [widget_name].dart
```

### 2. State Management (Riverpod)

We use three main Riverpod provider types:

#### AsyncNotifierProvider
Used for asynchronous database operations:
```dart
final productListProvider = AsyncNotifierProvider<ProductListNotifier, List<Product>>(
  () => ProductListNotifier(),
);
```

#### NotifierProvider
Used for synchronous state management:
```dart
final cartProvider = NotifierProvider<CartNotifier, Cart>(
  () => CartNotifier(),
);
```

#### StateProvider
Used for simple UI state:
```dart
final filterProvider = StateProvider<String>((ref) => 'all');
```

### 3. Database Layer

**SQLite Schema:**
- 14 main tables covering all business operations
- Foreign key relationships for data integrity
- Proper indexing for query performance
- Support for SQLite transactions for multi-step operations

**Key Tables:**
- `users` - Authentication and user management
- `products` - Product information
- `categories` - Product categories
- `sales` - Sales transactions
- `sale_items` - Individual sale line items
- `purchases` - Stock purchase records
- `purchase_items` - Individual purchase items
- `stock_movements` - Inventory history
- `suppliers` - Supplier information
- `expenses` - Business expenses
- `business_settings` - Configuration
- `shifts` - Employee shift tracking
- `audit_logs` - Operation audit trail

### 4. Exception Handling

Custom exception hierarchy for type-safe error handling:

```
AppException (base)
├── AuthenticationException
│   ├── InvalidCredentialsException
│   └── UserNotFoundException
├── DatabaseException
│   ├── DatabaseInitializationException
│   └── DatabaseQueryException
├── ProductException
│   └── ProductNotFoundException
├── InventoryException
│   └── InsufficientStockException
├── SalesException
│   └── InvalidSaleDataException
├── PermissionException
│   └── AccessDeniedException
├── ValidationException
│   └── InvalidInputException
└── FileOperationException
    ├── BackupCreationException
    └── RestoreOperationException
```

### 5. Helper Utilities

#### Validators
Input validation for:
- PIN format (4-6 digits)
- Product names
- Prices and quantities
- Supplier information
- Expense details

#### CurrencyHelper
- Currency formatting with symbols
- Percentage calculations
- Profit margin calculations
- Quantity formatting

#### DateHelper
- Date and time formatting
- Time period calculations (today, week, month)
- Duration formatting
- Relative time (e.g., "2 hours ago")

#### Logger
Debug logging with categories:
- INFO, DEBUG, WARNING, ERROR, CRITICAL
- Database operations
- Authentication events
- Transactions
- Performance metrics

## Security Architecture

### Authentication
- **PIN-Based:** 4-6 digit numeric PIN
- **Hashing:** Salted PIN hashing using bcrypt-equivalent
- **Session:** Current user tracking in memory
- **No Plain Text:** PINs never stored unencrypted

### Authorization (Role-Based Access Control)

#### Owner Permissions
- Full access to all modules
- Product and category management
- Financial reports
- Employee management
- Backup and restore
- Settings configuration

#### Employee Permissions
- Access to POS only
- View own sales history
- View low-stock alerts
- Cannot access:
  - Cost prices
  - Profit reports
  - Inventory adjustments
  - Financial information
  - Settings

**Security Implementation:**
- Permission checks at repository layer (not just UI)
- Current user tracked throughout session
- Transaction audit logging
- No bypassing through direct navigation

## Responsive Design Strategy

### Mobile Layout
- Bottom navigation for primary navigation
- Compact card layouts
- Single-column lists
- Touch-friendly buttons (48x48 minimum)
- Full-width forms

### Tablet Layout
- Navigation rail (left sidebar)
- Multi-column layouts
- Split-view for master-detail
- Wider content containers
- Side-by-side information

**Implementation:**
```dart
if (MediaQuery.of(context).size.width > 600) {
  // Tablet layout
} else {
  // Mobile layout
}
```

## Offline-First Design

All essential operations work without internet:
1. **Local Storage:** SQLite for all data persistence
2. **No Cloud Sync:** Data stored locally only
3. **No Authentication Service:** PIN verified locally
4. **PDF Generation:** Offline receipt generation
5. **File Access:** Local backup and restore

## Data Integrity

### Transaction Management
Multi-step operations use SQLite transactions:
```dart
await db.transaction((txn) async {
  // Multiple operations
  // All-or-nothing execution
});
```

### Referential Integrity
- Foreign key constraints enabled
- Cascading operations where appropriate
- No orphaned records

### Audit Trails
All important operations logged:
- User responsible
- Action performed
- Previous value
- New value
- Timestamp

## Performance Considerations

1. **Indexing:** Strategic indexes on frequently queried columns
2. **Pagination:** Large lists loaded incrementally
3. **Caching:** Riverpod providers cache state appropriately
4. **Lazy Loading:** Images and heavy data loaded on demand
5. **Query Optimization:** Specific column selection, WHERE clauses

## Testing Strategy (Future Implementation)

- Unit tests for business logic
- Widget tests for UI components
- Integration tests for database operations
- End-to-end tests for critical flows

## Development Phases

### Phase 1: Foundation & Architecture ✓
- Project structure
- Theme and styling
- Database setup
- Constants and helpers

### Phase 2: Authentication
- PIN-based login
- User account management
- Session tracking
- Role-based access

### Phase 3: Product & Inventory Management
- Product CRUD
- Category management
- Stock tracking
- Low-stock monitoring

### Phase 4: Point of Sale
- Shopping cart
- Transaction processing
- Receipt generation
- Sales history

### Phase 5: Advanced Features
- Financial reports
- Supplier management
- Expense tracking
- Shift management

### Phase 6: Backup & Export
- Local backup system
- Data restoration
- Report export
- Settings management

## Code Style Guidelines

### Naming Conventions
- **Classes:** PascalCase (e.g., `ProductRepository`)
- **Methods/Variables:** camelCase (e.g., `calculateProfit`)
- **Constants:** CONSTANT_CASE in const declarations
- **Private members:** Prefix with underscore (e.g., `_internal`)

### File Organization
- One public class per file (exceptions allowed for related types)
- Imports organized: dart → flutter → packages → local
- Meaningful file names matching content

### Documentation
- Dartdoc comments for public APIs
- Inline comments for complex logic
- README files for feature directories

## Future Enhancements

1. **Cloud Sync:** Optional cloud backup with local priority
2. **Multi-Language:** Internationalization support
3. **Advanced Reports:** More detailed analytics
4. **Mobile Payments:** Integration with payment systems
5. **User Preferences:** Customizable settings per user
6. **Dark Mode:** Complete dark theme implementation

## Deployment Notes

- **Target:** Android 7.0+ (API 24+)
- **Device Support:** Phones and Tablets
- **Installation:** Direct APK installation or Play Store
- **Updates:** In-app update mechanism (future)
- **Performance:** Optimized for devices with minimal specs

## Important Notes

✓ No barcode scanning required
✓ Completely offline operation
✓ No external API dependencies
✓ No cloud storage mandatory
✓ Secure local authentication
✓ Full audit trail maintenance
✓ Responsive to all screen sizes
✓ Professional business application

---

**Last Updated:** December 2024
**Phase:** 1 - Foundation & Architecture (Complete)
