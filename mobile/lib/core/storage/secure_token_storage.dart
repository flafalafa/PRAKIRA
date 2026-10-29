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

  FlutterSecureTokenStorageImpl({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  @override
  Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  @override
  Future<void> deleteAccessToken() async {
    await _storage.delete(key: _accessTokenKey);
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  @override
  Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  @override
  Future<void> deleteRefreshToken() async {
    await _storage.delete(key: _refreshTokenKey);
  }

  @override
  Future<void> saveUserName(String name) async {
    await _storage.write(key: _userNameKey, value: name);
  }

  @override
  Future<String?> getUserName() async {
    return await _storage.read(key: _userNameKey);
  }

  @override
  Future<void> saveUserEmail(String email) async {
    await _storage.write(key: _userEmailKey, value: email);
  }

  @override
  Future<String?> getUserEmail() async {
    return await _storage.read(key: _userEmailKey);
  }

  @override
  Future<void> saveAuthProvider(String provider) async {
    await _storage.write(key: _authProviderKey, value: provider);
  }

  @override
  Future<String?> getAuthProvider() async {
    return await _storage.read(key: _authProviderKey);
  }

  @override
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
