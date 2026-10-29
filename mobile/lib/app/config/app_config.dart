import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  static late String environment;
  static late String apiBaseUrl;
  static const String apiVersion = '/api/v1';
  static const int connectTimeout = 15000;
  static const int receiveTimeout = 15000;

  static bool get isDebugMode => environment == 'development';

  static void init(String env, {String? customBaseUrl}) {
    environment = env;

    const String envApiUrl =
        String.fromEnvironment('API_BASE_URL', defaultValue: '');
    final String? effectiveUrl = (customBaseUrl != null &&
            customBaseUrl.trim().isNotEmpty)
        ? customBaseUrl.trim()
        : (envApiUrl.trim().isNotEmpty ? envApiUrl.trim() : null);

    if (effectiveUrl != null) {
      apiBaseUrl = effectiveUrl;
      return;
    }

    switch (env) {
      case 'production':
        apiBaseUrl = 'https://api.prakira.id';
        break;
      case 'staging':
        apiBaseUrl = 'https://staging-api.prakira.id';
        break;
      case 'development':
      default:
        if (kIsWeb) {
          apiBaseUrl = 'http://103.181.143.205:8000';
        } else if (Platform.isAndroid) {
          apiBaseUrl = 'http://103.181.143.205:8000'; // Public VPS Server (Jakarta)
        } else if (Platform.isIOS) {
          apiBaseUrl = 'http://103.181.143.205:8000';
        } else {
          apiBaseUrl = 'http://103.181.143.205:8000';
        }
        break;
    }
  }
}
