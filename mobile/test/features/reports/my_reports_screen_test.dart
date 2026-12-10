import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/reports/data/models/citizen_report_models.dart';
import 'package:flood_guardian/features/reports/data/repositories/report_repository.dart';
import 'package:flood_guardian/features/reports/presentation/controllers/report_controller.dart';
import 'package:flood_guardian/features/reports/presentation/screens/my_reports_screen.dart';

class _MyReportsStubRepo implements ReportRepository {
  final List<CitizenReportItem> items = [
    CitizenReportItem(
      id: 'rep-mine-1',
      lat: -6.2568,
      lng: 106.6871,
      levelCode: 2,
      levelLabel: 'Setinggi betis',
      trend: 'rising',
      spotType: 'street',
      observedAt: DateTime.utc(2026, 12, 9, 10, 0),
      status: 'pending',
      confirmations: const ReportConfirmationsCount(stillThere: 1, receded: 0),
      isMine: true,
      hasPhoto: false,
    ),
  ];

  bool deleted = false;

  @override
  Future<List<CitizenReportItem>> getMyReports() async => List.of(items);

  @override
  Future<void> deleteReport(String reportId) async {
    deleted = true;
    items.removeWhere((e) => e.id == reportId);
  }

  @override
  Future<ReportConfirmResult> confirmReport(String reportId, String kind) =>
      throw UnimplementedError();

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) =>
      throw UnimplementedError();

  @override
  Future<void> flagReport(String reportId, String reason) async {}

  @override
  Future<AreaReportSummary> getAreaSummary(String areaId) =>
      throw UnimplementedError();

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
  testWidgets('MyReportsScreen renders user reports and deletes on confirm',
      (tester) async {
    final repo = _MyReportsStubRepo();
    final controller = ReportController(repository: repo);

    await tester.pumpWidget(
      MaterialApp(
        home: MyReportsScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Setinggi betis'), findsOneWidget);
    expect(find.text('Menunggu Konfirmasi'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus laporan'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Laporan?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(repo.deleted, isTrue);
    expect(find.text('Belum Ada Laporan Air'), findsOneWidget);
  });
}
