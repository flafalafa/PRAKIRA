import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/location_service.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../../../shared/widgets/app_error_state.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../notifications/domain/services/push_notification_service.dart';
import '../../../predictions/data/models/live_conditions_model.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/dribbble_forecast_widgets.dart';
import '../widgets/area_selector_sheet.dart';
import '../widgets/monitored_areas_carousel.dart';
import '../widgets/station_detail_sheet.dart';
import '../widgets/dashboard_quick_actions.dart';
import '../../../areas/presentation/widgets/home_location_onboarding_dialog.dart';
import '../../../reports/presentation/widgets/area_report_summary_card.dart';
import '../../../reports/presentation/widgets/report_water_sheet.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.selectedArea,
    this.onAreaSelected,
  });

  final AreaModel? selectedArea;
  final ValueChanged<AreaModel>? onAreaSelected;

  static bool isHeavyRainCondition(
    String condition,
    String iconType,
    double precipRateMmH,
  ) {
    final cond = condition.toLowerCase();
    final icon = iconType.toLowerCase();
    if (precipRateMmH >= 7.5) return true;
    if (icon.contains('thunder') ||
        cond.contains('petir') ||
        cond.contains('badai')) {
      return true;
    }
    return precipRateMmH >= 0.5 &&
        (cond.contains('lebat') ||
            cond.contains('deras') ||
            icon.contains('heavy'));
  }

  static bool isSignificantRainCondition(
    String condition,
    String iconType,
    double precipRateMmH,
  ) {
    final cond = condition.toLowerCase();
    final icon = iconType.toLowerCase();
    if (isHeavyRainCondition(cond, icon, precipRateMmH)) return true;
    if (precipRateMmH >= 0.5) return true;
    return precipRateMmH >= 0.2 &&
        (cond.contains('hujan') || icon.contains('rain'));
  }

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
  String? _realLocationName;
  double? _referenceDistanceKm;
  bool _isDirectPrakiraCoverage = true;
  NotificationPermissionState _notifState = NotificationPermissionState.unknown;

  List<AreaModel> get _mergedJabodetabekAreas {
    final map = <String, AreaModel>{};
    for (final a in _dashboardController.areas) {
      map[a.areaId] = a;
    }
    for (final a in AreaSelectorSheet.defaultJabodetabekAreas) {
      map.putIfAbsent(a.areaId, () => a);
    }
    return map.values.toList();
  }

  @override
  void initState() {
    super.initState();
    _dashboardController = ServiceLocator.instance.dashboardController;
    _dashboardController.addListener(_onDashboardStateChanged);
    _notifState = ServiceLocator.instance.pushNotificationService.permissionState;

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
        // 2-layer confirmation: Notification + Current Jabodetabek Location
        if (mounted) {
          _triggerTwoLayerOnboarding();
        }
      }
    });
  }

  void _triggerTwoLayerOnboarding() {
    HomeLocationOnboardingDialog.checkAndPromptFirstLaunch(
      context,
      availableAreas: _mergedJabodetabekAreas,
      onAreaConfirmed: (area) => _selectArea(area),
      onRealLocationConfirmed: (selection) {
        if (!mounted) return;
        setState(() {
          _isGpsActive = true;
          _realLocationName = selection.realPlaceName;
          _isDirectPrakiraCoverage = selection.isDirectCoverage;
          _referenceDistanceKm = selection.distanceKm;
        });
      },
      onNotificationUpdated: () {
        if (!mounted) return;
        setState(() {
          _notifState =
              ServiceLocator.instance.pushNotificationService.permissionState;
        });
      },
      onOpenManualSelector: _openAreaSelector,
    );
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
        _triggerTwoLayerOnboarding();
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initDefaultArea() async {
    _savedHomeAreaId = await HomeLocationOnboardingDialog.getHomeAreaId();
    final savedReal = await HomeLocationOnboardingDialog.getSavedRealLocation();
    final areasPool = _mergedJabodetabekAreas;

    AreaModel targetArea;
    if (savedReal != null && savedReal.isActive) {
      targetArea = areasPool.firstWhere(
        (a) => a.areaId == savedReal.referenceAreaId,
        orElse: () => _findFallbackArea(),
      );
      _isGpsActive = true;
      _realLocationName = savedReal.realPlaceName;
      _isDirectPrakiraCoverage = savedReal.isDirectCoverage;
      _referenceDistanceKm = savedReal.distanceKm;
      _isHomeLocation = true;
    } else if (_savedHomeAreaId != null && _savedHomeAreaId!.isNotEmpty) {
      targetArea = areasPool.firstWhere(
        (a) => a.areaId == _savedHomeAreaId,
        orElse: () => _findFallbackArea(),
      );
      _isHomeLocation = (targetArea.areaId == _savedHomeAreaId);
      _isGpsActive = false;
    } else {
      targetArea = _findFallbackArea();
      _isHomeLocation = false;
      _isGpsActive = false;
    }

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
    ServiceLocator.instance.featureFlagService.refreshFlags(areaId: area.areaId);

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
      availableAreas: _mergedJabodetabekAreas,
    );

    if (!mounted) return;

    final realName = result.realPlaceName ?? result.locationName;

    setState(() {
      _isDetectingGps = false;
      _isGpsActive = result.isGpsEnabled;
      _realLocationName = realName;
      _isDirectPrakiraCoverage = result.isDirectPrakiraCoverage;
      _referenceDistanceKm = result.distanceInKm;
    });

    if (result.nearestArea != null) {
      final refArea = result.nearestArea!;
      await HomeLocationOnboardingDialog.saveRealLocation(
        realPlaceName: realName,
        referenceAreaId: refArea.areaId,
        isDirectCoverage: result.isDirectPrakiraCoverage,
        distanceKm: result.distanceInKm,
      );
      await _selectArea(refArea);

      if (mounted) {
        setState(() {
          _isGpsActive = true;
        });
      }

      if (!mounted) return;

      final suffix = result.isDirectPrakiraCoverage
          ? ' (Data PRAKIRA aktif)'
          : ' • Ref: ${refArea.areaName}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Lokasi saat ini: $realName$suffix',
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
      currentRealLocationName: _realLocationName,
      isGpsActive: _isGpsActive,
      onAreaSelected: (area) async {
        await HomeLocationOnboardingDialog.clearRealLocationMode();
        if (!mounted) return;
        setState(() {
          _isGpsActive = false;
        });
        _selectArea(area);
      },
      onUseGps: _handleActivateGps,
    );
  }

  Future<void> _handleConfirmNotificationFromBanner() async {
    await HomeLocationOnboardingDialog.showNotificationConsentDialog(
      context,
      onCompleted: () {
        if (!mounted) return;
        setState(() {
          _notifState =
              ServiceLocator.instance.pushNotificationService.permissionState;
        });
      },
    );
  }

  Widget _buildConsentStatusStrip() {
    final bool notifGranted = _notifState == NotificationPermissionState.granted;
    final bool locReady = _isGpsActive;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _handleConfirmNotificationFromBanner,
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    Icon(
                      notifGranted
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined,
                      size: 16,
                      color: notifGranted
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFD97706),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        notifGranted ? 'Notifikasi Aktif' : 'Aktifkan Notif',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: notifGranted
                              ? const Color(0xFF15803D)
                              : const Color(0xFFB45309),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 1,
              height: 18,
              color: const Color(0xFFE2E8F0),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: _handleActivateGps,
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    Icon(
                      locReady
                          ? Icons.my_location_rounded
                          : Icons.location_searching_rounded,
                      size: 16,
                      color: locReady
                          ? const Color(0xFF2563EB)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _isDetectingGps
                            ? 'Mendeteksi...'
                            : (locReady ? 'Lokasi Real Aktif' : 'Aktifkan Lokasi'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: locReady
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF475569),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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
                  final weatherCond = _liveConditions?.weather.condition ?? '';
                  final iconType = _liveConditions?.weather.iconType ?? '';
                  final precipRate = _liveConditions?.weather.precipitationRateMmH ?? 0.0;

                  final isHeavyRain = DashboardScreen.isHeavyRainCondition(
                    weatherCond,
                    iconType,
                    precipRate,
                  );
                  final isRainy = DashboardScreen.isSignificantRainCondition(
                    weatherCond,
                    iconType,
                    precipRate,
                  );

                  final heroCard = MockupHeroFloodCard(
                    activeAreaName: activeArea.areaName,
                    realLocationName: _realLocationName,
                    referenceAreaName: activeArea.areaName,
                    referenceDistanceKm: _referenceDistanceKm,
                    isDirectPrakiraCoverage: _isDirectPrakiraCoverage,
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
                  padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                  child: LinearProgressIndicator(
                    minHeight: 2.5,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
                  ),
                ),

              // 1.2 Notification & Current Location Confirmation Status Strip
              _buildConsentStatusStrip(),

              // 1.3 Citizen Water Report Quick Action (Feature Flagged)
              _buildCitizenReportBanner(activeArea),

              // 1.5 Quick Actions Row (Kualitas Udara, Info Gempa, Badai & Petir)
              const DashboardQuickActions(),

              // 2. Weather Card (Exact Mockup Match)
              if (_liveConditions != null)
                MockupWeatherCard(
                  areaName: (_isGpsActive && _realLocationName != null)
                      ? _realLocationName!
                      : activeArea.areaName,
                  weather: _liveConditions!.weather,
                )
              else
                MockupWeatherCard(
                  areaName: (_isGpsActive && _realLocationName != null)
                      ? _realLocationName!
                      : activeArea.areaName,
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
                onAreaSelected: (area) async {
                  await HomeLocationOnboardingDialog.clearRealLocationMode();
                  if (!mounted) return;
                  setState(() {
                    _isGpsActive = false;
                  });
                  _selectArea(area);
                },
                onViewAllPressed: _openAreaSelector,
              ),
            ],
          ),
        );
    }
  }

  Widget _buildCitizenReportBanner(AreaModel activeArea) {
    final flagService = ServiceLocator.instance.featureFlagService;
    return ListenableBuilder(
      listenable: flagService,
      builder: (context, _) {
        if (!flagService.isEnabled('citizen_reports_enabled')) {
          return const SizedBox.shrink();
        }

        final overlay = _liveConditions?.floodLikelihood.citizenReportOverlay;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 6.0, 20.0, 6.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (overlay != null && overlay.corroboratedCount > 0) ...[
                AreaReportSummaryCard(
                  corroboratedCount: overlay.corroboratedCount,
                  maxLevelCode: overlay.maxLevelCode,
                  maxLevelLabel: overlay.maxLevelLabel,
                  tierAdjusted: overlay.tierAdjusted,
                  note: overlay.note,
                ),
                const SizedBox(height: 8),
              ],
              Material(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _openQuickReportSheet(activeArea),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Laporkan Air Sekarang',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E3A8A),
                                ),
                              ),
                              SizedBox(height: 1),
                              Text(
                                'Bantu warga sekitar pantau tinggi genangan (<20 dtk)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF3B82F6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF2563EB),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openQuickReportSheet(AreaModel activeArea) async {
    final lastLoc = LocationService.instance.lastKnownLocation;
    final useGps = _isGpsActive && lastLoc != null;
    final lat = useGps
        ? lastLoc.latitude
        : (activeArea.location?.latitude ??
            _liveConditions?.latitude ??
            -6.2088);
    final lng = useGps
        ? lastLoc.longitude
        : (activeArea.location?.longitude ??
            _liveConditions?.longitude ??
            106.8456);
    final label = useGps
        ? (_realLocationName ?? lastLoc.locationName)
        : activeArea.areaName;

    final result = await ReportWaterSheet.show(
      context,
      latitude: lat,
      longitude: lng,
      locationSource: useGps ? 'gps' : 'manual',
      locationLabel: label,
    );

    if (mounted) {
      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Laporan "${result.levelLabel}" terkirim. '
              '${result.nearbyReportsLast2h} laporan tercatat di sekitar dalam 2 jam terakhir.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (ServiceLocator.instance.reportController.lastSubmitQueued) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Laporan disimpan di antrean offline dan akan dikirim otomatis saat online.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
