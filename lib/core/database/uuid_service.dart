import 'package:uuid/uuid.dart';
import '../utils/logger.dart';

/// UUID generation and management service for TuckPro
/// Handles all unique identifier generation
class UuidService {
  static const Uuid _uuid = Uuid();

  /// Generate a new UUID v4
  /// Returns a standard UUID string (e.g., "550e8400-e29b-41d4-a716-446655440000")
  static String generateId() {
    final id = _uuid.v4();
    AppLogger.debug('Generated UUID: $id');
    return id;
  }

  /// Generate a UUID v4 with custom namespace (for reproducible IDs)
  /// Useful for generating deterministic IDs based on input
  static String generateIdWithNamespace(String namespace, String name) {
    final id = _uuid.v5(Uuid.NAMESPACE_URL, '$namespace/$name');
    AppLogger.debug('Generated namespace UUID: $id');
    return id;
  }

  /// Generate multiple UUIDs at once
  static List<String> generateIds(int count) {
    final ids = List.generate(count, (_) => _uuid.v4());
    AppLogger.debug('Generated $count UUIDs');
    return ids;
  }

  /// Validate a UUID string
  /// Returns true if the string is a valid UUID format
  static bool isValidUuid(String? uuid) {
    if (uuid == null || uuid.isEmpty) return false;

    // Standard UUID regex pattern
    final uuidRegex = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      caseSensitive: false,
    );

    return uuidRegex.hasMatch(uuid);
  }

  /// Parse UUID and extract version
  /// UUID v4: third group starts with 4
  static int? getUuidVersion(String uuid) {
    try {
      final parts = uuid.split('-');
      if (parts.length != 5) return null;

      final versionChar = parts[2][0];
      return int.tryParse(versionChar);
    } catch (e) {
      AppLogger.warning('Failed to parse UUID version: $e');
      return null;
    }
  }

  /// Generate ID with timestamp prefix (for sortability)
  /// Format: [timestamp]-[uuid]
  static String generateSortableId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final uuid = _uuid.v4();
    return '$timestamp-$uuid';
  }

  /// Generate a short unique ID (first 12 characters of UUID)
  /// Useful for display purposes (less collision risk than 8 chars)
  static String generateShortId() {
    return _uuid.v4().replaceAll('-', '').substring(0, 12);
  }

  /// Generate ID for a specific entity type
  /// Format: [entity_type]_[uuid]
  static String generateEntityId(String entityType) {
    final uuid = _uuid.v4();
    return '${entityType}_$uuid';
  }

  /// Normalize UUID (remove hyphens, lowercase)
  static String normalizeUuid(String uuid) {
    return uuid.replaceAll('-', '').toLowerCase();
  }

  /// Format UUID from normalized format (add hyphens)
  static String formatUuid(String normalizedUuid) {
    if (normalizedUuid.length != 32) {
      throw FormatException('Invalid UUID format');
    }

    return '${normalizedUuid.substring(0, 8)}-'
        '${normalizedUuid.substring(8, 12)}-'
        '${normalizedUuid.substring(12, 16)}-'
        '${normalizedUuid.substring(16, 20)}-'
        '${normalizedUuid.substring(20)}';
  }

  /// Generate a batch of unique IDs with guarantee of uniqueness
  static Set<String> generateUniqueIdBatch(int count) {
    final ids = <String>{};

    while (ids.length < count) {
      ids.add(_uuid.v4());
    }

    AppLogger.debug('Generated unique batch of $count UUIDs');
    return ids;
  }

  /// Check if two UUIDs are equal (case-insensitive)
  static bool areUuidsEqual(String? uuid1, String? uuid2) {
    if (uuid1 == null || uuid2 == null) return false;
    return uuid1.toLowerCase() == uuid2.toLowerCase();
  }

  /// Generate placeholder UUID (all zeros)
  /// Useful for testing
  static String generatePlaceholderId() {
    return '00000000-0000-0000-0000-000000000000';
  }

  /// Check if UUID is placeholder
  static bool isPlaceholderId(String uuid) {
    return uuid == '00000000-0000-0000-0000-000000000000';
  }
}

/// ID generation context for specific entity types
class EntityIdGenerator {
  final String _entityType;

  EntityIdGenerator(this._entityType);

  /// Generate ID for this entity type
  String generate() {
    return UuidService.generateEntityId(_entityType);
  }

  /// Generate multiple IDs
  List<String> generateBatch(int count) {
    return List.generate(count, (_) => generate());
  }

  /// Validate that an ID belongs to this entity type
  bool validateId(String id) {
    return id.startsWith('${_entityType}_') && 
           UuidService.isValidUuid(id.replaceFirst('${_entityType}_', ''));
  }

  /// Extract UUID from entity ID
  String? extractUuid(String id) {
    final prefix = '${_entityType}_';
    if (id.startsWith(prefix)) {
      return id.replaceFirst(prefix, '');
    }
    return null;
  }
}

/// Pre-defined entity ID generators
class EntityIdGenerators {
  static final user = EntityIdGenerator('user');
  static final product = EntityIdGenerator('product');
  static final category = EntityIdGenerator('category');
  static final sale = EntityIdGenerator('sale');
  static final purchase = EntityIdGenerator('purchase');
  static final supplier = EntityIdGenerator('supplier');
  static final expense = EntityIdGenerator('expense');
  static final shift = EntityIdGenerator('shift');
  static final stockMovement = EntityIdGenerator('stock_movement');
  static final auditLog = EntityIdGenerator('audit_log');
}
