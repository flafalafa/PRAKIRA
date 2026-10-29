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
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint("Handling a background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('🚀 STEP 1: Flutter Binding initialized');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('⚠️ Firebase initialization failed ($e). Running without push notifications.');
  }
  
  // Initialize centralized logging
  AppLogger.init();

  debugPrint('🚀 STEP 2: Logger initialized');

  // Load environment configuration
  const String env = String.fromEnvironment(
    'ENV',
    defaultValue: 'development',
  );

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

  await StorageProvider.init();

  debugPrint('✅ STEP 4: StorageProvider completed');

  // Initialize dependencies
  debugPrint('⏳ STEP 5: Starting ServiceLocator...');

  await ServiceLocator.instance.init();

  debugPrint('✅ STEP 5: ServiceLocator completed');

  // Bootstrap Flutter application
  debugPrint('🎉 STEP 6: Calling runApp...');

  runApp(const FloodGuardianApp());

  debugPrint('🎉 STEP 7: runApp completed');
}
