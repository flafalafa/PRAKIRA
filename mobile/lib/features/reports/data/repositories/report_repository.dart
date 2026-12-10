import 'dart:typed_data';
import '../datasources/report_remote_datasource.dart';
import '../models/citizen_report_models.dart';

abstract class ReportRepository {
  Future<ReportCreateResult> createReport(ReportCreatePayload payload);

  Future<List<CitizenReportItem>> getNearbyReports({
    required double lat,
    required double lng,
    int radiusM = 2000,
    int sinceHours = 6,
    int limit = 50,
  });

  Future<List<CitizenReportItem>> getMyReports();

  Future<ReportConfirmResult> confirmReport(String reportId, String kind);

  Future<void> flagReport(String reportId, String reason);

  Future<void> deleteReport(String reportId);

  Future<AreaReportSummary> getAreaSummary(String areaId);

  Future<void> uploadPhoto(
    String reportId,
    Uint8List bytes, {
    String filename = 'report.jpg',
  });
}

class ReportRepositoryImpl implements ReportRepository {
  final ReportRemoteDataSource _remoteDataSource;

  ReportRepositoryImpl({required ReportRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) {
    return _remoteDataSource.createReport(payload);
  }

  @override
  Future<List<CitizenReportItem>> getNearbyReports({
    required double lat,
    required double lng,
    int radiusM = 2000,
    int sinceHours = 6,
    int limit = 50,
  }) {
    return _remoteDataSource.fetchNearby(
      lat: lat,
      lng: lng,
      radiusM: radiusM,
      sinceHours: sinceHours,
      limit: limit,
    );
  }

  @override
  Future<List<CitizenReportItem>> getMyReports() {
    return _remoteDataSource.fetchMine();
  }

  @override
  Future<ReportConfirmResult> confirmReport(String reportId, String kind) {
    return _remoteDataSource.confirmReport(reportId, kind);
  }

  @override
  Future<void> flagReport(String reportId, String reason) {
    return _remoteDataSource.flagReport(reportId, reason);
  }

  @override
  Future<void> deleteReport(String reportId) {
    return _remoteDataSource.deleteReport(reportId);
  }

  @override
  Future<AreaReportSummary> getAreaSummary(String areaId) {
    return _remoteDataSource.fetchAreaSummary(areaId);
  }

  @override
  Future<void> uploadPhoto(
    String reportId,
    Uint8List bytes, {
    String filename = 'report.jpg',
  }) {
    return _remoteDataSource.uploadPhoto(reportId, bytes, filename: filename);
  }
}
