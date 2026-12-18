# TuckPro Business Manager

A complete offline Android POS (Point of Sale) and Business Management application for small tuckshop businesses.

## 🎯 Project Overview

**TuckPro Business Manager** is a professional-grade Flutter application designed to help small tuckshop business owners manage their daily operations completely offline. The application supports two user roles (Business Owner and Employee/Cashier) with separate secure accounts.

### Key Features (Planned)
- ✅ Secure PIN-based authentication
- ✅ Complete product and inventory management
- ✅ Point of Sale (POS) system
- ✅ Stock purchase recording
- ✅ Sales transaction processing
- ✅ Financial reporting
- ✅ Employee management
- ✅ Expense tracking
- ✅ Shift management
- ✅ Receipt generation (PDF)
- ✅ Local backup and restore
- ✅ Completely offline operation

## 📱 Platform

- **Target:** Android (Android 7.0+)
- **Framework:** Flutter 3.x
- **Language:** Dart
- **Database:** SQLite (local only)

**Note:** This is an Android-only application. iOS, Web, and Desktop versions are not being developed.

## 🛠️ Technology Stack

| Component | Technology |
|-----------|-----------|
| Framework | Flutter 3.x |
| Language | Dart 3.12.2+ |
| State Management | Riverpod 2.x |
| Database | SQLite (sqflite) |
| PDF Generation | pdf + printing |
| ID Generation | UUID v4 |
| Formatting | intl |
| File Operations | path, file_picker, share_plus |

## 📂 Project Structure

```
lib/
├── main.dart                      # Application entry point
├── app/                           # Application configuration
│   ├── app.dart                   # Main app widget
│   ├── router.dart                # Route definitions
│   └── theme/                     # Theme configuration
├── core/                          # Core functionality
│   ├── constants/                 # App and DB constants
│   ├── database/                  # SQLite service
│   ├── exceptions/                # Custom exceptions
│   ├── helpers/                   # Utilities (validators, formatters)
│   ├── utils/                     # Logger and helpers
│   └── widgets/                   # Common UI components
├── features/                      # Feature modules
│   ├── authentication/            # Login and user management (Phase 2)
│   ├── dashboard/                 # Dashboard (Phase 3)
│   ├── products/                  # Product management (Phase 4)
│   ├── inventory/                 # Inventory management (Phase 5)
│   ├── sales/                     # POS and sales (Phase 6)
│   ├── reports/                   # Financial reports (Phase 7)
│   ├── suppliers/                 # Supplier management (Phase 8)
│   ├── expenses/                  # Expense tracking (Phase 8)
│   ├── employees/                 # Employee management (Phase 8)
│   ├── shifts/                    # Shift tracking (Phase 8)
│   └── settings/                  # App settings (Phase 8)
└── shared/                        # Shared models and widgets
```

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.x installed
- Dart 3.12.2 or higher
- Android SDK (API 24+)
- An Android device or emulator

### Installation

1. **Clone the repository:**
```bash
cd tuckpro_app
```

2. **Install dependencies:**
```bash
flutter pub get
```

3. **Run the application:**
```bash
flutter run
```

## 📚 Documentation

- **[QUICK_START.md](QUICK_START.md)** - Quick reference for common tasks
- **[ARCHITECTURE.md](ARCHITECTURE.md)** - Complete architecture documentation
- **[PHASE_1_COMPLETION.md](PHASE_1_COMPLETION.md)** - Phase 1 completion report
- **[PHASE_2_ROADMAP.md](PHASE_2_ROADMAP.md)** - Phase 2 planning and tasks
- **[FEATURE_TEMPLATE.md](FEATURE_TEMPLATE.md)** - Template for creating new features

## 🔄 Development Phases

### Phase 1: ✅ Project Initialization & Architecture (COMPLETE)
- Project structure established
- Riverpod configured
- Theme system created
- Database schema designed
- Core utilities implemented
- **Status:** Ready for Phase 2

### Phase 2: 🔄 Authentication & User Management (NEXT)
- PIN-based authentication
- User account management
- Session tracking
- Login screen UI
- Permission system
- **Est. Duration:** 2-3 weeks

### Phase 3: Dashboard
- Owner dashboard
- Employee dashboard
- Sales overview
- Low-stock alerts

### Phase 4: Product Management
- Product CRUD
- Category management
- Product search

### Phase 5: Inventory Management
- Stock tracking
- Low-stock monitoring
- Stock movements history
- Inventory adjustments

### Phase 6: Stock Purchases
- Purchase recording
- Automatic stock updates
- Purchase history
- Supplier management

### Phase 7: Point of Sale (POS)
- Shopping cart
- Transaction processing
- Receipt generation
- Sales history

### Phase 8: Advanced Features
- Financial reports
- Expense management
- Employee management
- Shift tracking
- Backup & restore

## 🎨 Theme & Styling

