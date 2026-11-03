import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class LocalStorage {
  Future<void> saveString(String key, String value);
  Future<String?> getString(String key);
  Future<void> delete(String key);
  Future<void> clear();
}

abstract class SecureStorage {
  Future<void> saveSecret(String key, String value);
  Future<String?> getSecret(String key);
  Future<void> deleteSecret(String key);
  Future<void> clearSecrets();
}

class StorageProvider implements LocalStorage, SecureStorage {
  static SharedPreferences? _sharedPrefs;
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
  );

  static final StorageProvider _instance = StorageProvider._internal();
  factory StorageProvider() => _instance;
  StorageProvider._internal();

  static Future<void> init() async {
    try {
      _sharedPrefs = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 3),
      );
    } catch (e) {
      debugPrint('⚠️ StorageProvider.init failed: $e');
    }
  }

  // --- Local Storage Implementation ---
  @override
  Future<void> saveString(String key, String value) async {
    try {
      if (_sharedPrefs == null) await init();
      await _sharedPrefs?.setString(key, value);
    } catch (e) {
      debugPrint('⚠️ LocalStorage saveString error ($key): $e');
    }
  }

  @override
  Future<String?> getString(String key) async {
    try {
      if (_sharedPrefs == null) await init();
      return _sharedPrefs?.getString(key);
    } catch (e) {
      debugPrint('⚠️ LocalStorage getString error ($key): $e');
      return null;
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      if (_sharedPrefs == null) await init();
      await _sharedPrefs?.remove(key);
    } catch (e) {
      debugPrint('⚠️ LocalStorage delete error ($key): $e');
    }
  }

  @override
  Future<void> clear() async {
    try {
      if (_sharedPrefs == null) await init();
      await _sharedPrefs?.clear();
    } catch (e) {
      debugPrint('⚠️ LocalStorage clear error: $e');
    }
  }

  // --- Secure Storage Implementation ---
  @override
  Future<void> saveSecret(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (e) {
      debugPrint('⚠️ SecureStorage saveSecret error ($key): $e');
    }
  }

  @override
  Future<String?> getSecret(String key) async {
    try {
      return await _secureStorage.read(key: key);
    } catch (e) {
      debugPrint('⚠️ SecureStorage getSecret error ($key): $e');
      return null;
    }
  }

  @override
  Future<void> deleteSecret(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (e) {
      debugPrint('⚠️ SecureStorage deleteSecret error ($key): $e');
    }
  }

  @override
  Future<void> clearSecrets() async {
    try {
      await _secureStorage.deleteAll();
    } catch (e) {
      debugPrint('⚠️ SecureStorage clearSecrets error: $e');
    }
  }
}
