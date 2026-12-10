import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/citizen_report_models.dart';
import '../../data/repositories/report_repository.dart';
import '../../data/services/report_photo_processor.dart';
import '../../data/storage/report_offline_queue.dart';

class ReportController extends ChangeNotifier {
  final ReportRepository _repository;
  final ReportOfflineQueue? _offlineQueue;
  final Uuid _uuid;

  List<CitizenReportItem> _nearbyReports = [];
  List<CitizenReportItem> _myReports = [];
  AreaReportSummary? _areaSummary;

  bool _isLoadingNearby = false;
  bool _isLoadingMine = false;
  bool _isSubmitting = false;
  bool _lastSubmitQueued = false;
  int _pendingQueueCount = 0;
  String? _errorMessage;

  ReportController({
    required ReportRepository repository,
    ReportOfflineQueue? offlineQueue,
    Uuid? uuid,
  })  : _repository = repository,
        _offlineQueue = offlineQueue,
        _uuid = uuid ?? const Uuid();

  List<CitizenReportItem> get nearbyReports => List.unmodifiable(_nearbyReports);
  List<CitizenReportItem> get myReports => List.unmodifiable(_myReports);
  AreaReportSummary? get areaSummary => _areaSummary;

  bool get isLoadingNearby => _isLoadingNearby;
  bool get isLoadingMine => _isLoadingMine;
  bool get isSubmitting => _isSubmitting;
  bool get lastSubmitQueued => _lastSubmitQueued;
  int get pendingQueueCount => _pendingQueueCount;
  String? get errorMessage => _errorMessage;

  bool _shouldQueueOnError(Object error) {
    if (error is DioException && error.response != null) {
      final code = error.response!.statusCode ?? 500;
      return code >= 500 || code == 408 || code == 429;
    }
    return true;
  }

  Future<void> refreshQueueCount() async {
    final queue = _offlineQueue;
    if (queue == null) return;
    final items = await queue.getAll();
    _pendingQueueCount = items.length;
    notifyListeners();
  }

  Future<int> flushOfflineQueue({DateTime? now}) async {
    final queue = _offlineQueue;
    if (queue == null) return 0;
    await queue.pruneExpired(now: now);
    final items = await queue.getAll();
    if (items.isEmpty) {
      _pendingQueueCount = 0;
      notifyListeners();
      return 0;
    }

    int flushed = 0;
    for (final payload in items) {
      try {
        await _repository.createReport(payload);
        await queue.removeByClientReportId(payload.clientReportId);
        flushed++;
      } catch (e) {
        if (!_shouldQueueOnError(e)) {
          await queue.removeByClientReportId(payload.clientReportId);
        }
      }
    }
    final remaining = await queue.getAll();
    _pendingQueueCount = remaining.length;
    notifyListeners();
    return flushed;
  }

  Future<void> loadNearby({
    required double lat,
    required double lng,
    int radiusM = 2000,
    int sinceHours = 6,
  }) async {
    _isLoadingNearby = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await flushOfflineQueue();
      _nearbyReports = await _repository.getNearbyReports(
        lat: lat,
        lng: lng,
        radiusM: radiusM,
        sinceHours: sinceHours,
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat laporan sekitar.';
      debugPrint('⚠️ ReportController.loadNearby failed: $e');
    } finally {
      _isLoadingNearby = false;
      notifyListeners();
    }
  }

  Future<void> loadMine() async {
    _isLoadingMine = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _myReports = await _repository.getMyReports();
    } catch (e) {
      _errorMessage = 'Gagal memuat riwayat laporan Anda.';
      debugPrint('⚠️ ReportController.loadMine failed: $e');
    } finally {
      _isLoadingMine = false;
      notifyListeners();
    }
  }

  Future<void> loadAreaSummary(String areaId) async {
    try {
      _areaSummary = await _repository.getAreaSummary(areaId);
      notifyListeners();
    } catch (e) {
      debugPrint('⚠️ ReportController.loadAreaSummary failed: $e');
    }
  }

  Future<ReportCreateResult?> submitReport({
    required double lat,
    required double lng,
    double? gpsAccuracyM,
    String locationSource = 'gps',
    required int levelCode,
    required String trend,
    required String spotType,
    DateTime? observedAt,
    Uint8List? photoBytes,
    String? clientReportId,
  }) async {
    _isSubmitting = true;
    _lastSubmitQueued = false;
    _errorMessage = null;
    notifyListeners();

    final payload = ReportCreatePayload(
      clientReportId: clientReportId ?? _uuid.v4(),
      lat: lat,
      lng: lng,
      gpsAccuracyM: gpsAccuracyM,
      locationSource: locationSource,
      levelCode: levelCode,
      trend: trend,
      spotType: spotType,
      observedAt: (observedAt ?? DateTime.now()).toUtc(),
    );

    try {
      ProcessedReportPhoto? cleanPhoto;
      if (photoBytes != null && photoBytes.isNotEmpty) {
        cleanPhoto = ReportPhotoProcessor.sanitizeForUpload(photoBytes);
      }

      final result = await _repository.createReport(payload);

      if (cleanPhoto != null) {
        await _repository.uploadPhoto(
          result.id,
          cleanPhoto.bytes,
          filename: cleanPhoto.filename,
        );
      }
      return result;
    } on ReportPhotoValidationException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (e) {
      final queue = _offlineQueue;
      if (queue != null && _shouldQueueOnError(e)) {
        await queue.enqueue(payload);
        _lastSubmitQueued = true;
        _pendingQueueCount = (await queue.getAll()).length;
        _errorMessage = null;
        debugPrint('📦 Report queued offline: ${payload.clientReportId}');
        return null;
      }
      _errorMessage = 'Gagal mengirim laporan. Silakan coba lagi.';
      debugPrint('⚠️ ReportController.submitReport failed: $e');
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<ReportConfirmResult?> confirmReport(
      String reportId, String kind) async {
    try {
      final res = await _repository.confirmReport(reportId, kind);
      _nearbyReports = _nearbyReports.map((item) {
        if (item.id != reportId) return item;
        return CitizenReportItem(
          id: item.id,
          clientReportId: item.clientReportId,
          lat: item.lat,
          lng: item.lng,
          distanceM: item.distanceM,
          levelCode: item.levelCode,
          levelLabel: item.levelLabel,
          trend: item.trend,
          spotType: item.spotType,
          observedAt: item.observedAt,
          status: res.status,
          trustScore: item.trustScore,
          confirmations: res.confirmations,
          isMine: item.isMine,
          hasPhoto: item.hasPhoto,
        );
      }).toList();
      notifyListeners();
      return res;
    } catch (e) {
      _errorMessage = 'Gagal mengirim konfirmasi.';
      notifyListeners();
      return null;
    }
  }

  Future<bool> flagReport(String reportId, String reason) async {
    try {
      await _repository.flagReport(reportId, reason);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal melaporkan konten.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteReport(String reportId) async {
    try {
      await _repository.deleteReport(reportId);
      _myReports = _myReports.where((r) => r.id != reportId).toList();
      _nearbyReports = _nearbyReports.where((r) => r.id != reportId).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus laporan.';
      notifyListeners();
      return false;
    }
  }
}
