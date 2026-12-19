import '../models/user_model.dart';
import '../../../core/utils/logger.dart';

/// Session service
/// Manages current user session in memory
class SessionService {
  static final SessionService _instance = SessionService._internal();
  
  User? _currentUser;
  DateTime? _sessionStartTime;
  DateTime? _lastActivityTime;
  static const Duration _inactivityTimeout = Duration(minutes: 60);

  SessionService._internal();

  factory SessionService() => _instance;

  /// Get current user
  User? get currentUser => _currentUser;

  /// Check if user is logged in
  bool get isLoggedIn => _currentUser != null;

  /// Get session start time
  DateTime? get sessionStartTime => _sessionStartTime;

  /// Get last activity time
  DateTime? get lastActivityTime => _lastActivityTime;

  /// Start a new session
  void startSession(User user) {
    try {
      _currentUser = user;
      _sessionStartTime = DateTime.now();
      _lastActivityTime = DateTime.now();

      AppLogger.authentication('Session started for user: ${user.id}');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to start session', e, stackTrace);
      rethrow;
    }
  }

  /// End current session
  void endSession() {
    try {
      if (_currentUser != null) {
        AppLogger.authentication('Session ended for user: ${_currentUser!.id}');
      }

      _currentUser = null;
      _sessionStartTime = null;
      _lastActivityTime = null;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to end session', e, stackTrace);
    }
  }

  /// Update last activity time
  /// Call this on user interactions to prevent timeout
  void recordActivity() {
    _lastActivityTime = DateTime.now();
  }

  /// Check if session has timed out
  bool get hasTimedOut {
    if (_lastActivityTime == null) return false;

    final timeSinceLastActivity = DateTime.now().difference(_lastActivityTime!);
    return timeSinceLastActivity > _inactivityTimeout;
  }

  /// Get session duration
  Duration get sessionDuration {
    if (_sessionStartTime == null) {
      return Duration.zero;
    }
    return DateTime.now().difference(_sessionStartTime!);
  }

  /// Get time remaining before timeout
  Duration get timeUntilTimeout {
    if (_lastActivityTime == null) {
      return Duration.zero;
    }

    final elapsed = DateTime.now().difference(_lastActivityTime!);
    final remaining = _inactivityTimeout.inSeconds - elapsed.inSeconds;

    return remaining > 0 ? Duration(seconds: remaining) : Duration.zero;
  }

  /// Check if current user is owner
  bool get isCurrentUserOwner => _currentUser?.isOwner ?? false;

  /// Check if current user is employee
  bool get isCurrentUserEmployee => _currentUser?.isEmployee ?? false;

  /// Get current user role
  UserRole? get currentUserRole => _currentUser?.role;

  /// Get current user ID
  String? get currentUserId => _currentUser?.id;

  /// Get current user name
  String? get currentUserName => _currentUser?.name;

  /// Switch user (logout and login as different user)
  void switchUser(User newUser) {
    try {
      AppLogger.authentication('Switching user from ${_currentUser?.id} to ${newUser.id}');
      endSession();
      startSession(newUser);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to switch user', e, stackTrace);
      rethrow;
    }
  }

  /// Clear session (for testing)
  void clearSession() {
    _currentUser = null;
    _sessionStartTime = null;
    _lastActivityTime = null;
  }

  /// Get session information
  Map<String, dynamic> getSessionInfo() {
    return {
      'isLoggedIn': isLoggedIn,
      'userId': _currentUser?.id,
      'userName': _currentUser?.name,
      'userRole': _currentUser?.role.name,
      'sessionStartTime': _sessionStartTime?.toIso8601String(),
      'lastActivityTime': _lastActivityTime?.toIso8601String(),
      'sessionDuration': sessionDuration.inSeconds,
      'hasTimedOut': hasTimedOut,
      'timeUntilTimeout': timeUntilTimeout.inSeconds,
    };
  }
}
