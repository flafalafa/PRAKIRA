import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/di/service_locator.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../areas/presentation/screens/area_detail_screen.dart';
import '../../data/jabodetabek_river_networks.dart';
import '../controllers/flood_map_controller.dart';
import '../widgets/area_preview_card.dart';
import '../widgets/river_detail_sheet.dart';
import '../widgets/river_map_legend_sheet.dart';
import '../../../reports/data/models/citizen_report_models.dart';
import '../../../reports/presentation/widgets/report_detail_sheet.dart';
import '../../../reports/presentation/widgets/report_water_sheet.dart';
import '../../../outdoor/presentation/widgets/radar_overlay_attribution_pill.dart';

enum RiverFilterMode { all, physicalStation, aiEngineOnly }

class FloodMapScreen extends StatefulWidget {
  final ValueChanged<AreaModel>? onAreaSelected;

  const FloodMapScreen({
    super.key,
    this.onAreaSelected,
  });

  @override
  State<FloodMapScreen> createState() => _FloodMapScreenState();
}

class _FloodMapScreenState extends State<FloodMapScreen> {
  late final FloodMapController _controller;
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<AreaModel> _filteredSuggestions = [];
  bool _showSuggestions = false;
  bool _showLegendMiniCard = true;
  bool _showRadarOverlay = true;
  RiverFilterMode _selectedRiverFilter = RiverFilterMode.all;
  RiverPath? _selectedRiver;

