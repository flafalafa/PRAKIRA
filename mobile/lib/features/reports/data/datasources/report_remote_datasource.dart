import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../models/citizen_report_models.dart';

abstract class ReportRemoteDataSource {
  Future<ReportCreateResult> createReport(ReportCreatePayload payload);

  Future<List<CitizenReportItem>> fetchNearby({
    required double lat,
    required double lng,
    int radiusM = 2000,
    int sinceHours = 6,
    int limit = 50,
  });

  Future<List<CitizenReportItem>> fetchMine();

  Future<ReportConfirmResult> confirmReport(String reportId, String kind);

  Future<void> flagReport(String reportId, String reason);

  Future<void> deleteReport(String reportId);

  Future<AreaReportSummary> fetchAreaSummary(String areaId);

  Future<void> uploadPhoto(
    String reportId,
    Uint8List bytes, {
    String filename = 'report.jpg',
  });
}

class ReportRemoteDataSourceImpl implements ReportRemoteDataSource {
  final ApiClient _apiClient;

  ReportRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) async {
    final response = await _apiClient.post('/reports', data: payload.toJson());
    return ReportCreateResult.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<List<CitizenReportItem>> fetchNearby({
    required double lat,
    required double lng,
    int radiusM = 2000,
    int sinceHours = 6,
    int limit = 50,
  }) async {
    final response = await _apiClient.get(
      '/reports/nearby',
      queryParameters: {
        'lat': lat,
        'lng': lng,
        'radius_m': radiusM,
        'since_hours': sinceHours,
        'limit': limit,
      },
    );
    final items = (response.data['items'] as List<dynamic>? ?? []);
    return items
        .map((e) => CitizenReportItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<CitizenReportItem>> fetchMine() async {
    final response = await _apiClient.get('/reports/mine');
    final items = (response.data['items'] as List<dynamic>? ?? []);
    return items
        .map((e) => CitizenReportItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ReportConfirmResult> confirmReport(
      String reportId, String kind) async {
    final response = await _apiClient.post(
      '/reports/$reportId/confirm',
      data: {'kind': kind},
    );
    return ReportConfirmResult.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> flagReport(String reportId, String reason) async {
    await _apiClient.post(
      '/reports/$reportId/flag',
      data: {'reason': reason},
    );
  }

  @override
  Future<void> deleteReport(String reportId) async {
    await _apiClient.delete('/reports/$reportId');
  }

  @override
  Future<AreaReportSummary> fetchAreaSummary(String areaId) async {
    final response = await _apiClient.get('/areas/$areaId/report-summary');
    return AreaReportSummary.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> uploadPhoto(
    String reportId,
    Uint8List bytes, {
    String filename = 'report.jpg',
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    await _apiClient.post('/reports/$reportId/photo', data: formData);
  }
}
