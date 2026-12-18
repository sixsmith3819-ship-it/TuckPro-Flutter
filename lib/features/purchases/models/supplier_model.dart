import 'package:flutter/material.dart';

/// Supplier model for purchase management
class Supplier {
  final String id;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Constructor
  const Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Factory constructor from map (database)
  factory Supplier.fromMap(Map<String, dynamic> map) {
    return Supplier(
      id: map['id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Convert to map (database)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create a new supplier
  factory Supplier.create({
    required String name,
    String? phone,
    String? address,
    String? notes,
  }) {
    final now = DateTime.now();
    return Supplier(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      phone: phone,
      address: address,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Get formatted contact info
  String get contactInfo {
    final parts = <String>[];
    if (phone != null && phone!.isNotEmpty) {
      parts.add(phone!);
    }
    if (address != null && address!.isNotEmpty) {
      parts.add(address!);
    }
    return parts.join(' • ');
  }

  /// Immutable copy with modifications
  Supplier copyWith({
    String? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'Supplier(id: $id, name: $name)';
}
