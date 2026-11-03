import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../domain/services/push_notification_service.dart';

class FirebasePushNotificationService implements PushNotificationService {
  FirebaseMessaging? _messaging;
  
  FirebasePushNotificationService() {
    if (Firebase.apps.isNotEmpty) {
      _messaging = FirebaseMessaging.instance;
    }
  }

  final _permissionController = StreamController<NotificationPermissionState>.broadcast();
  final _foregroundController = StreamController<Map<String, dynamic>>.broadcast();
  final _tapController = StreamController<Map<String, dynamic>>.broadcast();

  NotificationPermissionState _currentState = NotificationPermissionState.unknown;

  @override
  NotificationPermissionState get permissionState => _currentState;

  @override
  Stream<NotificationPermissionState> get onPermissionChanged => _permissionController.stream;

  @override
  Stream<Map<String, dynamic>> get onForegroundMessage => _foregroundController.stream;

  @override
  Stream<Map<String, dynamic>> get onNotificationTap => _tapController.stream;

  @override
  Future<void> initialize() async {
    if (_messaging == null) return;

    try {
      // Determine initial permission with timeout
      final settings = await _messaging!.getNotificationSettings().timeout(
        const Duration(seconds: 2),
      );
      _currentState = _mapSettingsToState(settings);
      _permissionController.add(_currentState);
    } catch (e) {
      // Non-critical, fallback to unknown
      _currentState = NotificationPermissionState.unknown;
    }

    try {
      // Foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (message.data.isNotEmpty) {
          _foregroundController.add(message.data);
        }
      });

      // Tap when app is in background but opened
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        if (message.data.isNotEmpty) {
          _tapController.add(message.data);
        }
      });
    } catch (e) {
      // Ignore background listener setup errors
    }

    try {
      // Check if app was launched from a terminated state via a notification
      final initialMessage = await _messaging!.getInitialMessage().timeout(
        const Duration(seconds: 2),
      );
      if (initialMessage != null && initialMessage.data.isNotEmpty) {
        // Need a slight delay to ensure UI is ready to handle tap
        Future.delayed(const Duration(milliseconds: 500), () {
          _tapController.add(initialMessage.data);
        });
      }
    } catch (e) {
      // Ignore initial message retrieval errors
    }
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    if (_messaging == null) return NotificationPermissionState.denied;
    final settings = await _messaging!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    _currentState = _mapSettingsToState(settings);
    _permissionController.add(_currentState);
    return _currentState;
  }

  @override
  Future<String?> getToken() async {
    if (_messaging == null) return null;
    try {
      return await _messaging!.getToken();
    } catch (e) {
      return null;
    }
  }

  NotificationPermissionState _mapSettingsToState(NotificationSettings settings) {
    switch (settings.authorizationStatus) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        return NotificationPermissionState.granted;
      case AuthorizationStatus.denied:
        return NotificationPermissionState.denied;
      case AuthorizationStatus.notDetermined:
        return NotificationPermissionState.unknown;
    }
  }

  void dispose() {
    _permissionController.close();
    _foregroundController.close();
    _tapController.close();
  }
}
