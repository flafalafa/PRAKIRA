import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../datasources/outdoor_remote_datasource.dart';
import '../models/outdoor_models.dart';

abstract class OutdoorRepository {
  Future<List<ActivityProfileItem>> getActivities();

  Future<RainWindowData> getRainWindow({
    required double lat,
    required double lng,
    String activity = 'run',
    int? durationMin,
  });

  Future<OutdoorReminderItem> createReminder(
      OutdoorReminderCreatePayload payload);

  Future<List<OutdoorReminderItem>> getReminders();

  Future<void> cancelReminder(String reminderId);
}

class OutdoorRepositoryImpl implements OutdoorRepository {
  static const String _activitiesCacheKey = 'prakira_outdoor_activities_v1';
  final OutdoorRemoteDataSource _remoteDataSource;

  OutdoorRepositoryImpl({required OutdoorRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<List<ActivityProfileItem>> getActivities() async {
    try {
      final remote = await _remoteDataSource.fetchActivities();
      if (remote.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            _activitiesCacheKey,
            jsonEncode(remote.map((e) => e.toJson()).toList()),
          );
        } catch (_) {}
        return remote;
      }
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_activitiesCacheKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw);
        if (list is List && list.isNotEmpty) {
          return list
              .whereType<Map<String, dynamic>>()
              .map(ActivityProfileItem.fromJson)
              .toList();
        }
      }
    } catch (_) {}

    return kDefaultActivityProfiles;
  }

  @override
  Future<RainWindowData> getRainWindow({
    required double lat,
    required double lng,
    String activity = 'run',
    int? durationMin,
  }) {
    return _remoteDataSource.fetchRainWindow(
      lat: lat,
      lng: lng,
      activity: activity,
      durationMin: durationMin,
    );
  }

  @override
  Future<OutdoorReminderItem> createReminder(
      OutdoorReminderCreatePayload payload) {
    return _remoteDataSource.createReminder(payload);
  }

  @override
  Future<List<OutdoorReminderItem>> getReminders() {
    return _remoteDataSource.fetchReminders();
  }

  @override
  Future<void> cancelReminder(String reminderId) {
    return _remoteDataSource.cancelReminder(reminderId);
  }
}
