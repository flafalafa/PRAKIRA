import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../../core/errors/failure.dart';

enum FloodMapStateStatus {
  initial,
  loading,
  loaded,
  error,
}

class FloodMapController extends ChangeNotifier {
  final DashboardController dashboardController;

  FloodMapStateStatus _status = FloodMapStateStatus.initial;
  FloodMapStateStatus get status => _status;

  AreaModel? _selectedArea;
  AreaModel? get selectedArea => _selectedArea;

  AppFailure? _error;
  AppFailure? get error => _error;

  List<AreaModel> _mappableAreas = [];
  List<AreaModel> get mappableAreas => _mappableAreas;

  FloodMapController({
    required this.dashboardController,
  }) {
    dashboardController.addListener(_onDashboardChange);
  }

  void _onDashboardChange() {
    if (dashboardController.areas.isNotEmpty && _mappableAreas.isEmpty) {
      _filterMappableAreas(dashboardController.areas);
      _status = FloodMapStateStatus.loaded;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    dashboardController.removeListener(_onDashboardChange);
    super.dispose();
  }

  Future<void> initialize() async {
    if (_status == FloodMapStateStatus.loading) return;

    _status = FloodMapStateStatus.loading;
    _error = null;
    notifyListeners();

    try {
      // If dashboard is loading, wait for it to complete
      while (dashboardController.status == DashboardStateStatus.loading) {
        await Future.delayed(const Duration(milliseconds: 50));
      }

      // Reuse dashboard data if available, or fetch
      if (dashboardController.areas.isEmpty) {
        await dashboardController.initialize();
      }

      if (dashboardController.error != null) {
        _error = dashboardController.error;
        _status = FloodMapStateStatus.error;
      } else {
        _filterMappableAreas(dashboardController.areas);
        _status = FloodMapStateStatus.loaded;
      }
    } catch (e) {
      _error = const UnknownFailure('Failed to load map data', 'MAP_ERR');
      _status = FloodMapStateStatus.error;
    }

    notifyListeners();
  }

  void _filterMappableAreas(List<AreaModel> allAreas) {
    _mappableAreas = allAreas.where((area) {
      final loc = area.location;
      if (loc == null) return false;

      // Check bounds
      if (loc.latitude < -90 || loc.latitude > 90) return false;
      if (loc.longitude < -180 || loc.longitude > 180) return false;

      // Exclude exact 0.0, 0.0 fallback
      if (loc.latitude == 0.0 && loc.longitude == 0.0) return false;

      return true;
    }).toList();
  }

  void selectArea(AreaModel area) {
    _selectedArea = area;
    notifyListeners();
  }

  void clearSelectedArea() {
    _selectedArea = null;
    notifyListeners();
  }

  LatLng? getInitialCenter() {
    if (_mappableAreas.isEmpty) {
      // Default to Indonesia center if no valid areas
      return const LatLng(-0.789275, 113.921327);
    }

    // Average center
    double sumLat = 0;
    double sumLng = 0;
    for (var area in _mappableAreas) {
      sumLat += area.location!.latitude;
      sumLng += area.location!.longitude;
    }
    return LatLng(
      sumLat / _mappableAreas.length,
      sumLng / _mappableAreas.length,
    );
  }
}
