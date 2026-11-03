import '../network/token_provider.dart';
import 'secure_token_storage.dart';

class SessionManager implements TokenProvider {
  final SecureTokenStorage _storage;

  String? _cachedToken;
  String? _cachedUserName;
  String? _cachedUserEmail;
  String? _cachedAuthProvider;
  bool _isInitialized = false;

  SessionManager({required SecureTokenStorage storage}) : _storage = storage;

  /// Initializes the session manager by loading token and user info from secure storage.
  /// This should be called during app startup.
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      _cachedToken = await _storage.getAccessToken();
      _cachedUserName = await _storage.getUserName();
      _cachedUserEmail = await _storage.getUserEmail();
      _cachedAuthProvider = await _storage.getAuthProvider();
    } catch (e) {
      // Fallback gracefully without throwing so the app boots cleanly
      _cachedToken = null;
      _cachedUserName = null;
      _cachedUserEmail = null;
      _cachedAuthProvider = null;
    }
    _isInitialized = true;
  }

  @override
  Future<String?> getToken() async {
    if (!_isInitialized) {
      await initialize();
    }
    return _cachedToken;
  }

  /// Registered name from SSO or signup
  String get userName => _cachedUserName ?? '';

  /// Registered email
  String get userEmail => _cachedUserEmail ?? '';

  /// Auth provider used (e.g. 'google', 'apple', 'credentials')
  String? get authProvider => _cachedAuthProvider;

  /// Checks if a valid session exists.
  /// PRAKIRA implements persistent session (never auto-logout).
  /// User remains authenticated as long as profile data exists or tokens are present.
  Future<bool> hasValidSession() async {
    final token = await getToken();
    if (token != null && token.isNotEmpty) return true;
    final refreshToken = await getRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) return true;
    // As long as user profile is stored locally, keep session alive
    return userName.trim().isNotEmpty || userEmail.trim().isNotEmpty;
  }

  /// Saves the session securely.
  Future<void> saveSession(String accessToken, String refreshToken) async {
    await _storage.saveAccessToken(accessToken);
    await _storage.saveRefreshToken(refreshToken);
    _cachedToken = accessToken;
  }

  /// Saves the user profile info securely.
  Future<void> saveUserProfile({
    required String name,
    required String email,
    String? provider,
  }) async {
    await _storage.saveUserName(name);
    await _storage.saveUserEmail(email);
    if (provider != null) {
      await _storage.saveAuthProvider(provider);
      _cachedAuthProvider = provider;
    }
    _cachedUserName = name;
    _cachedUserEmail = email;
  }

  Future<String?> getRefreshToken() async {
    return await _storage.getRefreshToken();
  }

  /// Clears the session securely.
  Future<void> clearSession() async {
    await _storage.clearAll();
    _cachedToken = null;
    _cachedUserName = null;
    _cachedUserEmail = null;
    _cachedAuthProvider = null;
  }
}
