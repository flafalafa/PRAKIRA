import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/reports/data/models/citizen_report_models.dart';
import 'package:flood_guardian/features/reports/data/repositories/report_repository.dart';
import 'package:flood_guardian/features/reports/data/storage/report_offline_queue.dart';
import 'package:flood_guardian/features/reports/presentation/controllers/report_controller.dart';

class _InMemoryQueueStorage implements ReportQueueStorage {
  String? _raw;

  @override
  Future<String?> readRaw() async => _raw;

  @override
  Future<void> writeRaw(String value) async {
    _raw = value;
  }
}

class _FlakyReportRepository implements ReportRepository {
  bool shouldFailNetwork = true;
  int failStatusCode = 0;
  final List<String> sentClientReportIds = [];

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) async {
    if (shouldFailNetwork) {
      throw DioException.connectionError(
        requestOptions: RequestOptions(path: '/reports'),
        reason: 'Offline',
      );
    }
    if (failStatusCode >= 400) {
      throw DioException.badResponse(
        statusCode: failStatusCode,
        requestOptions: RequestOptions(path: '/reports'),
        response: Response(
          requestOptions: RequestOptions(path: '/reports'),
          statusCode: failStatusCode,
        ),
      );
    }
    sentClientReportIds.add(payload.clientReportId);
    return ReportCreateResult(
      id: 'srv-${payload.clientReportId}',
      clientReportId: payload.clientReportId,
      status: 'pending',
      trustScore: 0.5,
      levelCode: payload.levelCode,
      levelLabel: 'Setinggi betis',
      nearbyReportsLast2h: 1,
    );
  }

  @override
  Future<ReportConfirmResult> confirmReport(String reportId, String kind) =>
      throw UnimplementedError();

  @override
  Future<void> deleteReport(String reportId) async {}

  @override
  Future<void> flagReport(String reportId, String reason) async {}

  @override
  Future<AreaReportSummary> getAreaSummary(String areaId) =>
      throw UnimplementedError();

  @override
  Future<List<CitizenReportItem>> getMyReports() async => [];

  @override
  Future<List<CitizenReportItem>> getNearbyReports({
    required double lat,
    required double lng,
    int radiusM = 2000,
    int sinceHours = 6,
    int limit = 50,
  }) async =>
      [];

  @override
  Future<void> uploadPhoto(String reportId, Uint8List bytes,
      {String filename = 'report.jpg'}) async {}
}

void main() {
  test('ReportController queues offline reports and flushes when back online',
      () async {
    final storage = _InMemoryQueueStorage();
    final queue = ReportOfflineQueue(storage: storage);
    final repo = _FlakyReportRepository();
    final controller = ReportController(
      repository: repo,
      offlineQueue: queue,
    );

    final now = DateTime.now().toUtc();

    // 1. Offline network failure -> queued
    final res = await controller.submitReport(
      lat: -6.2568,
      lng: 106.6871,
      levelCode: 2,
      trend: 'rising',
      spotType: 'street',
      observedAt: now,
      clientReportId: 'cid-offline-1',
    );
    expect(res, isNull);
    expect(controller.lastSubmitQueued, isTrue);
    expect(controller.pendingQueueCount, 1);

    // 2. Also enqueue an expired (> 3h) report directly to verify pruning
    await queue.enqueue(
      ReportCreatePayload(
        clientReportId: 'cid-stale-old',
        lat: -6.2568,
        lng: 106.6871,
        levelCode: 1,
        trend: 'steady',
        spotType: 'street',
        observedAt: now.subtract(const Duration(hours: 4)),
      ),
    );

    // 3. Come back online -> flush prunes stale item and sends cid-offline-1 once
    repo.shouldFailNetwork = false;
    final flushed = await controller.flushOfflineQueue(now: now);
    expect(flushed, 1);
    expect(repo.sentClientReportIds, ['cid-offline-1']);
    expect(controller.pendingQueueCount, 0);
  });

  test('ReportController does not queue HTTP 422 validation errors', () async {
    final queue = ReportOfflineQueue(storage: _InMemoryQueueStorage());
    final repo = _FlakyReportRepository()
      ..shouldFailNetwork = false
      ..failStatusCode = 422;
    final controller = ReportController(
      repository: repo,
      offlineQueue: queue,
    );

    final res = await controller.submitReport(
      lat: -6.2568,
      lng: 106.6871,
      levelCode: 2,
      trend: 'steady',
      spotType: 'street',
    );
    expect(res, isNull);
    expect(controller.lastSubmitQueued, isFalse);
    expect(controller.pendingQueueCount, 0);
    expect(controller.errorMessage, isNotNull);
  });
}
