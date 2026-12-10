import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/outdoor/data/models/outdoor_models.dart';
import 'package:flood_guardian/features/outdoor/data/repositories/outdoor_repository.dart';
import 'package:flood_guardian/features/outdoor/presentation/controllers/outdoor_controller.dart';

class _StubOutdoorRepo implements OutdoorRepository {
  String? lastActivity;
  int? lastDuration;

  @override
  Future<List<ActivityProfileItem>> getActivities() async {
    return kDefaultActivityProfiles;
  }

  @override
  Future<RainWindowData> getRainWindow({
    required double lat,
    required double lng,
    String activity = 'run',
    int? durationMin,
  }) async {
    lastActivity = activity;
    lastDuration = durationMin;
    return RainWindowData.fromJson({
      'generated_at': '2026-12-09T12:50:00Z',
      'data_time': '2026-12-09T12:40:00Z',
      'data_age_min': 10,
      'status': 'ok',
      'verdict': 'tight',
      'activity': activity,
      'duration_min': durationMin ?? 60,
      'static_advice': 'Bawa jas hujan tipis bila rentang mepet.',
      'rain_now': {'class': 0, 'label': 'Tidak hujan'},
      'first_rain': {
        'eta_min': 40,
        'eta_min_low': 30,
        'eta_min_high': 55,
        'peak_class': 3,
        'peak_label': 'Lebat',
      },
      'clear_after_min': null,
      'timeline': [
        {'t_min': 0, 'class': 0},
        {'t_min': 10, 'class': 0},
        {'t_min': 20, 'class': 0},
        {'t_min': 30, 'class': 1},
        {'t_min': 40, 'class': 2},
        {'t_min': 50, 'class': 3},
        {'t_min': 60, 'class': 3},
      ],
      'confidence': {
        'score': 0.52,
        'level': 'sedang',
        'reasons': ['gerak_hujan_stabil', 'sel_kecil'],
      },
      'official_warning': {
        'active': false,
        'headline': null,
        'expires_at': null,
        'source': 'BMKG',
      },
      'notes': ['tidak_memprediksi_sel_baru'],
      'source': {
        'radar': 'rainviewer',
        'attribution': 'Weather data by RainViewer',
        'attribution_url': 'https://www.rainviewer.com',
        'max_zoom': 7,
      },
    });
  }

  @override
  Future<OutdoorReminderItem> createReminder(
      OutdoorReminderCreatePayload payload) async {
    return OutdoorReminderItem(
      id: 'rem-1',
      latRounded: -6.26,
      lngRounded: 106.69,
      activityType: payload.activityType,
      targetTime: payload.targetTime,
      notifyBeforeMinutes: payload.notifyBeforeMinutes,
      notifyAt: payload.targetTime
          .subtract(Duration(minutes: payload.notifyBeforeMinutes)),
      status: 'pending',
      createdAt: DateTime.utc(2026, 12, 9, 8, 0),
    );
  }

  @override
  Future<List<OutdoorReminderItem>> getReminders() async => [];

  @override
  Future<void> cancelReminder(String reminderId) async {}
}

void main() {
  test('OutdoorController parses Section II.6 response and manages activities/reminders',
      () async {
    final repo = _StubOutdoorRepo();
    final controller = OutdoorController(repository: repo);

    await controller.loadActivities();
    expect(controller.activities.length, 4);
    expect(controller.activities.first.key, 'run');
    expect(controller.activities.first.defaultDurationMin, 45);

    await controller.loadRainWindow(
      lat: -6.2568,
      lng: 106.6871,
      activity: 'run',
      durationMin: 60,
    );
    expect(repo.lastActivity, 'run');
    expect(repo.lastDuration, 60);

    final rw = controller.rainWindow!;
    expect(rw.status, 'ok');
    expect(rw.verdict, 'tight');
    expect(rw.rainNow.label, 'Tidak hujan');
    expect(rw.firstRain?.etaMinLow, 30);
    expect(rw.firstRain?.etaMinHigh, 55);
    expect(rw.timeline.length, 7);
    expect(rw.confidence.level, 'sedang');
    expect(rw.source.attribution, 'Weather data by RainViewer');
    expect(rw.source.maxZoom, 7);

    final target = DateTime.utc(2026, 12, 9, 12, 0);
    final rem = await controller.createReminder(
      lat: -6.2568,
      lng: 106.6871,
      activityType: 'run',
      targetTime: target,
    );
    expect(rem, isNotNull);
    expect(rem!.latRounded, -6.26);
    expect(controller.reminders.length, 1);

    final cancelled = await controller.cancelReminder('rem-1');
    expect(cancelled, isTrue);
    expect(controller.reminders.first.status, 'cancelled');
  });
}