  @override
  void initState() {
    super.initState();
    _controller = FloodMapController(
      dashboardController: ServiceLocator.instance.dashboardController,
    );
    _controller.addListener(_onStateChange);
    ServiceLocator.instance.featureFlagService.addListener(_onStateChange);
    ServiceLocator.instance.reportController.addListener(_onStateChange);
    ServiceLocator.instance.outdoorController.addListener(_onStateChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.initialize();
      _loadCitizenReportsIfEnabled();
      _loadRadarOverlayIfEnabled();
    });
  }

  void _loadRadarOverlayIfEnabled() {
    if (ServiceLocator.instance.featureFlagService
            .isEnabled('outdoor_enabled') &&
        ServiceLocator.instance.outdoorController.rainWindow == null) {
      ServiceLocator.instance.outdoorController.loadRainWindow(
        lat: _getUserReferenceLat(),
        lng: _getUserReferenceLng(),
      );
    }
  }

  void _loadCitizenReportsIfEnabled() {
    if (ServiceLocator.instance.featureFlagService
        .isEnabled('citizen_reports_enabled')) {
      ServiceLocator.instance.reportController.loadNearby(
        lat: _getUserReferenceLat(),
        lng: _getUserReferenceLng(),
        radiusM: 5000,
      );
    }
  }

  void _onStateChange() {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    ServiceLocator.instance.featureFlagService.removeListener(_onStateChange);
    ServiceLocator.instance.reportController.removeListener(_onStateChange);
    ServiceLocator.instance.outdoorController.removeListener(_onStateChange);
    _controller.removeListener(_onStateChange);
    _controller.dispose();
    _mapController.dispose();
    super.dispose();
  }

  double _getUserReferenceLat() {
    final active = ServiceLocator.instance.areaController.activeArea?.location;
    if (active != null) return active.latitude;
    return -6.2088; // Default Jabodetabek center
  }

  double _getUserReferenceLng() {
    final active = ServiceLocator.instance.areaController.activeArea?.location;
    if (active != null) return active.longitude;
    return 106.8456; // Default Jabodetabek center
  }

  double _calculateDistanceKm(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  void _onSearchChanged(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 3) {
      setState(() {
        _showSuggestions = false;
        _filteredSuggestions = [];
      });
      return;
    }

    final refLat = _getUserReferenceLat();
    final refLng = _getUserReferenceLng();

    final matches = _controller.mappableAreas.where((area) {
      final name = area.areaName.toLowerCase();
      final district = (area.location?.district ?? '').toLowerCase();
      final city = (area.location?.city ?? '').toLowerCase();
      final subdistrict = (area.location?.subdistrict ?? '').toLowerCase();
      return name.contains(q) ||
          district.contains(q) ||
          city.contains(q) ||
          subdistrict.contains(q);
    }).toList();

    // Sort by proximity ascending
    matches.sort((a, b) {
      final distA = _calculateDistanceKm(
          refLat, refLng, a.location!.latitude, a.location!.longitude);
      final distB = _calculateDistanceKm(
          refLat, refLng, b.location!.latitude, b.location!.longitude);
      return distA.compareTo(distB);
    });

    setState(() {
      _filteredSuggestions = matches;
      _showSuggestions = true;
    });
  }

  void _selectSuggestion(AreaModel area) {
    _searchController.text = area.areaName;
    _searchFocusNode.unfocus();
    setState(() {
      _showSuggestions = false;
    });

    _controller.selectArea(area);
    if (area.location != null) {
      _mapController.move(
        LatLng(area.location!.latitude, area.location!.longitude),
        14.5,
      );
    }
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _showSuggestions = false;
      _filteredSuggestions = [];
    });
  }

  void _recenterMap() {
    final center = _controller.getInitialCenter() ??
        const LatLng(-6.2088, 106.8456);
    _mapController.move(center, 11.5);
  }

  void _focusRiver(RiverPath river) {
    setState(() {
      _selectedRiver = river;
    });
    final midPoint = river.coordinates[river.coordinates.length ~/ 2];
    _mapController.move(midPoint, 13.0);
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 1.0);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'LIVE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Tinggi Air Sungai & Pos Pantau',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_controller.status == FloodMapStateStatus.loading ||
        _controller.status == FloodMapStateStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2563EB)),
      );
    }

    if (_controller.status == FloodMapStateStatus.error) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.red500),
            const SizedBox(height: 16),
            Text(
              _controller.error?.message ?? 'Gagal memuat peta hidrologi',
              style: AppTypography.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _controller.initialize,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    final allRivers = JabodetabekRiverNetworks.getAllRivers();
    final physicalCount = allRivers.where((r) => r.hasMonitoringStation).length;
    final aiCount = allRivers.where((r) => r.isAiEngineOnly).length;

    final rivers = allRivers.where((r) {
      switch (_selectedRiverFilter) {
        case RiverFilterMode.physicalStation:
          return r.hasMonitoringStation;
        case RiverFilterMode.aiEngineOnly:
          return r.isAiEngineOnly;
        case RiverFilterMode.all:
          return true;
      }
    }).toList();

    final areas = _controller.mappableAreas;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final outdoorEnabled = ServiceLocator.instance.featureFlagService
        .isEnabled('outdoor_enabled');
    final radarSource =
        ServiceLocator.instance.outdoorController.rainWindow?.source;
    final radarTileTemplate = radarSource?.latestTileUrlTemplate;
    final showRadarLayer =
        outdoorEnabled && _showRadarOverlay && radarTileTemplate != null;

    return Stack(
      children: [
        // 1. Modern Map (CartoDB Positron / Voyager clean vector tiles)
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _controller.getInitialCenter() ??
                const LatLng(-6.2088, 106.8456), // Jabodetabek Center
            initialZoom: 11.2,
            minZoom: 9.0,
            maxZoom: 18.0,
            onPositionChanged: (_, __) {
              setState(() {});
            },
            onTap: (_, __) {
              if (_showSuggestions) {
                setState(() {
                  _showSuggestions = false;
                });
                _searchFocusNode.unfocus();
              }
              if (_controller.selectedArea != null) {
                _controller.clearSelectedArea();
              }
            },
          ),
          children: [
            // Modern Clean Calm Canvas Map (Esri World Light Gray Base - No Watermark)
            TileLayer(
              urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
              userAgentPackageName: 'id.prakira.mobile',
            ),

            // 1.05 RainViewer Radar Overlay (Feature Flagged, maxNativeZoom 7)
            if (showRadarLayer)
              Opacity(
                opacity: 0.55,
                child: TileLayer(
                  urlTemplate: radarTileTemplate,
                  maxNativeZoom: radarSource?.maxZoom ?? 7,
                  userAgentPackageName: 'id.prakira.mobile',
                ),
              ),

            // 1.1 Glowing Outer River Polylines
            PolylineLayer(
              polylines: rivers.map((r) {
                final isSelected = _selectedRiver?.id == r.id;
                return Polyline(
                  points: r.coordinates,
                  strokeWidth: r.width + (isSelected ? 8.0 : 4.0),
                  color: isSelected ? const Color(0x662563EB) : r.glowColor,
                );
              }).toList(),
            ),

            // 1.2 Core Dynamic River Polylines (ala trafik.live/river)
            PolylineLayer(
              polylines: rivers.map((r) {
                final isSelected = _selectedRiver?.id == r.id;
                return Polyline(
                  points: r.coordinates,
                  strokeWidth: r.width + (isSelected ? 2.5 : 0.0),
                  color: isSelected ? const Color(0xFF2563EB) : r.color,
                );
              }).toList(),
            ),

            // 1.3 Markers: Rivers (AI & Station Flagged) + Water Gate Stations + Citizen Reports
            MarkerLayer(
              markers: [
                ...rivers.map((r) => _buildRiverPillMarker(r)),
                ...areas.map((area) => _buildPillStationMarker(area)),
                if (ServiceLocator.instance.featureFlagService
                    .isEnabled('citizen_reports_enabled'))
                  ...ServiceLocator.instance.reportController.nearbyReports
                      .map((rep) => _buildCitizenReportMarker(rep)),
              ],
            ),
          ],
        ),

        // 2. Interactive Search & Autocomplete
        Positioned(
          top: 12,
          left: 14,
          right: 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x180F172A),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
                ),
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari pos atau wilayah (cth: bintaro, manggarai)...',
                    hintStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF2563EB),
                      size: 20,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded,
                                size: 18, color: Color(0xFF64748B)),
                            onPressed: _clearSearch,
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            margin: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${areas.length} Pos',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ),
                    border: InputBorder.none,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // 2.1 Interactive River Filter Chips (Semua / Pos Fisik / Engine AI)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(
                      label: 'Semua Aliran (${allRivers.length})',
                      isSelected: _selectedRiverFilter == RiverFilterMode.all,
                      icon: Icons.waves_rounded,
                      activeColor: const Color(0xFF0F172A),
                      onTap: () {
                        setState(() {
                          _selectedRiverFilter = RiverFilterMode.all;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Pos Fisik ($physicalCount)',
                      isSelected: _selectedRiverFilter == RiverFilterMode.physicalStation,
                      icon: Icons.sensors_rounded,
                      activeColor: const Color(0xFF0284C7),
                      onTap: () {
                        setState(() {
                          _selectedRiverFilter = RiverFilterMode.physicalStation;
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Engine AI ($aiCount)',
                      isSelected: _selectedRiverFilter == RiverFilterMode.aiEngineOnly,
                      icon: Icons.auto_awesome_rounded,
                      activeColor: const Color(0xFF6366F1),
                      onTap: () {
                        setState(() {
                          _selectedRiverFilter = RiverFilterMode.aiEngineOnly;
                        });
                      },
                    ),
                    if (outdoorEnabled) ...[
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Radar Hujan',
                        isSelected: _showRadarOverlay,
                        icon: Icons.radar_rounded,
                        activeColor: const Color(0xFF0284C7),
                        onTap: () {
                          setState(() {
                            _showRadarOverlay = !_showRadarOverlay;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // Suggestions Dropdown
        if (_showSuggestions)
          Positioned(
            top: 74,
            left: 16,
            right: 16,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 280),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x280F172A),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: _filteredSuggestions.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  itemBuilder: (context, index) {
                    final area = _filteredSuggestions[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.water_drop_rounded,
                          size: 18, color: Color(0xFF2563EB)),
                      title: Text(
                        area.areaName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        area.location?.city ?? '',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                      onTap: () => _selectSuggestion(area),
                    );
                  },
                ),
              ),
            ),
          ),

        // 3. Floating Map Controls (Right Side: Zoom + / Zoom - / Recenter)
        Positioned(
          right: 14,
          bottom: (_controller.selectedArea != null ? 240 : 80) + safeBottom,
          child: Column(
            children: [
              // Zoom In
              _buildFloatingControlButton(
                icon: Icons.add_rounded,
                tooltip: 'Perbesar Peta',
                onTap: _zoomIn,
              ),
              const SizedBox(height: 8),
              // Zoom Out
              _buildFloatingControlButton(
                icon: Icons.remove_rounded,
                tooltip: 'Perkecil Peta',
                onTap: _zoomOut,
              ),
              const SizedBox(height: 8),
              // Recenter
              _buildFloatingControlButton(
                icon: Icons.my_location_rounded,
                tooltip: 'Pusatkan Peta',
                iconColor: const Color(0xFF2563EB),
                onTap: _recenterMap,
              ),
            ],
          ),
        ),

        // 4. Floating Legend Card (Bottom-Left: Ambang Batas Siaga)
        Positioned(
          left: 14,
          bottom: (_controller.selectedArea != null ? 240 : 80) + safeBottom,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_showLegendMiniCard)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xF5FFFFFF),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x140F172A),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Status Siaga Air',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => RiverMapLegendSheet.show(context),
                            child: const Icon(Icons.info_outline_rounded,
                                size: 14, color: Color(0xFF2563EB)),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () {
                              setState(() {
                                _showLegendMiniCard = false;
                              });
                            },
                            child: const Icon(Icons.close_rounded,
                                size: 14, color: Color(0xFF94A3B8)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildMiniLegendRow(color: const Color(0xFF16A34A), label: 'Normal (Aman)'),
                      const SizedBox(height: 4),
                      _buildMiniLegendRow(color: const Color(0xFFD97706), label: 'Siaga 3 (Waspada)'),
                      const SizedBox(height: 4),
                      _buildMiniLegendRow(color: const Color(0xFFEA580C), label: 'Siaga 2 (Kritis)'),
                      const SizedBox(height: 4),
                      _buildMiniLegendRow(color: const Color(0xFFDC2626), label: 'Siaga 1 (Bahaya)'),
                    ],
                  ),
                ),

              // Button to open full detailed legend
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => RiverMapLegendSheet.show(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0C0F172A),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bar_chart_rounded, size: 15, color: Color(0xFF2563EB)),
                        SizedBox(width: 6),
                        Text(
                          'Legenda Siaga',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 5. Selected Area Preview Card
        if (_controller.selectedArea != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AreaPreviewCard(
              area: _controller.selectedArea!,
              onClose: _controller.clearSelectedArea,
              onSelectAsActive: () async {
                final selected = _controller.selectedArea!;
                await ServiceLocator.instance.areaController
                    .selectArea(selected.areaId);
                widget.onAreaSelected?.call(selected);
                if (mounted && Navigator.canPop(context)) {
                  Navigator.pop(context, selected);
                }
              },
              onViewDetails: () {
                final selected = _controller.selectedArea!;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AreaDetailScreen(area: selected),
                  ),
                );
              },
            ),
          ),

        // 6. Citizen Report Quick Action Button (Feature Flagged)
        if (_controller.selectedArea == null &&
            ServiceLocator.instance.featureFlagService
                .isEnabled('citizen_reports_enabled'))
          Positioned(
            right: 14,
            bottom: safeBottom + 18,
            child: FloatingActionButton.extended(
              heroTag: 'map_report_water_fab',
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.water_drop_rounded, size: 20),
              label: const Text(
                'Laporkan Air',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                final lat = _getUserReferenceLat();
                final lng = _getUserReferenceLng();
                final res = await ReportWaterSheet.show(
                  context,
                  latitude: lat,
                  longitude: lng,
                  locationSource: 'manual',
                  locationLabel: ServiceLocator
                          .instance.areaController.activeArea?.areaName ??
                      'Lokasi Peta Saat Ini',
                );
                if (res != null) {
                  _loadCitizenReportsIfEnabled();
                }
              },
            ),
          ),
        // 7. Radar Attribution Pill (Feature Flagged, shown when radar overlay active)
        if (showRadarLayer)
          Positioned(
            left: 14,
            bottom: safeBottom + 72,
            child: RadarOverlayAttributionPill(
              attribution: radarSource?.attribution ?? 'Weather data by RainViewer',
            ),
          ),
      ],
    );
  }

  Marker _buildCitizenReportMarker(CitizenReportItem report) {
    final isCorroborated = report.status == 'corroborated';
    final badgeColor = report.levelCode >= 3
        ? const Color(0xFFDC2626)
        : (report.levelCode == 2
            ? const Color(0xFFD97706)
            : const Color(0xFF2563EB));

    return Marker(
      point: LatLng(report.lat, report.lng),
      width: 68,
      height: 36,
      child: GestureDetector(
        onTap: () => ReportDetailSheet.show(context, report: report),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: badgeColor, width: 1.8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x220F172A),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isCorroborated ? Icons.verified_rounded : Icons.water_drop,
                size: 13,
                color: badgeColor,
              ),
              const SizedBox(width: 3),
              Text(
                'L${report.levelCode}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: badgeColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color iconColor = const Color(0xFF0F172A),
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x160F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: iconColor, size: 20),
        tooltip: tooltip,
        onPressed: onTap,
      ),
    );
  }

  Widget _buildMiniLegendRow({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
      ],
    );
  }

  /// Modern Station Pill Marker (ala trafik.live/river)
  Marker _buildPillStationMarker(AreaModel area) {
    Color statusColor;
    String statusLabel;

    switch (area.status) {
      case AreaStatus.active:
        statusColor = const Color(0xFF16A34A);
        statusLabel = 'Aman';
        break;
      case AreaStatus.inactive:
        statusColor = const Color(0xFF64748B);
        statusLabel = 'Offline';
        break;
      case AreaStatus.maintenance:
        statusColor = const Color(0xFFD97706);
        statusLabel = 'Kalibrasi';
        break;
      default:
        statusColor = const Color(0xFF16A34A);
        statusLabel = 'Aman';
    }

    final isSelected = _controller.selectedArea?.areaId == area.areaId;
    final isPilotPKP = area.areaName.toLowerCase().contains('pondok kacang') ||
        area.areaName.toLowerCase().contains('pkp');

    if (isPilotPKP) {
      statusColor = const Color(0xFF16A34A);
      statusLabel = 'Pilot PKP';
    }

    // Adaptive Marker Size: Compact dot when zoomed out, rich pill when zoomed in or selected
    double currentZoom = 11.2;
    try {
      currentZoom = _mapController.camera.zoom;
    } catch (_) {}
    final bool isZoomedIn = currentZoom >= 12.2;

    if (!isZoomedIn && !isSelected) {
      return Marker(
        point: LatLng(area.location!.latitude, area.location!.longitude),
        width: 26.0,
        height: 26.0,
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {
            if (_showSuggestions) {
              setState(() {
                _showSuggestions = false;
              });
              _searchFocusNode.unfocus();
            }
            _controller.selectArea(area);
            _mapController.move(
              LatLng(area.location!.latitude, area.location!.longitude),
              13.5,
            );
          },
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: statusColor, width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withAlpha(80),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Marker(
      point: LatLng(area.location!.latitude, area.location!.longitude),
      width: isSelected ? 170.0 : 135.0,
      height: 44.0,
      alignment: Alignment.center,
      child: GestureDetector(
        onTap: () {
          if (_showSuggestions) {
            setState(() {
              _showSuggestions = false;
            });
            _searchFocusNode.unfocus();
          }
          _controller.selectArea(area);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? const Color(0xFF2563EB) : statusColor,
              width: isSelected ? 2.0 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: (isSelected ? const Color(0xFF2563EB) : statusColor)
                    .withAlpha(76),
                blurRadius: isSelected ? 12 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pulse status dot
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF38BDF8) : statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              // Area name and status pill
              Flexible(
                child: Text(
                  area.areaName,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E293B)
                      : statusColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? const Color(0xFF38BDF8) : statusColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required IconData icon,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? activeColor : const Color(0xFFCBD5E1),
              width: 1.2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C0F172A),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: isSelected ? Colors.white : activeColor,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Marker _buildRiverPillMarker(RiverPath river) {
    final midPoint = river.coordinates[river.coordinates.length ~/ 2];
    final isAi = river.isAiEngineOnly;
    final isSelected = _selectedRiver?.id == river.id;

    final borderColor = isSelected
        ? const Color(0xFF2563EB)
        : (isAi ? const Color(0xFF6366F1) : const Color(0xFF0284C7));
    final bgColor = isSelected ? const Color(0xFF0F172A) : Colors.white;

    // Zoom level check: compact dot if far zoomed out
    double currentZoom = 11.2;
    try {
      currentZoom = _mapController.camera.zoom;
    } catch (_) {}
    final bool isZoomedIn = currentZoom >= 11.8;

    if (!isZoomedIn && !isSelected) {
      return Marker(
        point: midPoint,
        width: 24.0,
        height: 24.0,
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {
            _focusRiver(river);
            RiverDetailSheet.show(
              context,
              river: river,
              onFocusRiver: () => _focusRiver(river),
            );
          },
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 2.0),
              boxShadow: [
                BoxShadow(
                  color: borderColor.withAlpha(70),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                isAi ? Icons.auto_awesome : Icons.water,
                size: 10,
                color: borderColor,
              ),
            ),
          ),
        ),
      );
    }

    return Marker(
      point: midPoint,
      width: isSelected ? 175.0 : 145.0,
      height: 38.0,
      alignment: Alignment.center,
      child: GestureDetector(
        onTap: () {
          _focusRiver(river);
          RiverDetailSheet.show(
            context,
            river: river,
            onFocusRiver: () => _focusRiver(river),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: isSelected ? 2.0 : 1.3),
            boxShadow: [
              BoxShadow(
                color: borderColor.withAlpha(70),
                blurRadius: isSelected ? 10 : 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isAi ? Icons.auto_awesome_rounded : Icons.water_rounded,
                size: 13,
                color: isSelected
                    ? (isAi ? const Color(0xFFA5B4FC) : const Color(0xFF38BDF8))
                    : (isAi ? const Color(0xFF6366F1) : const Color(0xFF0284C7)),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  river.name,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1E293B)
                      : (isAi ? const Color(0xFFEEF2FF) : const Color(0xFFE0F2FE)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isAi ? 'AI' : 'POS',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    color: isSelected
                        ? (isAi ? const Color(0xFFA5B4FC) : const Color(0xFF38BDF8))
                        : (isAi ? const Color(0xFF4F46E5) : const Color(0xFF0369A1)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
