import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/core/network/api_client.dart';
import 'package:flood_guardian/core/services/feature_flag_service.dart';
import 'package:flood_guardian/features/outdoor/data/models/outdoor_models.dart';
import 'package:flood_guardian/features/outdoor/data/repositories/outdoor_repository.dart';
import 'package:flood_guardian/features/outdoor/presentation/controllers/outdoor_controller.dart';
import 'package:flood_guardian/features/outdoor/presentation/pages/rain_window_picker_page.dart';
import 'package:flood_guardian/features/outdoor/presentation/pages/rain_window_result_page.dart';

class _NoopApi implements ApiClient {
  @override
  Future<Response> delete(String path,
          {Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();
  @override
  Future<Response> get(String path,
          {Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();
  @override
  Future<Response> patch(String path,
          {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();
  @override
  Future<Response> post(String path,
          {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();
  @override
  Future<Response> put(String path,
          {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();
}

class _ReminderStubRepo implements OutdoorRepository {
  OutdoorReminderCreatePayload? createdPayload;

  @override
  Future<OutdoorReminderItem> createReminder(
      OutdoorReminderCreatePayload payload) async {
    createdPayload = payload;
    return OutdoorReminderItem(
      id: 'rem-ui-1',
      latRounded: -6.26,
      lngRounded: 106.69,
      activityType: payload.activityType,
      targetTime: payload.targetTime,
      notifyBeforeMinutes: payload.notifyBeforeMinutes,
      notifyAt: payload.targetTime.subtract(const Duration(minutes: 30)),
      status: 'pending',
      createdAt: DateTime.utc(2026, 12, 10),
    );
  }

  @override
  Future<void> cancelReminder(String reminderId) async {}
  @override
  Future<List<ActivityProfileItem>> getActivities() async =>
      kDefaultActivityProfiles;
  @override
  Future<RainWindowData> getRainWindow(
          {required double lat,
          required double lng,
          String activity = 'run',
          int? durationMin}) =>
      throw UnimplementedError();
  @override
  Future<List<OutdoorReminderItem>> getReminders() async => [];
}

RainWindowData _buildData({
  required String verdict,
  String status = 'ok',
  bool warningActive = false,
  int? clearAfterMin,
  FirstRainData? firstRain,
}) {
  return RainWindowData(
    generatedAt: DateTime.utc(2026, 12, 10, 2, 0),
    status: status,
    verdict: verdict,
    activity: 'run',
    durationMin: 45,
    staticAdvice: 'Bawa jas hujan tipis bila rentang mepet.',
    rainNow: RainNowData(
      rainClass: verdict == 'raining_now' ? 2 : 0,
      label: verdict == 'raining_now' ? 'Sedang' : 'Tidak hujan',
    ),
    firstRain: firstRain,
    clearAfterMin: clearAfterMin,
    timeline: const [
      RainTimelinePoint(tMin: 0, rainClass: 0),
      RainTimelinePoint(tMin: 10, rainClass: 1),
      RainTimelinePoint(tMin: 20, rainClass: 2),
      RainTimelinePoint(tMin: 30, rainClass: 3),
      RainTimelinePoint(tMin: 40, rainClass: 0),
      RainTimelinePoint(tMin: 50, rainClass: 0),
      RainTimelinePoint(tMin: 60, rainClass: 0),
    ],
    confidence: const ConfidenceData(
      score: 0.55,
      level: 'sedang',
      reasons: ['gerak_hujan_stabil'],
    ),
    officialWarning: OfficialWarningData(
      active: warningActive,
      headline: warningActive ? 'Hujan Lebat di Tangerang Selatan' : null,
      source: 'BMKG',
    ),
    notes: const ['tidak_memprediksi_sel_baru'],
    source: const RadarSourceData(
      attribution: 'Weather data by RainViewer',
    ),
  );
}

void main() {
  final args = RainWindowResultArgs(
    activity: kDefaultActivityProfiles.first, // run
    durationMin: 45,
    lat: -6.2568,
    lng: 106.6871,
    locationLabel: 'Pondok Kacang Prima',
  );

  testWidgets('RainWindowResultPage renders all 5 verdicts, timeline text, and mandatory attribution',
      (tester) async {
    final cases = <Map<String, dynamic>>[
      {'verdict': 'go', 'title': 'Aman untuk Lari 45 menit', 'warn': false},
      {
        'verdict': 'tight',
        'title': 'Mepet, hujan bisa datang sebelum selesai',
        'warn': true,
      },
      {
        'verdict': 'wait',
        'title': 'Sebaiknya tunda',
        'warn': false,
        'firstRain': const FirstRainData(
          etaMin: 20,
          etaMinLow: 10,
          etaMinHigh: 30,
          peakClass: 3,
          peakLabel: 'Lebat',
        ),
      },
      {
        'verdict': 'raining_now',
        'title': 'Sedang hujan di sekitar Anda',
        'warn': false,
        'clear': 25,
      },
      {
        'verdict': 'unavailable',
        'status': 'unavailable',
        'title': 'Data radar belum tersedia',
        'warn': true,
      },
    ];

    for (final c in cases) {
      await tester.pumpWidget(
        MaterialApp(
          home: RainWindowResultPage(
            args: args,
            initialDataOverride: _buildData(
              verdict: c['verdict'] as String,
              status: (c['status'] as String?) ?? 'ok',
              warningActive: c['warn'] as bool,
              firstRain: c['firstRain'] as FirstRainData?,
              clearAfterMin: c['clear'] as int?,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text(c['title'] as String), findsOneWidget);
      expect(
        find.text(
          'Prakiraan sampai 60 menit. Hujan baru yang terbentuk mendadak tidak terbaca radar.',
        ),
        findsOneWidget,
      );
      // Timeline text labels present (not color alone)
      expect(find.text('Tidak hujan'), findsWidgets);
      expect(find.text('Ringan'), findsWidgets);

      // Attribution always rendered
      await tester.scrollUntilVisible(
        find.text('Weather data by RainViewer'),
        200,
      );
      expect(find.text('Weather data by RainViewer'), findsOneWidget);

      if (c['warn'] == true) {
        expect(find.text('Peringatan: BMKG'), findsOneWidget);
      }
    }
  });

  testWidgets('Ingatkan saya button respects outdoor_reminders flag and saves reminder',
      (tester) async {
    final flags = FeatureFlagService(apiClient: _NoopApi());
    final repo = _ReminderStubRepo();
    final ctrl = OutdoorController(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: RainWindowResultPage(
          args: args,
          controller: ctrl,
          featureFlagService: flags,
          initialDataOverride: _buildData(verdict: 'tight'),
        ),
      ),
    );

    expect(find.text('Ingatkan saya'), findsNothing);

    flags.setFlagsForTesting({'outdoor_reminders': true});
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Ingatkan saya'), 200);
    await tester.ensureVisible(find.text('Ingatkan saya'));
    await tester.pumpAndSettle();
    expect(find.text('Ingatkan saya'), findsOneWidget);

    await tester.tap(find.text('Ingatkan saya'));
    await tester.pumpAndSettle();

    expect(find.text('Simpan Pengingat'), findsOneWidget);
    await tester.tap(find.text('Simpan Pengingat'));
    await tester.pumpAndSettle();

    expect(repo.createdPayload, isNotNull);
    expect(repo.createdPayload!.activityType, 'run');
  });
}
