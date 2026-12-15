# PHASE 2: AUTHENTICATION & USER MANAGEMENT - ROADMAP

## Phase 2 Overview

Phase 2 will implement the authentication system and user management module for TuckPro Business Manager. This is a critical phase that enables all subsequent features.

---

## Phase 2 Objectives

### Primary Goals
1. ✅ Secure PIN-based authentication system
2. ✅ User account management (Owner and Employee)
3. ✅ Secure PIN hashing with salt
4. ✅ Session management
5. ✅ Login screen with numeric keypad
6. ✅ User profile management
7. ✅ Permission-based access control

### Success Criteria
- Users can create accounts with PINs
- Login screen is functional and secure
- Both Owner and Employee accounts work correctly
- Current user is tracked throughout the session
- Logout functionality works
- PIN is never stored in plain text
- Proper error handling for invalid credentials
- All audit logs are recorded

---

## Module Structure

```
lib/features/authentication/
├── models/
│   ├── user_model.dart                 # User data model
│   ├── pin_hash_model.dart             # PIN hashing support
│   └── login_state_model.dart          # Login state management
│
├── repositories/
│   └── auth_repository.dart            # Authentication database operations
│
├── providers/
│   ├── auth_provider.dart              # Auth state providers
│   ├── user_provider.dart              # Current user providers
│   ├── auth_notifier.dart              # Auth business logic
│   └── session_provider.dart           # Session management
│
├── services/
│   └── pin_service.dart                # PIN hashing and verification
│
├── screens/
│   ├── login_screen.dart               # Main login screen
│   ├── pin_entry_screen.dart           # PIN numeric keypad
│   ├── user_setup_screen.dart          # Initial user creation
│   └── user_profile_screen.dart        # User profile management
│
└── widgets/
    ├── pin_keypad.dart                 # Numeric PIN entry widget
    ├── user_card.dart                  # User information card
    └── pin_input_field.dart            # PIN input field widget
```

---

## Detailed Implementation Tasks

### Task 1: User Model & Database
**Deliverable:** User model and database integration

```dart
// User Model Structure
class User {
  - id: String (UUID v4)
  - name: String
  - type: UserType (enum: owner, employee)
  - pinHash: String (hashed PIN)
  - pinSalt: String (hash salt)
  - isActive: bool
  - lastLogin: DateTime?
  - createdAt: DateTime
  - updatedAt: DateTime
}

// UserType Enum
enum UserType { owner, employee }
```

**Implementation Steps:**
1. Create `user_model.dart` with complete User class
2. Add toMap/fromMap methods
3. Create database table in `database_service.dart`
4. Add database constants
5. Verify model serialization

### Task 2: PIN Hashing Service
**Deliverable:** Secure PIN hashing and verification

```dart
// PIN Service
- hashPin(pin: String): {hash: String, salt: String}
- verifyPin(pin: String, hash: String, salt: String): bool
- generateSalt(): String
```

**Implementation Steps:**
1. Research and select hashing algorithm (bcrypt equivalent in Dart)
2. Create `pin_service.dart` with hashing functions
3. Implement salt generation
4. Test with known values
5. Add to utilities

**Security Considerations:**
- Use industry-standard hashing (argon2, bcrypt, or equivalent)
- Generate random salt for each PIN
- Never log PIN values
- Use timing-safe comparison
- Minimum PIN length: 4 digits
- Maximum PIN length: 6 digits

### Task 3: Authentication Repository
**Deliverable:** Database access layer for authentication

```dart
// Auth Repository Methods
- createUser(name: String, type: UserType, pin: String): String
- getUserById(id: String): User?
- getUserByType(type: UserType): User?
- verifyPin(userId: String, pin: String): bool
- updateUser(user: User): void
- deactivateUser(id: String): void
- getAllUsers(): List<User>
- recordLogin(userId: String): void
```

**Implementation Steps:**
1. Create `auth_repository.dart`
2. Implement all CRUD operations
3. Add proper error handling
4. Add audit logging for all operations
5. Test all methods

### Task 4: Riverpod Providers
**Deliverable:** State management for authentication

```dart
// Core Providers
- currentUserProvider: User?
- isAuthenticatedProvider: bool
- userTypeProvider: UserType?
- allUsersProvider: List<User>

// Notifiers
- AuthNotifier: Handles login/logout/registration
- SessionNotifier: Manages current session
```

**Implementation Steps:**
1. Create `auth_provider.dart` with all providers
2. Create `auth_notifier.dart` for business logic
3. Implement login logic with PIN verification
4. Implement logout logic
5. Implement user creation logic
6. Add proper state management

