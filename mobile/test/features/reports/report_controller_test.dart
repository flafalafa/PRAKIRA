import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/core/network/api_client.dart';
import 'package:flood_guardian/core/services/feature_flag_service.dart';
import 'package:flood_guardian/features/reports/data/models/citizen_report_models.dart';
import 'package:flood_guardian/features/reports/data/repositories/report_repository.dart';
import 'package:flood_guardian/features/reports/presentation/controllers/report_controller.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, dynamic> getResponses;

  _FakeApiClient({this.getResponses = const {}});

  @override
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool allowRetry = false,
  }) async {
    return Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: getResponses[path],
    );
  }

  @override
  Future<Response> post(String path,
      {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) {
    throw UnimplementedError();
  }

  @override
  Future<Response> put(String path,
      {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) {
    throw UnimplementedError();
  }

  @override
  Future<Response> patch(String path,
      {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) {
    throw UnimplementedError();
  }

  @override
  Future<Response> delete(String path,
      {Map<String, dynamic>? queryParameters, bool allowRetry = false}) {
    throw UnimplementedError();
  }
}

class _FakeReportRepository implements ReportRepository {
  ReportCreatePayload? lastCreatePayload;
  String? lastConfirmedKind;
  bool deletedCalled = false;

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) async {
    lastCreatePayload = payload;
    return ReportCreateResult(
      id: 'rep-1',
      clientReportId: payload.clientReportId,
      status: 'pending',
      trustScore: 0.5,
      levelCode: payload.levelCode,
      levelLabel: 'Setinggi betis',
      nearbyReportsLast2h: 1,
      nearbyMaxLevelCode: payload.levelCode,
    );
  }

  @override
  Future<List<CitizenReportItem>> getNearbyReports({
    required double lat,
    required double lng,
    int radiusM = 2000,
    int sinceHours = 6,
    int limit = 50,
  }) async {
    return [
      CitizenReportItem(
        id: 'rep-1',
        lat: lat,
        lng: lng,
        distanceM: 120,
        levelCode: 2,
        levelLabel: 'Setinggi betis',
        trend: 'rising',
        spotType: 'street',
        observedAt: DateTime.utc(2026, 12, 9, 10, 0),
        status: 'pending',
        confirmations: const ReportConfirmationsCount(stillThere: 1, receded: 0),
        isMine: false,
        hasPhoto: false,
      ),
    ];
  }

  @override
  Future<List<CitizenReportItem>> getMyReports() async => [];

  @override
  Future<ReportConfirmResult> confirmReport(
      String reportId, String kind) async {
    lastConfirmedKind = kind;
    return const ReportConfirmResult(
      reportId: 'rep-1',
      status: 'corroborated',
      confirmations: ReportConfirmationsCount(stillThere: 2, receded: 0),
    );
  }

  @override
  Future<void> flagReport(String reportId, String reason) async {}

  @override
  Future<void> deleteReport(String reportId) async {
    deletedCalled = true;
  }

  @override
  Future<AreaReportSummary> getAreaSummary(String areaId) async {
    return AreaReportSummary(areaId: areaId, reportCount: 1, corroboratedCount: 1);
  }

  @override
  Future<void> uploadPhoto(String reportId, Uint8List bytes,
      {String filename = 'report.jpg'}) async {}
}

void main() {
  test('FeatureFlagService defaults to false and updates from /config/flags',
      () async {
    final service = FeatureFlagService(
      apiClient: _FakeApiClient(getResponses: {
        '/config/flags': {
          'flags': {
            'citizen_reports_enabled': true,
            'citizen_report_photos': false,
          }
        }
      }),
    );

    expect(service.isEnabled('citizen_reports_enabled'), isFalse);
    await service.refreshFlags();
    expect(service.isLoaded, isTrue);
    expect(service.isEnabled('citizen_reports_enabled'), isTrue);
    expect(service.isEnabled('citizen_report_photos'), isFalse);
    expect(service.isEnabled('unknown_flag'), isFalse);
  });

  test('ReportController loads nearby, submits with UUID, and confirms',
      () async {
    final repo = _FakeReportRepository();
    final controller = ReportController(repository: repo);

    await controller.loadNearby(lat: -6.2568, lng: 106.6871);
    expect(controller.nearbyReports.length, 1);
    expect(controller.nearbyReports.first.status, 'pending');

    final res = await controller.submitReport(
      lat: -6.2568,
      lng: 106.6871,
      levelCode: 2,
      trend: 'rising',
      spotType: 'street',
    );
    expect(res, isNotNull);
    expect(repo.lastCreatePayload?.clientReportId.isNotEmpty, isTrue);

    final conf = await controller.confirmReport('rep-1', 'still_there');
    expect(conf?.status, 'corroborated');
    expect(controller.nearbyReports.first.status, 'corroborated');
    expect(controller.nearbyReports.first.confirmations.stillThere, 2);

    final deleted = await controller.deleteReport('rep-1');
    expect(deleted, isTrue);
    expect(repo.deletedCalled, isTrue);
    expect(controller.nearbyReports, isEmpty);
  });
}
