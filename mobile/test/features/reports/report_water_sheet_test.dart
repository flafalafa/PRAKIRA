import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/reports/data/models/citizen_report_models.dart';
import 'package:flood_guardian/features/reports/data/repositories/report_repository.dart';
import 'package:flood_guardian/features/reports/presentation/controllers/report_controller.dart';
import 'package:flood_guardian/features/reports/presentation/widgets/report_water_sheet.dart';

class _StubReportRepo implements ReportRepository {
  ReportCreatePayload? submitted;

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) async {
    submitted = payload;
    return ReportCreateResult(
      id: 'rep-sheet-1',
      clientReportId: payload.clientReportId,
      status: 'pending',
      trustScore: 0.5,
      levelCode: payload.levelCode,
      levelLabel: 'Setinggi lutut',
      nearbyReportsLast2h: 2,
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
  }) async =>
      [];

  @override
  Future<List<CitizenReportItem>> getMyReports() async => [];

  @override
  Future<ReportConfirmResult> confirmReport(String reportId, String kind) =>
      throw UnimplementedError();

  @override
  Future<void> flagReport(String reportId, String reason) async {}

  @override
  Future<void> deleteReport(String reportId) async {}

  @override
  Future<AreaReportSummary> getAreaSummary(String areaId) =>
      throw UnimplementedError();

  @override
  Future<void> uploadPhoto(String reportId, Uint8List bytes,
      {String filename = 'report.jpg'}) async {}
}

void main() {
  testWidgets('ReportWaterSheet submits selected level, trend, and spot quickly',
      (tester) async {
    final repo = _StubReportRepo();
    final controller = ReportController(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportWaterSheet(
            latitude: -6.2568,
            longitude: 106.6871,
            locationLabel: 'Pondok Kacang Prima',
            controller: controller,
          ),
        ),
      ),
    );

    expect(find.text('Laporkan Air Sekarang'), findsOneWidget);

    await tester.tap(find.text('Setinggi lutut (40 cm)'));
    await tester.pump();
    await tester.tap(find.text('Naik'));
    await tester.pump();
    await tester.tap(find.text('Halaman'));
    await tester.pump();

    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(repo.submitted, isNotNull);
    expect(repo.submitted!.levelCode, 3);
    expect(repo.submitted!.trend, 'rising');
    expect(repo.submitted!.spotType, 'yard');
    expect(repo.submitted!.lat, -6.2568);
    expect(repo.submitted!.lng, 106.6871);
  });
}
