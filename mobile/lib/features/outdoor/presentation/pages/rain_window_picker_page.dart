import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/location_service.dart';
import '../../../areas/data/models/area_model.dart';
import '../../data/models/outdoor_models.dart';
import '../controllers/outdoor_controller.dart';

enum OutdoorLocationMode { currentGps, homeArea }

class OutdoorLocationResolveResult {
  final bool granted;
  final double? lat;
  final double? lng;
  final String label;
  final String? errorMessage;

  const OutdoorLocationResolveResult({
    required this.granted,
    this.lat,
    this.lng,
    required this.label,
    this.errorMessage,
  });
}

class RainWindowResultArgs {
  final ActivityProfileItem activity;
  final int durationMin;
  final double lat;
  final double lng;
  final String locationLabel;

  const RainWindowResultArgs({
    required this.activity,
    required this.durationMin,
    required this.lat,
    required this.lng,
    required this.locationLabel,
  });
}

/// Activity, duration, and location picker for Jendela Hujan (/outdoor/rain-window — O-11).
class RainWindowPickerPage extends StatefulWidget {
  final OutdoorController? controller;
  final AreaModel? homeAreaOverride;
  final Future<OutdoorLocationResolveResult> Function()?
      onResolveCurrentLocation;
  final ValueChanged<RainWindowResultArgs>? onSubmit;

  const RainWindowPickerPage({
    super.key,
    this.controller,
    this.homeAreaOverride,
    this.onResolveCurrentLocation,
    this.onSubmit,
  });

  @override
  State<RainWindowPickerPage> createState() => _RainWindowPickerPageState();
}

class _RainWindowPickerPageState extends State<RainWindowPickerPage> {
  String _selectedActivityKey = 'run';
  int _selectedDuration = 45;
  OutdoorLocationMode _locationMode = OutdoorLocationMode.currentGps;
  bool _isResolving = false;
  String? _locationError;

  OutdoorController? _resolvedController() {
    if (widget.controller != null) return widget.controller;
    try {
      return ServiceLocator.instance.outdoorController;
    } catch (_) {
      return null;
    }
  }

