import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class EmergencyAlarmService {
  static const MethodChannel _channel =
      MethodChannel('com.prakira.app/emergency_alarm');

  static final EmergencyAlarmService _instance = EmergencyAlarmService._internal();
  factory EmergencyAlarmService() => _instance;
  EmergencyAlarmService._internal();

  bool _isAlarmActive = false;
  bool get isAlarmActive => _isAlarmActive;

  /// Trigger aggressive alarm: loud siren tone + heavy vibration + heads-up alert notification
  Future<bool> triggerEmergencyAlarm({
    String title = '⚠️ PERINGATAN DINI BANJIR (SIAGA 2/1)',
    String message = 'Tinggi Muka Air pos pantau meningkat drastis! Segera amankan barang berharga dan bersiap evakuasi.',
  }) async {
    try {
      _isAlarmActive = true;
      final result = await _channel.invokeMethod<bool>('triggerEmergencyAlarm', {
        'title': title,
        'message': message,
      });
      return result ?? true;
    } catch (e) {
      debugPrint('EmergencyAlarmService trigger error: $e');
      return false;
    }
  }

  /// Stop the alarm sound, stop vibration, and dismiss notification
  Future<bool> stopEmergencyAlarm() async {
    try {
      _isAlarmActive = false;
      final result = await _channel.invokeMethod<bool>('stopEmergencyAlarm');
      return result ?? true;
    } catch (e) {
      debugPrint('EmergencyAlarmService stop error: $e');
      return false;
    }
  }

  /// Open phone dialer directly
  Future<bool> dialPhoneNumber(String phone) async {
    try {
      final result = await _channel.invokeMethod<bool>('dialPhoneNumber', {
        'phone': phone,
      });
      return result ?? true;
    } catch (e) {
      debugPrint('EmergencyAlarmService dial error: $e');
      return false;
    }
  }

  /// Open official WhatsApp chat
  Future<bool> openWhatsApp({
    required String number,
    required String message,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('openWhatsApp', {
        'number': number,
        'message': message,
      });
      return result ?? true;
    } catch (e) {
      debugPrint('EmergencyAlarmService WhatsApp error: $e');
      return false;
    }
  }
}
