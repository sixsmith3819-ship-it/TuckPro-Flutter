/// Change type enum
enum ChangeType {
  cash,     // Customer left cash
  product,  // Customer left products
  storeCredit, // Store credit instead of cash
}

/// Change status enum
enum ChangeStatus {
  completed,  // Fully given in cash
  partial,    // Partial cash given, rest pending
  pending,    // Not yet settled
  settled,    // Settled/resolved
  declined,   // Customer declined change
}

extension ChangeTypeString on ChangeType {
  String get displayName {
    switch (this) {
      case ChangeType.cash:
        return 'Cash Left';
      case ChangeType.product:
        return 'Product Left';
      case ChangeType.storeCredit:
        return 'Store Credit';
    }
  }

  String get value {
    switch (this) {
      case ChangeType.cash:
        return 'cash';
      case ChangeType.product:
        return 'product';
      case ChangeType.storeCredit:
        return 'store_credit';
    }
  }

  static ChangeType fromString(String value) {
    switch (value) {
      case 'cash':
        return ChangeType.cash;
      case 'product':
        return ChangeType.product;
      case 'store_credit':
        return ChangeType.storeCredit;
      default:
        return ChangeType.cash;
    }
  }
}

extension ChangeStatusString on ChangeStatus {
  String get displayName {
    switch (this) {
      case ChangeStatus.completed:
        return 'Completed';
      case ChangeStatus.partial:
        return 'Partial';
      case ChangeStatus.pending:
        return 'Pending';
      case ChangeStatus.settled:
        return 'Settled';
      case ChangeStatus.declined:
        return 'Declined';
    }
  }

  String get value {
    switch (this) {
      case ChangeStatus.completed:
        return 'completed';
      case ChangeStatus.partial:
        return 'partial';
      case ChangeStatus.pending:
        return 'pending';
      case ChangeStatus.settled:
        return 'settled';
      case ChangeStatus.declined:
        return 'declined';
    }
  }

  static ChangeStatus fromString(String value) {
    switch (value) {
      case 'completed':
        return ChangeStatus.completed;
      case 'partial':
        return ChangeStatus.partial;
      case 'pending':
        return ChangeStatus.pending;
      case 'settled':
        return ChangeStatus.settled;
      case 'declined':
        return ChangeStatus.declined;
      default:
        return ChangeStatus.pending;
    }
  }
}

/// Model for tracking change left by customers
class LeftChange {
  final String id;
  final String saleId;
  final double totalChangeNeeded;    // Total change owed to customer
  final double changeGiven;          // Amount actually given in cash
  final double changePending;        // Amount still owed
  final ChangeType changeType;
  final String? notes;
  final ChangeStatus status;
  final String? cashierId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const LeftChange({
    required this.id,
    required this.saleId,
    required this.totalChangeNeeded,
    required this.changeGiven,
    required this.changePending,
    required this.changeType,
    this.notes,
    required this.status,
    this.cashierId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// For backward compatibility with old data
  /// Create from database map
  factory LeftChange.fromMap(Map<String, dynamic> map) {
    final amountLeft = (map['amount_left'] as num).toDouble();
    final changeGiven = map['change_given'] != null 
        ? (map['change_given'] as num).toDouble() 
        : amountLeft; // For backward compat
    final changePending = map['change_pending'] != null 
        ? (map['change_pending'] as num).toDouble() 
        : 0.0;
    
    return LeftChange(
      id: map['id'] as String,
      saleId: map['sale_id'] as String,
      totalChangeNeeded: amountLeft,
      changeGiven: changeGiven,
      changePending: changePending,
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
      'amount_left': totalChangeNeeded,
      'change_given': changeGiven,
      'change_pending': changePending,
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
    double? totalChangeNeeded,
    double? changeGiven,
    double? changePending,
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
      totalChangeNeeded: totalChangeNeeded ?? this.totalChangeNeeded,
      changeGiven: changeGiven ?? this.changeGiven,
      changePending: changePending ?? this.changePending,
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
      'LeftChange(id: $id, saleId: $saleId, totalChangeNeeded: $totalChangeNeeded, '
      'changeGiven: $changeGiven, changePending: $changePending, '
      'changeType: ${changeType.displayName}, status: ${status.displayName})';
}
