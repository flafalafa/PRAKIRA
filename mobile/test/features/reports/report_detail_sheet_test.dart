import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/reports/data/models/citizen_report_models.dart';
import 'package:flood_guardian/features/reports/data/repositories/report_repository.dart';
import 'package:flood_guardian/features/reports/presentation/controllers/report_controller.dart';
import 'package:flood_guardian/features/reports/presentation/widgets/report_detail_sheet.dart';

class _DetailStubRepo implements ReportRepository {
  String? confirmedKind;

  @override
  Future<ReportConfirmResult> confirmReport(
      String reportId, String kind) async {
    confirmedKind = kind;
    return const ReportConfirmResult(
      reportId: 'rep-map-1',
      status: 'corroborated',
      confirmations: ReportConfirmationsCount(stillThere: 2, receded: 0),
    );
  }

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) =>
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
  testWidgets('ReportDetailSheet confirms still_there and updates counts',
      (tester) async {
    final repo = _DetailStubRepo();
    final controller = ReportController(repository: repo);

    final report = CitizenReportItem(
      id: 'rep-map-1',
      lat: -6.2568,
      lng: 106.6871,
      distanceM: 180,
      levelCode: 2,
      levelLabel: 'Setinggi betis',
      trend: 'rising',
      spotType: 'street',
      observedAt: DateTime.utc(2026, 12, 9, 10, 0),
      status: 'pending',
      confirmations: const ReportConfirmationsCount(stillThere: 1, receded: 0),
      isMine: false,
      hasPhoto: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportDetailSheet(
            report: report,
            controller: controller,
          ),
        ),
      ),
    );

    expect(find.text('Genangan: Setinggi betis'), findsOneWidget);
    expect(find.text('Menunggu Konfirmasi'), findsOneWidget);

    await tester.tap(find.text('Masih Ada').last);
    await tester.pumpAndSettle();

    expect(repo.confirmedKind, 'still_there');
    expect(find.text('Terkorroborasi'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}
