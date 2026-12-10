import '../../../../core/network/api_client.dart';
import '../models/outdoor_models.dart';

abstract class OutdoorRemoteDataSource {
  Future<List<ActivityProfileItem>> fetchActivities();

  Future<RainWindowData> fetchRainWindow({
    required double lat,
    required double lng,
    String activity = 'run',
    int? durationMin,
  });

  Future<OutdoorReminderItem> createReminder(
      OutdoorReminderCreatePayload payload);

  Future<List<OutdoorReminderItem>> fetchReminders();

  Future<void> cancelReminder(String reminderId);
}

class OutdoorRemoteDataSourceImpl implements OutdoorRemoteDataSource {
  final ApiClient _apiClient;

  OutdoorRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<List<ActivityProfileItem>> fetchActivities() async {
    final response = await _apiClient.get('/outdoor/activities');
    final items = response.data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => ActivityProfileItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<RainWindowData> fetchRainWindow({
    required double lat,
    required double lng,
    String activity = 'run',
    int? durationMin,
  }) async {
    final response = await _apiClient.get(
      '/outdoor/rain-window',
      queryParameters: {
        'lat': lat,
        'lng': lng,
        'activity': activity,
        if (durationMin != null) 'duration_min': durationMin,
      },
    );
    return RainWindowData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<OutdoorReminderItem> createReminder(
      OutdoorReminderCreatePayload payload) async {
    final response = await _apiClient.post(
      '/outdoor/reminders',
      data: payload.toJson(),
    );
    return OutdoorReminderItem.fromJson(
        response.data as Map<String, dynamic>);
  }

  @override
  Future<List<OutdoorReminderItem>> fetchReminders() async {
    final response = await _apiClient.get('/outdoor/reminders');
    final items = response.data['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => OutdoorReminderItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> cancelReminder(String reminderId) async {
    await _apiClient.delete('/outdoor/reminders/$reminderId');
  }
}
