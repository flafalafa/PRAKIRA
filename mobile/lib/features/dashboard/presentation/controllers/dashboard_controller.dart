import 'package:flutter/foundation.dart';
import '../../../../core/errors/failure.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../areas/data/repositories/area_repository.dart';

enum DashboardStateStatus {
  initial,
  loading,
  loaded,
  error,
}

class DashboardController extends ChangeNotifier {
  final AreaRepository areaRepository;

  DashboardStateStatus _status = DashboardStateStatus.initial;
  DashboardStateStatus get status => _status;

  List<AreaModel> _areas = [];
  List<AreaModel> get areas => _areas;

  AppFailure? _error;
  AppFailure? get error => _error;

  bool _isRefreshing = false;
  bool get isRefreshing => _isRefreshing;

  int get totalAreas => _areas.length;
  int get activeAreas =>
      _areas.where((a) => a.status.name.toLowerCase() == 'active').length;

  DashboardController({
    required this.areaRepository,
  });

  Future<void> initialize() async {
    if (_status == DashboardStateStatus.loading) return;

    _status = DashboardStateStatus.loading;
    _error = null;
    notifyListeners();

    await _fetchData();
  }

  Future<void> refreshDashboard() async {
    if (_isRefreshing) return;

    _isRefreshing = true;
    notifyListeners();

    await _fetchData();

    _isRefreshing = false;
    notifyListeners();
  }

  Future<void> _fetchData() async {
    try {
      final response = await areaRepository.getAreas(page: 1, pageSize: 100);
      _areas = response.data;
      _status = DashboardStateStatus.loaded;
    } on AppFailure catch (e) {
      _error = e;
      _status = DashboardStateStatus.error;
    } catch (e) {
      _error = const UnknownFailure(
          'An unexpected error occurred while loading the dashboard',
          'UNKNOWN_ERROR');
      _status = DashboardStateStatus.error;
    } finally {
      if (!_isRefreshing) {
        notifyListeners();
      }
    }
  }

  void clearDashboard() {
    _areas = [];
    _status = DashboardStateStatus.initial;
    _error = null;
    notifyListeners();
  }
}
