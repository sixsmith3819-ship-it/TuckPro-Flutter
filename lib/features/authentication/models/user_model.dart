import 'package:uuid/uuid.dart';

/// User role enum
enum UserRole {
  owner,    // Business owner - full access
  employee, // Employee/Cashier - restricted access
}

/// User model for TuckPro
/// Represents a user account in the system
class User {
  final String id;
  final String name;
  final UserRole role;
  final String pinHash;
  final String pinSalt;
  final bool isActive;
  final DateTime? lastLogin;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? profilePicturePath;
  final DateTime? profilePictureUpdatedAt;

  const User({
    required this.id,
    required this.name,
    required this.role,
    required this.pinHash,
    required this.pinSalt,
    required this.isActive,
    this.lastLogin,
    required this.createdAt,
    required this.updatedAt,
    this.profilePicturePath,
    this.profilePictureUpdatedAt,
  });

  /// Create a user from map (database retrieval)
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      name: map['name'] as String,
      role: map['user_type'] == 'owner' ? UserRole.owner : UserRole.employee,
      pinHash: map['pin_hash'] as String,
      pinSalt: map['pin_salt'] as String,
      isActive: (map['is_active'] as int) == 1,
      lastLogin: map['last_login'] != null 
          ? DateTime.parse(map['last_login'] as String)
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      profilePicturePath: map['profile_picture_path'] as String?,
      profilePictureUpdatedAt: map['profile_picture_updated_at'] != null
          ? DateTime.parse(map['profile_picture_updated_at'] as String)
          : null,
    );
  }

  /// Convert user to map (database storage)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'user_type': role == UserRole.owner ? 'owner' : 'employee',
      'pin_hash': pinHash,
      'pin_salt': pinSalt,
      'is_active': isActive ? 1 : 0,
      'last_login': lastLogin?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'profile_picture_path': profilePicturePath,
      'profile_picture_updated_at': profilePictureUpdatedAt?.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  User copyWith({
    String? id,
    String? name,
    UserRole? role,
    String? pinHash,
    String? pinSalt,
    bool? isActive,
    DateTime? lastLogin,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? profilePicturePath,
    DateTime? profilePictureUpdatedAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      pinHash: pinHash ?? this.pinHash,
      pinSalt: pinSalt ?? this.pinSalt,
      isActive: isActive ?? this.isActive,
      lastLogin: lastLogin ?? this.lastLogin,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      profilePicturePath: profilePicturePath ?? this.profilePicturePath,
      profilePictureUpdatedAt: profilePictureUpdatedAt ?? this.profilePictureUpdatedAt,
    );
  }

  /// Create a new user with generated ID
  static User create({
    required String name,
    required UserRole role,
    required String pinHash,
    required String pinSalt,
  }) {
    final now = DateTime.now();
    return User(
      id: const Uuid().v4(),
      name: name,
      role: role,
      pinHash: pinHash,
      pinSalt: pinSalt,
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Update last login timestamp
  User recordLogin() {
    return copyWith(lastLogin: DateTime.now(), updatedAt: DateTime.now());
  }

  /// Deactivate user
  User deactivate() {
    return copyWith(isActive: false, updatedAt: DateTime.now());
  }

  /// Check if user is an owner
  bool get isOwner => role == UserRole.owner;

  /// Check if user is an employee
  bool get isEmployee => role == UserRole.employee;

  /// Check if user has a profile picture
  bool get hasProfilePicture => profilePicturePath != null && profilePicturePath!.isNotEmpty;

  /// Get role as string
  String getRoleString() {
    return role == UserRole.owner ? 'Owner' : 'Employee';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'User(id: $id, name: $name, role: ${role.name})';
}
