import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class SecureTokenStorage {
  Future<void> saveAccessToken(String token);
  Future<String?> getAccessToken();
  Future<void> deleteAccessToken();
  Future<void> saveRefreshToken(String token);
  Future<String?> getRefreshToken();
  Future<void> deleteRefreshToken();
  Future<void> saveUserName(String name);
  Future<String?> getUserName();
  Future<void> saveUserEmail(String email);
  Future<String?> getUserEmail();
  Future<void> saveAuthProvider(String provider);
  Future<String?> getAuthProvider();
  Future<void> clearAll();
}

class FlutterSecureTokenStorageImpl implements SecureTokenStorage {
  final FlutterSecureStorage _storage;
  static const String _accessTokenKey = 'secure_access_token';
  static const String _refreshTokenKey = 'secure_refresh_token';
  static const String _userNameKey = 'secure_user_name';
  static const String _userEmailKey = 'secure_user_email';
  static const String _authProviderKey = 'secure_auth_provider';

  static const AndroidOptions _androidOptions = AndroidOptions(
    encryptedSharedPreferences: true,
    resetOnError: true,
  );

  FlutterSecureTokenStorageImpl({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: _androidOptions,
            );

  @override
  Future<void> saveAccessToken(String token) async {
    try {
      await _storage.write(key: _accessTokenKey, value: token);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error saving accessToken: $e');
    }
  }

  @override
  Future<String?> getAccessToken() async {
    try {
      return await _storage.read(key: _accessTokenKey);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error reading accessToken: $e');
      return null;
    }
  }

  @override
  Future<void> deleteAccessToken() async {
    try {
      await _storage.delete(key: _accessTokenKey);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error deleting accessToken: $e');
    }
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    try {
      await _storage.write(key: _refreshTokenKey, value: token);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error saving refreshToken: $e');
    }
  }

  @override
  Future<String?> getRefreshToken() async {
    try {
      return await _storage.read(key: _refreshTokenKey);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error reading refreshToken: $e');
      return null;
    }
  }

  @override
  Future<void> deleteRefreshToken() async {
    try {
      await _storage.delete(key: _refreshTokenKey);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error deleting refreshToken: $e');
    }
  }

  @override
  Future<void> saveUserName(String name) async {
    try {
      await _storage.write(key: _userNameKey, value: name);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error saving userName: $e');
    }
  }

  @override
  Future<String?> getUserName() async {
    try {
      return await _storage.read(key: _userNameKey);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error reading userName: $e');
      return null;
    }
  }

  @override
  Future<void> saveUserEmail(String email) async {
    try {
      await _storage.write(key: _userEmailKey, value: email);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error saving userEmail: $e');
    }
  }

  @override
  Future<String?> getUserEmail() async {
    try {
      return await _storage.read(key: _userEmailKey);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error reading userEmail: $e');
      return null;
    }
  }

  @override
  Future<void> saveAuthProvider(String provider) async {
    try {
      await _storage.write(key: _authProviderKey, value: provider);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error saving authProvider: $e');
    }
  }

  @override
  Future<String?> getAuthProvider() async {
    try {
      return await _storage.read(key: _authProviderKey);
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error reading authProvider: $e');
      return null;
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      await _storage.deleteAll();
    } catch (e) {
      debugPrint('⚠️ SecureTokenStorage: Error clearing storage: $e');
    }
  }
}
