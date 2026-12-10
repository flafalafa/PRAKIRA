import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/reports/data/models/citizen_report_models.dart';
import 'package:flood_guardian/features/reports/data/repositories/report_repository.dart';
import 'package:flood_guardian/features/reports/data/services/report_photo_processor.dart';
import 'package:flood_guardian/features/reports/presentation/controllers/report_controller.dart';

Uint8List _buildSyntheticJpegWithExif() {
  // SOI + APP0 (JFIF) + APP1 (EXIF GPS secret) + COM (comment) + SOS + payload + EOI
  final app0 = [0xFF, 0xE0, 0x00, 0x06, 0x4A, 0x46, 0x49, 0x46];
  final exifPayload = 'ExifGPS-6.2568,106.6871'.codeUnits;
  final app1Len = exifPayload.length + 2;
  final app1 = [0xFF, 0xE1, (app1Len >> 8) & 0xFF, app1Len & 0xFF, ...exifPayload];
  final comPayload = 'CameraSecret'.codeUnits;
  final comLen = comPayload.length + 2;
  final com = [0xFF, 0xFE, (comLen >> 8) & 0xFF, comLen & 0xFF, ...comPayload];
  final sos = [0xFF, 0xDA, 0x00, 0x04, 0x11, 0x22, 0x33, 0x44, 0xFF, 0xD9];

  return Uint8List.fromList([0xFF, 0xD8, ...app0, ...app1, ...com, ...sos]);
}

class _PhotoUploadStubRepo implements ReportRepository {
  Uint8List? uploadedBytes;
  String? uploadedFilename;

  @override
  Future<ReportCreateResult> createReport(ReportCreatePayload payload) async {
    return ReportCreateResult(
      id: 'rep-photo-1',
      clientReportId: payload.clientReportId,
      status: 'pending',
      trustScore: 0.5,
      levelCode: payload.levelCode,
      levelLabel: 'Setinggi betis',
      nearbyReportsLast2h: 1,
    );
  }

  @override
  Future<void> uploadPhoto(String reportId, Uint8List bytes,
      {String filename = 'report.jpg'}) async {
    uploadedBytes = bytes;
    uploadedFilename = filename;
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
}

void main() {
  test('ReportPhotoProcessor strips APP1 EXIF & COM segments from JPEG', () {
    final raw = _buildSyntheticJpegWithExif();
    final processed = ReportPhotoProcessor.sanitizeForUpload(raw);

    expect(processed.metadataStripped, isTrue);
    expect(processed.filename, 'report.jpg');
    expect(ReportPhotoProcessor.isJpeg(processed.bytes), isTrue);

    final text = String.fromCharCodes(processed.bytes);
    expect(text.contains('ExifGPS'), isFalse);
    expect(text.contains('CameraSecret'), isFalse);
    expect(text.contains('JFIF'), isTrue);
  });

  test('ReportPhotoProcessor rejects invalid format and >2MB files', () {
    expect(
      () => ReportPhotoProcessor.sanitizeForUpload(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<ReportPhotoValidationException>()),
    );

    final oversizedWebP = Uint8List(ReportPhotoProcessor.maxBytes + 10);
    oversizedWebP.setRange(0, 4, [0x52, 0x49, 0x46, 0x46]);
    oversizedWebP.setRange(8, 12, [0x57, 0x45, 0x42, 0x50]);
    expect(
      () => ReportPhotoProcessor.sanitizeForUpload(oversizedWebP),
      throwsA(isA<ReportPhotoValidationException>()),
    );
  });

  test('ReportController uploads client-sanitized photo bytes', () async {
    final repo = _PhotoUploadStubRepo();
    final controller = ReportController(repository: repo);

    final res = await controller.submitReport(
      lat: -6.2568,
      lng: 106.6871,
      levelCode: 2,
      trend: 'steady',
      spotType: 'street',
      photoBytes: _buildSyntheticJpegWithExif(),
    );

    expect(res, isNotNull);
    expect(repo.uploadedBytes, isNotNull);
    expect(String.fromCharCodes(repo.uploadedBytes!).contains('ExifGPS'), isFalse);
  });
}
