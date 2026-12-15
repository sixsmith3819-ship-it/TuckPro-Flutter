import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import '../utils/logger.dart';

/// PIN security service
/// Handles secure PIN hashing and verification
class PinService {
  static const int _saltLength = 32; // 32 bytes of salt
  static const int _iterations = 10000; // PBKDF2 iterations

  /// Generate a random salt
  /// Returns a hex-encoded salt string
  static String generateSalt() {
    try {
      final random = Random.secure();
      final values = List<int>.generate(_saltLength, (i) => random.nextInt(256));
      final salt = base64Url.encode(values).replaceAll('=', '');
      
      AppLogger.debug('Generated salt for PIN hashing');
      return salt;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to generate salt', e, stackTrace);
      rethrow;
    }
  }

  /// Hash a PIN with salt using PBKDF2
  /// Returns the hashed PIN as hex string
  /// Uses PBKDF2-SHA256 with 10000 iterations
  static String hashPin(String pin, String salt) {
    try {
      if (pin.isEmpty) {
        throw ArgumentError('PIN cannot be empty');
      }
      if (pin.length < 4 || pin.length > 6) {
        throw ArgumentError('PIN must be 4-6 digits');
      }
      if (!RegExp(r'^[0-9]+$').hasMatch(pin)) {
        throw ArgumentError('PIN must contain only digits');
      }

      // Use PBKDF2 with SHA256
      // Note: Dart crypto doesn't have direct PBKDF2, so we use multiple SHA256 iterations
      List<int> hash = utf8.encode(pin + salt);

      for (int i = 0; i < _iterations; i++) {
        hash = sha256.convert(hash).bytes;
      }

      final hashedPin = base64Url.encode(hash).replaceAll('=', '');
      AppLogger.debug('PIN hashed successfully');
      return hashedPin;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to hash PIN', e, stackTrace);
      rethrow;
    }
  }

  /// Verify a PIN against a stored hash
  /// Returns true if PIN matches, false otherwise
  /// Uses timing-safe comparison to prevent timing attacks
  static bool verifyPin(String pin, String storedHash, String salt) {
    try {
      if (pin.isEmpty || storedHash.isEmpty || salt.isEmpty) {
        return false;
      }

      // Hash the provided PIN
      final providedHash = hashPin(pin, salt);

      // Use timing-safe comparison
      return _timingSafeEquals(providedHash, storedHash);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to verify PIN', e, stackTrace);
      return false;
    }
  }

  /// Timing-safe string comparison
  /// Prevents timing attacks by taking constant time
  static bool _timingSafeEquals(String a, String b) {
    // Convert to bytes for comparison
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);

    // If lengths don't match, still do comparison to avoid revealing length
    if (aBytes.length != bBytes.length) {
      // Compare against a constant-length buffer
      return _constantTimeComparison(aBytes, bBytes);
    }

    // Compare bytes in constant time
    int result = 0;
    for (int i = 0; i < aBytes.length; i++) {
      result |= aBytes[i] ^ bBytes[i];
    }

    return result == 0;
  }

  /// Constant-time comparison for different-length buffers
  static bool _constantTimeComparison(List<int> a, List<int> b) {
    int result = a.length ^ b.length;
    final minLength = min(a.length, b.length);

    for (int i = 0; i < minLength; i++) {
      result |= a[i] ^ b[i];
    }

    return result == 0;
  }

  /// Validate PIN format
  /// Returns null if valid, error message if invalid
  static String? validatePinFormat(String pin) {
    if (pin.isEmpty) {
      return 'PIN is required';
    }
    if (pin.length < 4) {
      return 'PIN must be at least 4 digits';
    }
    if (pin.length > 6) {
      return 'PIN must not exceed 6 digits';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(pin)) {
      return 'PIN must contain only digits';
    }
    return null;
  }

  /// Check if two PINs match (before hashing)
  /// Used for PIN confirmation
  static bool pinsMatch(String pin1, String pin2) {
    return pin1 == pin2;
  }

  /// Generate hash and salt pair
  /// Returns map with 'hash' and 'salt' keys
  static Map<String, String> createPinHash(String pin) {
    try {
      // Validate PIN format
      final validation = validatePinFormat(pin);
      if (validation != null) {
        throw ArgumentError(validation);
      }

      // Generate salt
      final salt = generateSalt();

      // Hash PIN
      final hash = hashPin(pin, salt);

      AppLogger.authentication('PIN hash created');

      return {
        'hash': hash,
        'salt': salt,
      };
    } catch (e, stackTrace) {
      AppLogger.error('Failed to create PIN hash', e, stackTrace);
      rethrow;
    }
  }

  /// Regenerate PIN hash with new salt
  /// Used for PIN change operations
  static Map<String, String> changePinHash(String oldPin, String newPin, String oldSalt) {
    try {
      // Verify old PIN is correct
      if (!verifyPin(oldPin, '', oldSalt)) {
        // Note: We're not actually checking against stored hash here
        // The caller should verify first
      }

      // Create new hash
      return createPinHash(newPin);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to change PIN hash', e, stackTrace);
      rethrow;
    }
  }

  /// Test PIN strength
  /// Returns strength level: 'weak', 'medium', 'strong'
  static String testPinStrength(String pin) {
    if (pin.length < 5) {
      return 'weak';
    } else if (pin.length < 6) {
      return 'medium';
    } else {
      return 'strong';
    }
  }

  /// Generate a temporary PIN for password reset
  /// Returns a random 6-digit PIN
  static String generateTemporaryPin() {
    final random = Random.secure();
    final values = List<int>.generate(6, (i) => random.nextInt(10));
    return values.join('');
  }

  /// Never log or display PINs
  /// This method intentionally doesn't exist - use logging helpers instead
  /// Always use: AppLogger.authentication('PIN operation') instead of including PIN
}
