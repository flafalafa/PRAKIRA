import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../domain/services/push_notification_service.dart';
import '../../data/datasources/device_registration_remote_datasource.dart';

class NotificationHandler {
  final PushNotificationService _pushService;
  final DeviceRegistrationRemoteDataSource _deviceRepo;

  NotificationHandler({
    required PushNotificationService pushService,
    required DeviceRegistrationRemoteDataSource deviceRepo,
  })  : _pushService = pushService,
        _deviceRepo = deviceRepo;

  Stream<Map<String, dynamic>> get onNotificationTap => _pushService.onNotificationTap;

  Future<void> initializeAndRegisterToken() async {
    final state = await _pushService.requestPermission();
    if (state == NotificationPermissionState.granted) {
      final token = await _pushService.getToken();
      if (token != null) {
        await _registerToken(token);
      }
    }
  }

  Future<void> unregisterToken() async {
    final token = await _pushService.getToken();
    if (token != null) {
      try {
        await _deviceRepo.unregisterDeviceToken(token);
        debugPrint('✅ Token unregistered successfully');
      } catch (e) {
        debugPrint('❌ Failed to unregister token: $e');
      }
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      await _deviceRepo.registerDeviceToken(token);
      debugPrint('✅ Token registered successfully: $token');
    } catch (e) {
      debugPrint('❌ Failed to register token: $e');
    }
  }
}
