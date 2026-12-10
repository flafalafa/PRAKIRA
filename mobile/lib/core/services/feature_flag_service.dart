import 'package:flutter/foundation.dart';
import '../network/api_client.dart';

/// Reads and caches backend feature flags (`/config/flags`).
/// All new features default to `false` until explicitly enabled on the server.
class FeatureFlagService extends ChangeNotifier {
  final ApiClient _apiClient;
  Map<String, bool> _flags = {};
  bool _loaded = false;
  DateTime? _lastFetchedAt;

  FeatureFlagService({required ApiClient apiClient}) : _apiClient = apiClient;

  bool get isLoaded => _loaded;
  Map<String, bool> get flags => Map.unmodifiable(_flags);

  bool isEnabled(String key) => _flags[key] ?? false;

  Future<void> refreshFlags({String? areaId, bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _loaded &&
        _lastFetchedAt != null &&
        now.difference(_lastFetchedAt!).inSeconds < 60) {
      return;
    }

    try {
      final response = await _apiClient.get(
        '/config/flags',
        queryParameters: areaId != null ? {'area_id': areaId} : null,
      );
      final data = response.data;
      if (data is Map<String, dynamic> && data['flags'] is Map) {
        final rawFlags = data['flags'] as Map;
        final next = <String, bool>{};
        for (final entry in rawFlags.entries) {
          next[entry.key.toString()] = entry.value == true;
        }
        _flags = next;
        _loaded = true;
        _lastFetchedAt = now;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('⚠️ FeatureFlagService.refreshFlags failed: $e');
    }
  }

  void setFlagsForTesting(Map<String, bool> flags) {
    _flags = Map<String, bool>.from(flags);
    _loaded = true;
    notifyListeners();
  }
}