The application uses a professional Material 3 design system with:
- **Primary Color:** Professional Blue (#1E88E5)
- **Secondary Color:** Deep Orange (#FF6F00)
- **Status Colors:** Green (success), Red (error), Amber (warning), Cyan (info)
- **Responsive Design:** Optimized for phones and tablets

See [QUICK_START.md](QUICK_START.md) for color and typography reference.

## 🔐 Security Features

- **PIN Hashing:** Secure PIN storage with salt
- **No Plain Text:** PINs never stored unencrypted
- **Local Database:** No cloud sync, offline operation only
- **Audit Logging:** All operations logged
- **Role-Based Access:** Owner and Employee permissions
- **Permission Validation:** Checks at repository level

## 📊 Database

SQLite database with 14+ tables:
- Users (authentication)
- Products & Categories
- Sales & Sale Items
- Purchases & Purchase Items
- Inventory & Stock Movements
- Suppliers
- Expenses
- Business Settings
- Shifts
- Audit Logs

**Features:**
- Foreign key relationships
- Proper indexing
- UUID v4 identifiers
- Timestamp tracking
- Transaction support

## 🧪 Testing

Run tests with:
```bash
flutter test
```

Run specific test:
```bash
flutter test test/features/[feature]/test_name.dart
```

## 🔍 Code Quality

### Analyze Code
```bash
flutter analyze
```

### Format Code
```bash
dart format lib/
```

### View Package Info
```bash
flutter pub outdated
```

## 📱 Responsive Design

The application is fully responsive:

**Mobile Layout:**
- Bottom navigation
- Single-column layouts
- Compact cards
- Touch-friendly buttons

**Tablet Layout:**
- Navigation rail/sidebar
- Multi-column layouts
- Wider content areas
- Split-view support

## 🛡️ Offline First

✅ All features work completely offline:
- User authentication
- Product management
- Inventory tracking
- Sales processing
- Receipt generation
- Report generation
- Backup & restore

**No internet required for any core functionality.**

## 🗂️ Project Files

### Core Files
- `main.dart` - Application entry point with Riverpod wrapper
- `lib/app/app.dart` - Main application widget
- `lib/app/theme/theme.dart` - Theme configuration
- `lib/core/database/database_service.dart` - SQLite setup

### Configuration
- `pubspec.yaml` - Dependencies and project config
- `analysis_options.yaml` - Linting rules
- `android/` - Android project configuration

## 📋 Development Guidelines

### Code Style
- Use PascalCase for classes
- Use camelCase for methods/variables
- Use CONSTANT_CASE for constants
- Prefix private members with underscore

### Best Practices
- Keep features modular and independent
- Use repositories for data access
- Use Riverpod for state management
- Always validate user input
- Handle exceptions properly
- Log important operations
- Comment complex logic

### Testing
- Write unit tests for business logic
- Write widget tests for UI
- Test on both phone and tablet sizes
- Verify offline functionality
- Test error scenarios

## 🚨 Important Notes

⚠️ **Android Only:** This application is designed for Android only.

⚠️ **Offline Operation:** No internet connectivity is provided or used.

⚠️ **Local Database:** All data is stored locally in SQLite. No cloud sync.

⚠️ **PIN Security:** PINs are hashed with salt. Never store or log plain-text PINs.

⚠️ **Permission Checks:** Implement permission validation at the repository layer, not just the UI.

## 🤝 Contributing

When contributing to this project:
1. Follow the established project structure
2. Use the [FEATURE_TEMPLATE.md](FEATURE_TEMPLATE.md) for new features
3. Maintain the code style guidelines
4. Update relevant documentation
5. Test thoroughly on multiple devices

## 📞 Support

For questions or issues:
1. Check the documentation files
2. Review the [QUICK_START.md](QUICK_START.md)
3. Consult [ARCHITECTURE.md](ARCHITECTURE.md) for detailed information
4. See [FEATURE_TEMPLATE.md](FEATURE_TEMPLATE.md) for feature development

## 📄 License

This project is intended for TuckPro Business Manager development.

## 🎯 Project Status

```
Phase 1: ✅ COMPLETE
Phase 2: 🔄 IN PROGRESS (Scheduled)
Phase 3-10: 📋 PLANNED
```

**Current Version:** 1.0.0
**Last Updated:** December 2024

## 🗓️ Timeline

- **Phase 1:** Dec 2024 ✅
- **Phase 2:** Jan 2025 (Scheduled)
- **Phase 3-4:** Jan-Feb 2025
- **Phase 5-6:** Feb-Mar 2025
- **Phase 7-8:** Mar-Apr 2025
- **Phase 9-10:** Apr-May 2025

## ✨ Key Accomplishments

### Phase 1 Completed
- ✅ 39 core files created
- ✅ Database schema with 14+ tables
- ✅ Complete Riverpod setup
- ✅ Professional theme system
- ✅ 50+ helper functions
- ✅ 15+ custom exceptions
- ✅ Comprehensive documentation
- ✅ Feature templates
- ✅ Logging system
- ✅ Validation framework

## 🎓 Learning Resources

For developers working on this project:
- Flutter Documentation: https://flutter.dev
- Riverpod Documentation: https://riverpod.dev
- SQLite Documentation: https://www.sqlite.org
- Dart Documentation: https://dart.dev

## 📞 Contact

For questions about TuckPro Business Manager development, refer to the project documentation.

---

**TuckPro Business Manager** - Making business management simple, secure, and offline.

**Status:** 🟢 Active Development | **Phase:** 1/10 Complete | **Last Updated:** December 2024
