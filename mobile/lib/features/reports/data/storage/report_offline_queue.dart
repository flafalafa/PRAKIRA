import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/citizen_report_models.dart';

abstract class ReportQueueStorage {
  Future<String?> readRaw();
  Future<void> writeRaw(String value);
}

class SharedPrefsReportQueueStorage implements ReportQueueStorage {
  static const String _storageKey = 'prakira_offline_reports_v1';

  @override
  Future<String?> readRaw() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_storageKey);
  }

  @override
  Future<void> writeRaw(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, value);
  }
}

/// Persistent FIFO queue for citizen reports created while offline (R-17).
/// Preserves clientReportId so backend idempotency prevents duplicates on retry.
class ReportOfflineQueue {
  static const Duration defaultMaxAge = Duration(hours: 3);

  final ReportQueueStorage _storage;

  ReportOfflineQueue({ReportQueueStorage? storage})
      : _storage = storage ?? SharedPrefsReportQueueStorage();

  Future<List<ReportCreatePayload>> getAll() async {
    final raw = await _storage.readRaw();
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ReportCreatePayload.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<ReportCreatePayload> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await _storage.writeRaw(encoded);
  }

  Future<void> enqueue(ReportCreatePayload payload) async {
    final existing = await getAll();
    if (existing.any((e) => e.clientReportId == payload.clientReportId)) {
      return;
    }
    existing.add(payload);
    await _saveAll(existing);
  }

  Future<void> removeByClientReportId(String clientReportId) async {
    final existing = await getAll();
    existing.removeWhere((e) => e.clientReportId == clientReportId);
    await _saveAll(existing);
  }

  Future<int> pruneExpired({
    DateTime? now,
    Duration maxAge = defaultMaxAge,
  }) async {
    final currentTime = (now ?? DateTime.now()).toUtc();
    final existing = await getAll();
    final kept = existing
        .where((e) => currentTime.difference(e.observedAt.toUtc()) <= maxAge)
        .toList();
    final removedCount = existing.length - kept.length;
    if (removedCount > 0) {
      await _saveAll(kept);
    }
    return removedCount;
  }
}