  AreaModel? _resolveHomeArea() {
    if (widget.homeAreaOverride != null) return widget.homeAreaOverride;
    try {
      return ServiceLocator.instance.areaController.activeArea;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    final ctrl = _resolvedController();
    if (ctrl != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ctrl.loadActivities();
      });
    }
  }

  List<ActivityProfileItem> _getActivities() {
    final ctrl = _resolvedController();
    if (ctrl != null && ctrl.activities.isNotEmpty) {
      return ctrl.activities;
    }
    return kDefaultActivityProfiles;
  }

  ActivityProfileItem _getSelectedActivity() {
    final items = _getActivities();
    return items.firstWhere(
      (a) => a.key == _selectedActivityKey,
      orElse: () => items.first,
    );
  }

  Future<OutdoorLocationResolveResult> _defaultResolveGps() async {
    final homeArea = _resolveHomeArea();
    final areas = homeArea != null ? [homeArea] : const <AreaModel>[];
    final res =
        await LocationService.instance.getCurrentLocation(availableAreas: areas);

    if (res.locationName == 'Izin Ditolak' ||
        res.locationName == 'Layanan Lokasi Mati') {
      return OutdoorLocationResolveResult(
        granted: false,
        label: res.locationName,
        errorMessage:
            'Izin lokasi ditolak atau layanan GPS mati. Aktifkan izin lokasi di Pengaturan atau pilih Lokasi rumah.',
      );
    }

    return OutdoorLocationResolveResult(
      granted: true,
      lat: res.latitude,
      lng: res.longitude,
      label: res.realPlaceName ?? res.locationName,
    );
  }

  Future<void> _handleCheckRainWindow() async {
    if (_isResolving) return;
    setState(() {
      _isResolving = true;
      _locationError = null;
    });

    try {
      final activity = _getSelectedActivity();
      double lat;
      double lng;
      String locLabel;

      if (_locationMode == OutdoorLocationMode.currentGps) {
        final resolver = widget.onResolveCurrentLocation ?? _defaultResolveGps;
        final resolved = await resolver();
        if (!mounted) return;
        if (!resolved.granted ||
            resolved.lat == null ||
            resolved.lng == null) {
          setState(() {
            _isResolving = false;
            _locationError = resolved.errorMessage ??
                'Izin lokasi ditolak. Aktifkan izin lokasi di Pengaturan atau gunakan Lokasi rumah.';
          });
          return;
        }
        lat = resolved.lat!;
        lng = resolved.lng!;
        locLabel = resolved.label;
      } else {
        final home = _resolveHomeArea();
        if (home == null || home.location == null) {
          setState(() {
            _isResolving = false;
            _locationError =
                'Lokasi rumah belum diatur. Pilih Lokasi rumah di halaman Home atau gunakan Lokasi saya sekarang.';
          });
          return;
        }
        lat = home.location!.latitude;
        lng = home.location!.longitude;
        locLabel = 'Rumah (${home.areaName})';
      }

      if (!mounted) return;
      setState(() => _isResolving = false);

      final args = RainWindowResultArgs(
        activity: activity,
        durationMin: _selectedDuration,
        lat: lat,
        lng: lng,
        locationLabel: locLabel,
      );

      if (widget.onSubmit != null) {
        widget.onSubmit!(args);
      } else {
        Navigator.pushNamed(
          context,
          AppRouter.outdoorRainWindowResultRoute,
          arguments: args,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isResolving = false;
          _locationError = 'Gagal mendapatkan lokasi. Silakan coba lagi.';
        });
      }
    }
  }

  IconData _activityIcon(String key) {
    switch (key) {
      case 'run':
        return Icons.directions_run_rounded;
      case 'walk':
        return Icons.directions_walk_rounded;
      case 'bike':
        return Icons.directions_bike_rounded;
      case 'hike':
        return Icons.terrain_rounded;
      default:
        return Icons.park_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activities = _getActivities();
    final selected = _getSelectedActivity();
    final homeArea = _resolveHomeArea();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: const Text(
          'Jendela Hujan',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          const Text(
            '1. Pilih Aktivitas',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: activities.map((act) {
              final isSelected = act.key == selected.key;
              return ChoiceChip(
                avatar: Icon(
                  _activityIcon(act.key),
                  size: 16,
                  color: isSelected ? AppColors.blue700 : AppColors.gray600,
                ),
                label: Text(act.label),
                selected: isSelected,
                selectedColor: AppColors.blue50,
                labelStyle: TextStyle(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.blue700 : AppColors.gray800,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.blue700 : AppColors.gray300,
                ),
                onSelected: (_) {
                  setState(() {
                    _selectedActivityKey = act.key;
                    _selectedDuration = act.defaultDurationMin;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          const Text(
            '2. Durasi Aktivitas',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: selected.durationsMin.map((dur) {
              final isSelected = _selectedDuration == dur;
              return ChoiceChip(
                label: Text('$dur menit'),
                selected: isSelected,
                selectedColor: AppColors.blue50,
                labelStyle: TextStyle(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.blue700 : AppColors.gray800,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.blue700 : AppColors.gray300,
                ),
                onSelected: (_) {
                  setState(() => _selectedDuration = dur);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          const Text(
            '3. Pilih Lokasi Cek Hujan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          _buildLocationOption(
            mode: OutdoorLocationMode.currentGps,
            title: 'Lokasi saya sekarang',
            subtitle:
                'Lokasi dipakai sekali untuk membaca hujan di sekitar Anda dan tidak disimpan.',
            icon: Icons.my_location_rounded,
          ),
          const SizedBox(height: 10),
          _buildLocationOption(
            mode: OutdoorLocationMode.homeArea,
            title: 'Lokasi rumah',
            subtitle: homeArea != null
                ? 'Area tersimpan: ${homeArea.areaName}'
                : 'Memakai area rumah yang sudah dipilih di PRAKIRA',
            icon: Icons.home_rounded,
          ),
          if (_locationError != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.red50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.red300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_off_rounded,
                          color: AppColors.red700, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _locationError!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.red900,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          Geolocator.openAppSettings();
                        },
                        child: const Text('Buka Pengaturan'),
                      ),
                      if (homeArea != null)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _locationMode = OutdoorLocationMode.homeArea;
                              _locationError = null;
                            });
                          },
                          child: const Text('Pakai Lokasi Rumah'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 26),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isResolving ? null : _handleCheckRainWindow,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blue700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isResolving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Cek Jendela Hujan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationOption({
    required OutdoorLocationMode mode,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _locationMode == mode;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            _locationMode = mode;
            _locationError = null;
          });
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.blue700 : const Color(0xFFE2E8F0),
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? AppColors.blue700 : AppColors.gray600,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? AppColors.blue900 : AppColors.gray900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.gray600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.blue700 : AppColors.gray400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
