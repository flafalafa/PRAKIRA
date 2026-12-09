import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../../features/areas/data/models/area_model.dart';

class OsmPlaceInfo {
  final String displayName;
  final String? subdistrict;
  final String? district;
  final String? city;
  final String? state;

  const OsmPlaceInfo({
    required this.displayName,
    this.subdistrict,
    this.district,
    this.city,
    this.state,
  });
}

class UserLocationResult {
  final double latitude;
  final double longitude;
  final String locationName;
  final String? realPlaceName;
  final String? realCity;
  final String? realDistrict;
  final AreaModel? nearestArea;
  final double? distanceInKm;
  final bool isGpsEnabled;
  final bool isMocked;
  final bool isInsideJabodetabek;
  final bool isDirectPrakiraCoverage;

  const UserLocationResult({
    required this.latitude,
    required this.longitude,
    required this.locationName,
    this.realPlaceName,
    this.realCity,
    this.realDistrict,
    this.nearestArea,
    this.distanceInKm,
    required this.isGpsEnabled,
    this.isMocked = false,
    this.isInsideJabodetabek = true,
    this.isDirectPrakiraCoverage = false,
  });
}

class LocationService {
  static final LocationService instance = LocationService._();
  LocationService._();

  static const double directCoverageRadiusKm = 3.5;