### Task 5: PIN Entry Widget
**Deliverable:** Reusable numeric PIN keypad

**Features:**
- Numeric keypad (0-9)
- Delete/backspace button
- Display masked PIN (circles/asterisks)
- Confirm button
- Clear button
- PIN length validation
- Vibration feedback

**Implementation Steps:**
1. Create `pin_keypad.dart` widget
2. Build UI with proper grid layout
3. Add button press handling
4. Add haptic feedback
5. Add animations
6. Make it responsive for tablet

### Task 6: Login Screen
**Deliverable:** Professional login interface

**Features:**
- App logo/branding
- PIN keypad widget
- User selection (dropdown or buttons)
- Error messaging
- Loading state
- Remember user option (optional)
- Professional styling

**Implementation Steps:**
1. Create `login_screen.dart`
2. Add app branding/logo
3. Integrate PIN keypad
4. Add user selection
5. Add error handling and display
6. Add loading indicator
7. Verify navigation on successful login

### Task 7: User Setup Screen
**Deliverable:** Initial user account creation

**Features:**
- Create Owner account first
- Create Employee account (optional)
- Name input field
- PIN entry (with confirmation)
- User type selection
- Validation and error handling

**Implementation Steps:**
1. Create `user_setup_screen.dart`
2. Build form with name and PIN fields
3. Add validation logic
4. Add account creation logic
5. Navigate to login after creation
6. Handle errors appropriately

### Task 8: User Profile Screen
**Deliverable:** User profile management

**Features:**
- Display current user info
- Change PIN functionality
- Logout button
- User preferences (future)
- Last login time
- Account type display

**Implementation Steps:**
1. Create `user_profile_screen.dart`
2. Display user information
3. Add change PIN feature
4. Add logout button
5. Add user preferences area
6. Add proper styling

### Task 9: Session Management
**Deliverable:** Maintain current user session

**Features:**
- Track current user ID
- Track user type
- Track login time
- Handle logout
- Persist session state (optional)
- Auto-logout after inactivity

**Implementation Steps:**
1. Create session provider
2. Implement current user tracking
3. Implement logout functionality
4. Add session initialization on app start
5. Handle session persistence
6. Add inactivity timeout (future)

### Task 10: Permission Integration
**Deliverable:** Prepare permission checks in repositories

**Features:**
- Helper function to check permissions
- Owner-only operations validation
- Employee restrictions
- Audit log permission attempts

**Implementation Steps:**
1. Create permission checker utility
2. Add permission checks to repositories
3. Throw AccessDeniedException when denied
4. Log denied access attempts
5. Test with different user types

---

## Implementation Order

### Week 1
1. ✅ User Model & Database (Task 1)
2. ✅ PIN Hashing Service (Task 2)
3. ✅ Authentication Repository (Task 3)

### Week 2
4. ✅ Riverpod Providers (Task 4)
5. ✅ PIN Entry Widget (Task 5)
6. ✅ Login Screen (Task 6)

### Week 3
7. ✅ User Setup Screen (Task 7)
8. ✅ User Profile Screen (Task 8)
9. ✅ Session Management (Task 9)
10. ✅ Permission Integration (Task 10)

---

## Testing Checklist

### Unit Tests
- [ ] PIN hashing produces consistent results
- [ ] PIN verification works correctly
- [ ] Invalid PIN is rejected
- [ ] User creation works
- [ ] User retrieval works
- [ ] Permission checks work

### Integration Tests
- [ ] User can be created
- [ ] User can login with correct PIN
- [ ] User cannot login with incorrect PIN
- [ ] Logout clears current user
- [ ] Current user is properly tracked
- [ ] Multiple users can exist

### UI Tests
- [ ] PIN keypad displays correctly
- [ ] All buttons work
- [ ] Error messages display
- [ ] Login navigates correctly
- [ ] Forms validate properly
- [ ] Responsive on phone and tablet

### Security Tests
- [ ] PIN is never displayed in logs
- [ ] PIN is never stored in plain text
- [ ] Hashing is consistent
- [ ] Salt is properly used
- [ ] Session is cleared on logout
- [ ] Invalid credentials don't reveal user existence

---

## Database Schema

### Users Table
```sql
CREATE TABLE users (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  user_type TEXT NOT NULL,              -- 'owner' or 'employee'
  pin_hash TEXT NOT NULL,               -- Hashed PIN
  pin_salt TEXT NOT NULL,               -- Hash salt
  is_active INTEGER NOT NULL DEFAULT 1,
  last_login TEXT,                      -- ISO 8601 format
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
```

