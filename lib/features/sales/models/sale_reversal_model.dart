import 'package:uuid/uuid.dart';

/// A record of a reversed (cancelled/voided) sale
/// When a sale is reversed, the entire transaction is effectively undone:
/// - Stock is restored to previous levels
/// - Revenue is not counted
/// - A reversal record is created for audit purposes
class SaleReversal {
  final String id;
  final String saleId;              // FK: sales.id (the sale being reversed)
  final String reversedBy;          // FK: users.id (who performed the reversal)
  final String? reason;             // Why was this reversed? (e.g., 'Customer Return', 'Duplicate Entry')
  final String? notes;              // Additional notes
  final DateTime createdAt;

  const SaleReversal({
    required this.id,
    required this.saleId,
    required this.reversedBy,
    this.reason,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'reversed_by': reversedBy,
      'reason': reason,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SaleReversal.fromMap(Map<String, dynamic> map) {
    return SaleReversal(
      id: map['id'] as String,
      saleId: map['sale_id'] as String,
      reversedBy: map['reversed_by'] as String,
      reason: map['reason'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Create a new reversal record
  static SaleReversal create({
    required String saleId,
    required String reversedBy,
    String? reason,
    String? notes,
  }) {
    return SaleReversal(
      id: const Uuid().v4(),
      saleId: saleId,
      reversedBy: reversedBy,
      reason: reason,
      notes: notes,
      createdAt: DateTime.now(),
    );
  }
}