  final Dio _osmDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
      headers: {
        'User-Agent': 'PRAKIRA-FloodEarlyWarning/1.4.0 (fiqihalaziz@gmail.com)',
        'Accept': 'application/json',
        'Accept-Language': 'id,en;q=0.8',
      },
    ),
  );

  UserLocationResult? _lastKnownLocation;
  UserLocationResult? get lastKnownLocation => _lastKnownLocation;

  /// Checks whether coordinates fall within Greater Jakarta (Jabodetabek) bounds.
  static bool isWithinJabodetabek(double lat, double lng) {
    return lat >= -6.85 && lat <= -5.85 && lng >= 106.35 && lng <= 107.30;
  }

  /// Reverse-geocodes coordinates using OpenStreetMap Nominatim.
  /// Returns null gracefully when offline or rate-limited.
  Future<OsmPlaceInfo?> reverseGeocodeOsm(double lat, double lng) async {
    try {
      final response = await _osmDio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': lat,
          'lon': lng,
          'zoom': 16,
          'addressdetails': 1,
        },
      );

      final data = response.data;
      if (data == null) return null;

      final address = data['address'] as Map<String, dynamic>?;
      String? pickFirst(List<String> keys) {
        if (address == null) return null;
        for (final k in keys) {
          final v = address[k]?.toString().trim();
          if (v != null && v.isNotEmpty) return v;
        }
        return null;
      }

      final subdistrict = pickFirst([
        'suburb',
        'village',
        'neighbourhood',
        'quarter',
        'hamlet',
      ]);
      final district = pickFirst([
        'city_district',
        'district',
        'subdistrict',
        'municipality',
      ]);
      final city = pickFirst([
        'city',
        'town',
        'regency',
        'county',
      ]);
      final state = pickFirst(['state']);

      final parts = <String>[];
      for (final part in [subdistrict ?? district, city]) {
        if (part != null &&
            part.isNotEmpty &&
            !parts.any((e) => e.toLowerCase() == part.toLowerCase())) {
          parts.add(part);
        }
      }

      String displayName;
      if (parts.isNotEmpty) {
        displayName = parts.join(', ');
      } else {
        final rawDisplay = data['display_name']?.toString() ?? '';
        final rawParts = rawDisplay
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .take(2)
            .toList();
        displayName = rawParts.isNotEmpty
            ? rawParts.join(', ')
            : 'Lokasi (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})';
      }

      return OsmPlaceInfo(
        displayName: displayName,
        subdistrict: subdistrict,
        district: district,
        city: city,
        state: state,
      );
    } catch (e) {
      debugPrint('⚠️ OSM reverse-geocode failed ($e). Using coordinate fallback.');
      return null;
    }
  }

  /// Requests permission and obtains the current device position.
  /// Uses ultra-fast cached position first, then balanced network/GPS with strict timeout,
  /// and resolves real place names via OpenStreetMap Nominatim.
  Future<UserLocationResult> getCurrentLocation({
    List<AreaModel> availableAreas = const [],
  }) async {
    try {
      return await _fetchLocationInternal(availableAreas).timeout(
        const Duration(seconds: 7),
        onTimeout: () {
          debugPrint('⚠️ LocationService: Hard timeout reached (7s). Using fallback.');
          return _createFallbackLocation(availableAreas, 'Waktu Deteksi Habis');
        },
      );
    } catch (e) {
      debugPrint('⚠️ LocationService: Unexpected error $e. Using fallback.');
      return _createFallbackLocation(availableAreas, 'Lokasi Default');
    }
  }

  Future<UserLocationResult> _fetchLocationInternal(
    List<AreaModel> availableAreas,
  ) async {
    bool serviceEnabled = false;
    LocationPermission permission = LocationPermission.denied;

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled().timeout(
        const Duration(seconds: 2),
        onTimeout: () => false,
      );
    } catch (e) {
      serviceEnabled = false;
    }

    if (!serviceEnabled) {
      debugPrint('⚠️ Location services are disabled. Using fallback location.');
      return _createFallbackLocation(availableAreas, 'Layanan Lokasi Mati');
    }

    try {
      permission = await Geolocator.checkPermission().timeout(
        const Duration(seconds: 2),
        onTimeout: () => LocationPermission.denied,
      );
    } catch (_) {
      permission = LocationPermission.denied;
    }

    if (permission == LocationPermission.denied) {
      try {
        permission = await Geolocator.requestPermission().timeout(
          const Duration(seconds: 3),
          onTimeout: () => LocationPermission.denied,
        );
      } catch (_) {
        permission = LocationPermission.denied;
      }
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      debugPrint('⚠️ Location permission denied by user.');
      return _createFallbackLocation(availableAreas, 'Izin Ditolak');
    }

    // Step 1: Check fast cached location first (instant on Android)
    Position? position;
    try {
      position = await Geolocator.getLastKnownPosition().timeout(
        const Duration(milliseconds: 1200),
        onTimeout: () => null,
      );
      if (position != null) {
        debugPrint('🎯 LocationService: Fast cached position found: ${position.latitude}, ${position.longitude}');
      }
    } catch (_) {}

    // Step 2: If no cached position, fetch balanced position with 2.5s strict timeout
    if (position == null) {
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium, // Uses cell/WiFi/FusedProvider, fast fix indoors
          ),
        ).timeout(
          const Duration(milliseconds: 2500),
          onTimeout: () {
            debugPrint('⚠️ LocationService: getCurrentPosition timed out.');
            throw TimeoutException('GPS timeout');
          },
        );
      } catch (e) {
        debugPrint('⚠️ LocationService: getCurrentPosition failed ($e)');
      }
    }

    if (position == null) {
      debugPrint('⚠️ Could not obtain position lock. Using fallback.');
      return _createFallbackLocation(availableAreas, 'Sinyal Lokasi Lemah');
    }

    final double lat = position.latitude;
    final double lng = position.longitude;
    final bool inJabodetabek = isWithinJabodetabek(lat, lng);

    // Find nearest registered PRAKIRA area for telemetry/prediction reference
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

    // Resolve actual human-readable place name via OpenStreetMap Nominatim
    OsmPlaceInfo? osmPlace;
    try {
      osmPlace = await reverseGeocodeOsm(lat, lng).timeout(
        const Duration(milliseconds: 2500),
        onTimeout: () => null,
      );
    } catch (_) {}

    final String coordLabel = 'Lokasi (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})';
    final String realPlaceName = osmPlace?.displayName ?? coordLabel;
    final bool isDirectCoverage =
        minDistance != null && minDistance <= directCoverageRadiusKm;

    _lastKnownLocation = UserLocationResult(
      latitude: lat,
      longitude: lng,
      locationName: realPlaceName,
      realPlaceName: realPlaceName,
      realCity: osmPlace?.city,
      realDistrict: osmPlace?.subdistrict ?? osmPlace?.district,
      nearestArea: nearest,
      distanceInKm: minDistance,
      isGpsEnabled: true,
      isInsideJabodetabek: inJabodetabek,
      isDirectPrakiraCoverage: isDirectCoverage,
    );

    return _lastKnownLocation!;
  }

  UserLocationResult _createFallbackLocation(
    List<AreaModel> availableAreas,
    String reason,
  ) {
    AreaModel? defaultArea;
    if (availableAreas.isNotEmpty) {
      defaultArea = availableAreas.firstWhere(
        (a) =>
            a.areaName.toLowerCase().contains('pondok kacang') ||
            a.areaName.toLowerCase().contains('bintaro'),
        orElse: () => availableAreas.firstWhere(
          (a) => a.status == AreaStatus.active,
          orElse: () => availableAreas.first,
        ),
      );
    }

    final double lat = defaultArea?.location?.latitude ?? -6.2452;
    final double lng = defaultArea?.location?.longitude ?? 106.6852;
    final String baseName = defaultArea?.areaName ?? 'Jakarta Pusat';
    final String name = '$baseName ($reason)';

    _lastKnownLocation = UserLocationResult(
      latitude: lat,
      longitude: lng,
      locationName: name,
      realPlaceName: baseName,
      realCity: defaultArea?.location?.city,
      realDistrict: defaultArea?.location?.district,
      nearestArea: defaultArea,
      distanceInKm: 0.0,
      isGpsEnabled: false,
      isMocked: true,
      isInsideJabodetabek: isWithinJabodetabek(lat, lng),
      isDirectPrakiraCoverage: defaultArea != null,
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
