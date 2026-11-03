import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/location_service.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../../../shared/widgets/app_error_state.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../predictions/data/models/live_conditions_model.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/dribbble_forecast_widgets.dart';
import '../widgets/area_selector_sheet.dart';
import '../widgets/monitored_areas_carousel.dart';
import '../widgets/station_detail_sheet.dart';
import '../widgets/dashboard_quick_actions.dart';
import '../../../areas/presentation/widgets/home_location_onboarding_dialog.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.selectedArea,
    this.onAreaSelected,
  });

  final AreaModel? selectedArea;
  final ValueChanged<AreaModel>? onAreaSelected;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardController _dashboardController;

  AreaModel? _selectedArea;
  LiveConditionsModel? _liveConditions;
  bool _isLoadingConditions = false;

  bool _isGpsActive = false;
  bool _isDetectingGps = false;
  bool _isHomeLocation = false;
  String? _savedHomeAreaId;

  @override
  void initState() {
    super.initState();
    _dashboardController = ServiceLocator.instance.dashboardController;
    _dashboardController.addListener(_onDashboardStateChanged);

    if (widget.selectedArea != null) {
      _selectedArea = widget.selectedArea;
    }

    // Auto load data on init
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _savedHomeAreaId = await HomeLocationOnboardingDialog.getHomeAreaId();
      if (_dashboardController.status == DashboardStateStatus.initial) {
        _dashboardController.initialize();
      } else if (_dashboardController.areas.isNotEmpty) {
        if (_selectedArea != null) {
          _selectArea(_selectedArea!);
        } else {
          await _initDefaultArea();
        }
        // First-time home location setup prompt
        if (mounted) {
          HomeLocationOnboardingDialog.checkAndPromptFirstLaunch(
            context,
            availableAreas: _dashboardController.areas,
            onAreaConfirmed: (area) => _selectArea(area),
          );
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedArea != null &&
        widget.selectedArea?.areaId != _selectedArea?.areaId) {
      _selectArea(widget.selectedArea!);
    }
  }

  @override
  void dispose() {
    _dashboardController.removeListener(_onDashboardStateChanged);
    super.dispose();
  }

  void _onDashboardStateChanged() async {
    if (_selectedArea == null && _dashboardController.areas.isNotEmpty) {
      await _initDefaultArea();
      if (mounted) {
        HomeLocationOnboardingDialog.checkAndPromptFirstLaunch(
          context,
          availableAreas: _dashboardController.areas,
          onAreaConfirmed: (area) => _selectArea(area),
        );
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initDefaultArea() async {
    _savedHomeAreaId = await HomeLocationOnboardingDialog.getHomeAreaId();

    AreaModel targetArea;
    if (_savedHomeAreaId != null && _savedHomeAreaId!.isNotEmpty) {
      targetArea = _dashboardController.areas.firstWhere(
        (a) => a.areaId == _savedHomeAreaId,
        orElse: () => _findFallbackArea(),
      );
      _isHomeLocation = (targetArea.areaId == _savedHomeAreaId);
    } else {
      targetArea = _findFallbackArea();
      _isHomeLocation = false;
    }

    _isGpsActive = false;
    await _selectArea(targetArea);
  }

  AreaModel _findFallbackArea() {
    return _dashboardController.areas.firstWhere(
      (a) =>
          a.areaName.toLowerCase().contains('pondok kacang') ||
          a.areaName.toLowerCase().contains('tangerang selatan') ||
          a.areaName.toLowerCase().contains('bintaro'),
      orElse: () => _dashboardController.areas.firstWhere(
        (a) => a.status == AreaStatus.active,
        orElse: () => _dashboardController.areas.first,
      ),
    );
  }

  Future<void> _selectArea(AreaModel area) async {
    _savedHomeAreaId ??= await HomeLocationOnboardingDialog.getHomeAreaId();
    final isHome = (_savedHomeAreaId != null &&
        _savedHomeAreaId!.isNotEmpty &&
        area.areaId == _savedHomeAreaId);

    setState(() {
      _selectedArea = area;
      _isLoadingConditions = true;
      _isHomeLocation = isHome;
    });

    widget.onAreaSelected?.call(area);

    try {
      final liveData = await ServiceLocator.instance.predictionRepository
          .getLiveConditions(area.areaId);

      if (mounted) {
        setState(() {
          _liveConditions = liveData;
          _isLoadingConditions = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingConditions = false;
        });
      }
    }
  }

  Future<void> _handleActivateGps() async {
    if (_isDetectingGps) return;

    setState(() {
      _isDetectingGps = true;
    });

    final result = await LocationService.instance.getCurrentLocation(
      availableAreas: _dashboardController.areas,
    );

    if (!mounted) return;

    setState(() {
      _isDetectingGps = false;
      _isGpsActive = result.isGpsEnabled;
    });

    if (result.nearestArea != null) {
      await _selectArea(result.nearestArea!);

      if (mounted) {
        setState(() {
          _isGpsActive = true;
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Lokasi terdeteksi: ${result.locationName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _openAreaSelector() {
    AreaSelectorSheet.show(
      context: context,
      areas: _dashboardController.areas,
      selectedAreaId: _selectedArea?.areaId ?? '',
      onAreaSelected: (area) {
        setState(() {
          _isGpsActive = false;
        });
        _selectArea(area);
      },
      onUseGps: _handleActivateGps,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Ultra-clean subtle gray/blue
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    switch (_dashboardController.status) {
      case DashboardStateStatus.initial:
      case DashboardStateStatus.loading:
        return const SafeArea(child: AppLoading());

      case DashboardStateStatus.error:
        return SafeArea(
          child: AppErrorState(
            title: 'Gagal Memuat Dasbor',
            message: _dashboardController.error?.message ??
                'Terjadi kendala saat memuat data pantauan.',
            onRetry: () => _dashboardController.initialize(),
          ),
        );

      case DashboardStateStatus.loaded:
        if (_dashboardController.areas.isEmpty) {
          return RefreshIndicator(
            onRefresh: _dashboardController.refreshDashboard,
            child: ListView(
              children: const [
                SizedBox(height: 64),
                AppEmptyState(
                  title: 'Belum Ada Wilayah Pantauan',
                  message:
                      'Wilayah pantauan sensor banjir akan muncul di sini setelah didaftarkan.',
                  icon: Icons.location_off_rounded,
                ),
              ],
            ),
          );
        }

        final activeArea = _selectedArea ?? _dashboardController.areas.first;

        return RefreshIndicator(
          color: const Color(0xFF2563EB),
          edgeOffset: MediaQuery.of(context).padding.top,
          onRefresh: () async {
            await _dashboardController.refreshDashboard();
            if (_selectedArea != null) {
              await _selectArea(_selectedArea!);
            }
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32.0),
            children: [
              // 1. Unified Dynamic Header (Greeting + Time-based Banner with rounded bottom corners + Overlapping Unified Hero Card)
              Builder(
                builder: (context) {
                  final weatherCond = _liveConditions?.weather.condition.toLowerCase() ?? '';
                  final iconType = _liveConditions?.weather.iconType.toLowerCase() ?? '';
                  final precipRate = _liveConditions?.weather.precipitationRateMmH ?? 0.0;

                  final isLiveHeavyRain = weatherCond.contains('lebat') ||
                      weatherCond.contains('deras') ||
                      weatherCond.contains('petir') ||
                      weatherCond.contains('badai') ||
                      iconType.contains('heavy') ||
                      iconType.contains('thunder') ||
                      precipRate >= 7.5;

                  final isLiveRainy = precipRate > 0 ||
                      weatherCond.contains('hujan') ||
                      weatherCond.contains('gerimis') ||
                      iconType.contains('rain') ||
                      iconType.contains('drizzle') ||
                      isLiveHeavyRain;

                  final isHeavyRain = isLiveHeavyRain;
                  final isRainy = isLiveRainy;

                  final heroCard = MockupHeroFloodCard(
                    activeAreaName: activeArea.areaName,
                    isGpsActive: _isGpsActive,
                    isHomeLocation: _isHomeLocation,
                    onChangeArea: _openAreaSelector,
                    floodLikelihood: _liveConditions?.floodLikelihood ??
                        const FloodLikelihoodData(
                          floodProbabilityPercent: 15.0,
                          warningTier: 'RENDAH',
                          statusBadge: 'STATUS: NORMAL',
                          headline: 'Kondisi Aman',
                          primaryStationName: 'Pos Pantau',
                          primaryStationWaterLevelCm: 0,
                          primaryStationTrend: 'STABIL',
                          summaryText: 'Aliran sungai terpantau normal',
                          etaText: 'Aman',
                          estimatedDepthText: '0 cm',
                          isEvacuationAlert: false,
                          contributingFactors: ['Aliran sungai terkendali'],
                          evacuationChecklist: ['Pantau cuaca berkala'],
                        ),
                    onEvacuationPressed: () {
                      if (_liveConditions != null) {
                        EvacuationInstructionSheet.show(
                          context,
                          _liveConditions!.floodLikelihood,
                        );
                      }
                    },
                    onStationDetail: () {
                      if (_liveConditions != null) {
                        StationDetailSheet.show(
                          context,
                          floodLikelihood: _liveConditions!.floodLikelihood,
                          stations: _liveConditions!.waterGateStations,
                        );
                      }
                    },
                  );

                  return DashboardHeader(
                    isRainy: isRainy,
                    isHeavyRain: isHeavyRain,
                    heroCard: heroCard,
                  );
                },
              ),

              if (_isLoadingConditions)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 4.0),
                  child: LinearProgressIndicator(
                    minHeight: 2.5,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
                  ),
                ),

              // 1.5 Quick Actions Row (Kualitas Udara, Info Gempa, Badai & Petir)
              const DashboardQuickActions(),

              const SizedBox(height: 6),

              // 2. Weather Card (Exact Mockup Match)
              if (_liveConditions != null)
                MockupWeatherCard(
                  areaName: activeArea.areaName,
                  weather: _liveConditions!.weather,
                )
              else
                MockupWeatherCard(
                  areaName: activeArea.areaName,
                  weather: const CurrentWeatherData(
                    temperature: 28.0,
                    condition: 'Berawan',
                    iconType: 'cloudy',
                    precipitationRateMmH: 0.0,
                    humidity: 75,
                    windSpeedKmh: 10.0,
                  ),
                ),

              // 4. Hourly Weather & Rain Forecast Timeline
              if (_liveConditions != null &&
                  _liveConditions!.hourlyForecasts.isNotEmpty)
                DribbbleHourlyForecastCard(
                  items: _liveConditions!.hourlyForecasts,
                ),

              // 5. Water Level Line Chart Card with Dropdown
              if (_liveConditions != null &&
                  _liveConditions!.waterGateStations.isNotEmpty)
                MockupWaterLevelChartCard(
                  stations: _liveConditions!.waterGateStations,
                ),

              // 6. Monitored Areas Carousel
              MonitoredAreasCarousel(
                areas: _dashboardController.areas,
                activeArea: activeArea,
                onAreaSelected: (area) {
                  _selectArea(area);
                },
                onViewAllPressed: _openAreaSelector,
              ),
            ],
          ),
        );
    }
  }
}
