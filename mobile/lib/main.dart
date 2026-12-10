import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/config/app_config.dart';
import 'core/logging/app_logger.dart';
import 'core/storage/storage_provider.dart';
import 'core/di/service_locator.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint("Handling a background message: ${message.messageId}");
  } catch (e) {
    debugPrint("Background message handler error: $e");
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Catch framework errors gracefully
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('🔴 FlutterError: ${details.exceptionAsString()}');
  };

  // Catch uncaught async errors
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('🔴 PlatformDispatcher error: $error\n$stack');
    return true; // handled
  };

  // Prevent red/grey/white screen crash in release mode
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: const Color(0xFFF8FAFC),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.info_outline_rounded, size: 48, color: Color(0xFF2563EB)),
                const SizedBox(height: 16),
                const Text(
                  'PRAKIRA sedang memuat data...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Mohon tunggu sebentar',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  };

  debugPrint('🚀 STEP 1: Flutter Binding initialized');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(
      const Duration(seconds: 3),
      onTimeout: () => throw TimeoutException('Firebase init timed out'),
    );
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('⚠️ Firebase initialization failed or timed out ($e). Running without push notifications.');
  }

  // Initialize centralized logging
  try {
    AppLogger.init();
    debugPrint('🚀 STEP 2: Logger initialized');
  } catch (e) {
    debugPrint('⚠️ AppLogger init error: $e');
  }

  // Load environment configuration
  const String envArg = String.fromEnvironment('ENV', defaultValue: '');
  final String env =
      envArg.isNotEmpty ? envArg : (kReleaseMode ? 'production' : 'development');

  const String customApiUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  AppConfig.init(
    env,
    customBaseUrl: customApiUrl.isNotEmpty ? customApiUrl : null,
  );

  debugPrint(
    '🚀 STEP 3: AppConfig initialized: ${AppConfig.environment} (API: ${AppConfig.apiBaseUrl})',
  );

  // Initialize storage
  debugPrint('⏳ STEP 4: Starting StorageProvider...');
  try {
    await StorageProvider.init().timeout(const Duration(seconds: 3));
    debugPrint('✅ STEP 4: StorageProvider completed');
  } catch (e) {
    debugPrint('⚠️ StorageProvider.init error: $e');
  }

  // Initialize dependencies
  debugPrint('⏳ STEP 5: Starting ServiceLocator...');
  try {
    await ServiceLocator.instance.init().timeout(const Duration(seconds: 5));
    debugPrint('✅ STEP 5: ServiceLocator completed');
  } catch (e) {
    debugPrint('⚠️ ServiceLocator.init error: $e');
  }

  // Bootstrap Flutter application
  debugPrint('🎉 STEP 6: Calling runApp...');
  runApp(const FloodGuardianApp());
  debugPrint('🎉 STEP 7: runApp completed');
}