---

## Code Examples

### PIN Hashing
```dart
// Creating user with PIN
final salt = PinService.generateSalt();
final {hash, salt} = PinService.hashPin('1234', salt);
await authRepository.createUser(
  name: 'John',
  type: UserType.owner,
  pinHash: hash,
  pinSalt: salt,
);

// Verifying PIN on login
final verified = PinService.verifyPin('1234', storedHash, storedSalt);
if (!verified) throw InvalidCredentialsException();
```

### Using Auth Provider
```dart
// Login
await ref.read(authProvider.notifier).login(userId, pin);

// Get current user
final currentUser = ref.watch(currentUserProvider);

// Logout
await ref.read(authProvider.notifier).logout();

// Check if authenticated
if (ref.watch(isAuthenticatedProvider)) {
  // Show dashboard
}
```

---

## Security Checklist

- [ ] PIN hashing implemented with salt
- [ ] Pin never logged in plain text
- [ ] PIN field masked during input
- [ ] Invalid credentials show generic error (no "user not found")
- [ ] Rate limiting for failed attempts (future)
- [ ] Session timeout on logout
- [ ] All auth operations logged
- [ ] Permissions checked at repository level
- [ ] No hardcoded PINs
- [ ] No PIN in exception messages

---

## Documentation to Create

1. **AUTH_MODULE.md** - Complete authentication module documentation
2. **SECURITY.md** - Security implementation details
3. **PIN_HASH_GUIDE.md** - PIN hashing implementation guide
4. **TESTING_GUIDE.md** - Testing procedures for auth module

---

## Common Pitfalls to Avoid

❌ Storing PIN in plain text
❌ Not using salt for hashing
❌ Revealing whether user exists in error messages
❌ Not logging authentication attempts
❌ Not checking permissions in business logic
❌ Hardcoding test PINs
❌ Not validating PIN length
❌ Displaying PIN in logs
❌ Not handling session on logout
❌ Race conditions in concurrent logins

---

## Success Metrics

- ✅ 100% PIN security (hashed with salt)
- ✅ All auth operations logged
- ✅ 0 plain text PINs in codebase
- ✅ All repositories validate permissions
- ✅ Login/logout fully functional
- ✅ User creation works
- ✅ 0 auth-related security vulnerabilities
- ✅ Works on phone and tablet
- ✅ All tests passing
- ✅ Documentation complete

---

## Tools & Resources

### PIN Hashing Libraries
- `crypto` package for hash functions
- `pointycastle` for encryption (if needed)
- Manual implementation using industry standards

### Flutter Packages
- `flutter_riverpod` for state management
- `sqflite` for database (already integrated)
- `uuid` for ID generation (already integrated)

### Testing
- `flutter_test` for unit tests
- `mockito` for mocking (optional)

---

## Timeline

**Phase 2 Duration:** 2-3 weeks

### Week 1: Core Implementation
- User model and database
- PIN hashing service
- Auth repository
- Basic Riverpod setup

### Week 2: UI Implementation
- PIN keypad widget
- Login screen
- User setup screen
- Session management

### Week 3: Polish & Testing
- User profile screen
- Permission integration
- Testing and debugging
- Documentation

---

## Success Criteria Checklist

### Functionality
- [ ] User can create account
- [ ] User can login with PIN
- [ ] User can logout
- [ ] Different user types work
- [ ] Invalid PIN is rejected
- [ ] Session maintained

### Security
- [ ] PIN never in plain text
- [ ] Proper hashing with salt
- [ ] No sensitive info in logs
- [ ] Permissions validated
- [ ] Audit trails maintained

### Quality
- [ ] Code follows style guide
- [ ] All tests passing
- [ ] Documentation complete
- [ ] No compilation errors
- [ ] Responsive design works
- [ ] Error handling comprehensive

---

## Questions & Decisions

### To Decide:
1. PIN hashing algorithm? (bcrypt, argon2, etc.)
2. Session persistence? (save to local storage)
3. Inactivity timeout? (how long)
4. Failed login attempts? (max retries, lockout)
5. PIN reset mechanism? (admin override, security questions)

---

## Post-Phase 2

After authentication is complete:
- Phase 3: Dashboard creation
- Phase 4: Product Management
- Phase 5: Inventory System
- Phase 6: Point of Sale
- ... and beyond

---

**Ready to implement Phase 2!**
