import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../../features/areas/data/models/area_model.dart';

class UserLocationResult {
  final double latitude;
  final double longitude;
  final String locationName;
  final AreaModel? nearestArea;
  final double? distanceInKm;
  final bool isGpsEnabled;
  final bool isMocked;

  const UserLocationResult({
    required this.latitude,
    required this.longitude,
    required this.locationName,
    this.nearestArea,
    this.distanceInKm,
    required this.isGpsEnabled,
    this.isMocked = false,
  });
}

class LocationService {
  static final LocationService instance = LocationService._();
  LocationService._();

  UserLocationResult? _lastKnownLocation;
  UserLocationResult? get lastKnownLocation => _lastKnownLocation;

  /// Requests permission and obtains the current device position.
  /// Falls back smoothly to default monitored area coordinates if permission is denied.
  Future<UserLocationResult> getCurrentLocation({
    List<AreaModel> availableAreas = const [],
  }) async {
    bool serviceEnabled = false;
    LocationPermission permission = LocationPermission.denied;

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('⚠️ Location services are disabled. Using fallback location.');
        return _createFallbackLocation(availableAreas, 'Layanan Lokasi Mati (Gunakan Default)');
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('⚠️ Location permission denied by user.');
          return _createFallbackLocation(availableAreas, 'Izin Ditolak (Lokasi Default)');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('⚠️ Location permission permanently denied.');
        return _createFallbackLocation(availableAreas, 'Izin Ditolak Permanen');
      }

      // Fetch fresh position first for accurate real-time GPS
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 6),
          ),
        );
      } catch (_) {
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {}
      }

      if (position == null) {
        debugPrint('⚠️ Could not obtain position lock. Using fallback.');
        return _createFallbackLocation(availableAreas, 'Sinyal GPS Lemah');
      }

      final double lat = position.latitude;
      final double lng = position.longitude;

      // Find nearest monitored area
      AreaModel? nearest;
      double? minDistance;

      for (final area in availableAreas) {
        if (area.location != null) {
          final dist = calculateDistanceInKm(
            lat,
            lng,
            area.location!.latitude,
            area.location!.longitude,
          );
          if (minDistance == null || dist < minDistance) {
            minDistance = dist;
            nearest = area;
          }
        }
      }

      String locName = 'Lokasi Terdeteksi (${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)})';
      if (nearest != null && minDistance != null) {
        locName = '${nearest.areaName} (${minDistance.toStringAsFixed(1)} km dari Anda)';
      }

      _lastKnownLocation = UserLocationResult(
        latitude: lat,
        longitude: lng,
        locationName: locName,
        nearestArea: nearest,
        distanceInKm: minDistance,
        isGpsEnabled: true,
      );

      return _lastKnownLocation!;
    } catch (e) {
      debugPrint('⚠️ Error fetching location: $e. Falling back to default.');
      return _createFallbackLocation(availableAreas, 'GPS Tidak Tersedia');
    }
  }

  UserLocationResult _createFallbackLocation(
    List<AreaModel> availableAreas,
    String reason,
  ) {
    AreaModel? defaultArea;
    if (availableAreas.isNotEmpty) {
      defaultArea = availableAreas.firstWhere(
        (a) => a.areaName.toLowerCase().contains('bintaro'),
        orElse: () => availableAreas.firstWhere(
          (a) => a.status == AreaStatus.active,
          orElse: () => availableAreas.first,
        ),
      );
    }

    final double lat = defaultArea?.location?.latitude ?? -6.1944;
    final double lng = defaultArea?.location?.longitude ?? 106.8229;
    final String name = defaultArea != null
        ? '${defaultArea.areaName} ($reason)'
        : 'Jakarta Pusat ($reason)';

    _lastKnownLocation = UserLocationResult(
      latitude: lat,
      longitude: lng,
      locationName: name,
      nearestArea: defaultArea,
      distanceInKm: 0.0,
      isGpsEnabled: false,
      isMocked: true,
    );

    return _lastKnownLocation!;
  }

  /// Calculates distance in km between two GPS coordinates using Haversine formula.
  static double calculateDistanceInKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double p = 0.017453292519943295; // Math.PI / 180
    final double a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
  }
}
