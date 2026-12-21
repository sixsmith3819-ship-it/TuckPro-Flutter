/// Change type enum
enum ChangeType {
  cash,     // Customer left cash
  product,  // Customer left products
}

/// Change status enum
enum ChangeStatus {
  pending,   // Not yet settled
  settled,   // Settled/resolved
}

extension ChangeTypeString on ChangeType {
  String get displayName {
    switch (this) {
      case ChangeType.cash:
        return 'Cash Left';
      case ChangeType.product:
        return 'Product Left';
    }
  }

  String get value {
    switch (this) {
      case ChangeType.cash:
        return 'cash';
      case ChangeType.product:
        return 'product';
    }
  }

  static ChangeType fromString(String value) {
    switch (value) {
      case 'cash':
        return ChangeType.cash;
      case 'product':
        return ChangeType.product;
      default:
        return ChangeType.cash;
    }
  }
}

extension ChangeStatusString on ChangeStatus {
  String get displayName {
    switch (this) {
      case ChangeStatus.pending:
        return 'Pending';
      case ChangeStatus.settled:
        return 'Settled';
    }
  }

  String get value {
    switch (this) {
      case ChangeStatus.pending:
        return 'pending';
      case ChangeStatus.settled:
        return 'settled';
    }
  }

  static ChangeStatus fromString(String value) {
    switch (value) {
      case 'pending':
        return ChangeStatus.pending;
      case 'settled':
        return ChangeStatus.settled;
      default:
        return ChangeStatus.pending;
    }
  }
}

/// Model for tracking change left by customers
class LeftChange {
  final String id;
  final String saleId;
  final double amountLeft;
  final ChangeType changeType;
  final String? notes;
  final ChangeStatus status;
  final String? cashierId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LeftChange({
    required this.id,
    required this.saleId,
    required this.amountLeft,
    required this.changeType,
    this.notes,
    required this.status,
    this.cashierId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from database map
  factory LeftChange.fromMap(Map<String, dynamic> map) {
    return LeftChange(
      id: map['id'] as String,
      saleId: map['sale_id'] as String,
      amountLeft: (map['amount_left'] as num).toDouble(),
      changeType: ChangeTypeString.fromString(map['change_type'] as String),
      notes: map['notes'] as String?,
      status: ChangeStatusString.fromString(map['status'] as String),
      cashierId: map['cashier_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'amount_left': amountLeft,
      'change_type': changeType.value,
      'notes': notes,
      'status': status.value,
      'cashier_id': cashierId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  LeftChange copyWith({
    String? id,
    String? saleId,
    double? amountLeft,
    ChangeType? changeType,
    String? notes,
    ChangeStatus? status,
    String? cashierId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LeftChange(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      amountLeft: amountLeft ?? this.amountLeft,
      changeType: changeType ?? this.changeType,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      cashierId: cashierId ?? this.cashierId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'LeftChange(id: $id, saleId: $saleId, amountLeft: $amountLeft, '
      'changeType: ${changeType.displayName}, status: ${status.displayName})';
}
