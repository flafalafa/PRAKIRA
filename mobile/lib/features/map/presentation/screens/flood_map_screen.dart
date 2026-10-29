import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/di/service_locator.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../areas/presentation/screens/area_detail_screen.dart';
import '../controllers/flood_map_controller.dart';
import '../widgets/area_preview_card.dart';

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

  @override
  void initState() {
    super.initState();
    _controller = FloodMapController(
      dashboardController: ServiceLocator.instance.dashboardController,
    );
    _controller.addListener(_onStateChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.initialize();
    });
  }

  void _onStateChange() {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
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

    // Sort by proximity ascending (lokasi terdekat dengan user)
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Peta Pantauan Banjir Jabodetabek',
          style: AppTypography.headline.copyWith(fontSize: 18),
        ),
        backgroundColor: AppColors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.gray900),
      ),
      body: _buildBody(),
      floatingActionButton: _controller.status == FloodMapStateStatus.loaded
          ? Padding(
              padding: EdgeInsets.only(
                  bottom: _controller.selectedArea != null ? 190.0 : 0.0),
              child: FloatingActionButton(
                backgroundColor: AppColors.blue500,
                onPressed: _recenterMap,
                child: const Icon(Icons.my_location, color: AppColors.white),
              ),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_controller.status == FloodMapStateStatus.loading ||
        _controller.status == FloodMapStateStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.blue500),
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
              _controller.error?.message ?? 'Failed to load map data',
              style: AppTypography.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _controller.initialize,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_controller.mappableAreas.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.map_outlined,
                  size: 64, color: AppColors.gray400),
              const SizedBox(height: 16),
              Text(
                'Map locations are not available yet.',
                style: AppTypography.headline.copyWith(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Area monitoring data is available, but geographic coordinates have not been configured for the monitored areas.',
                style: AppTypography.body.copyWith(color: AppColors.gray500),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final refLat = _getUserReferenceLat();
    final refLng = _getUserReferenceLng();

    return Stack(
      children: [
        // The Map
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _controller.getInitialCenter() ??
                const LatLng(-6.2088, 106.8456), // Jabodetabek Center
            initialZoom: 11.0,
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
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'id.prakira.mobile',
            ),
            MarkerLayer(
              markers: _controller.mappableAreas.map((area) {
                return _buildMarker(area);
              }).toList(),
            ),
          ],
        ),

        // Interactive 3-Letter Autocomplete Search Bar
        Positioned(
          top: 14,
          left: 16,
          right: 16,
          child: Container(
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
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                hintText: 'Cari lokasi (cth: cil, ciledug)...',
                hintStyle: const TextStyle(
                  fontSize: 13,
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
                          '${_controller.mappableAreas.length} Area',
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
        ),

        // Suggestions Dropdown (Sorted by Proximity)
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Suggestions Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      color: const Color(0xFFF8FAFC),
                      child: Row(
                        children: [
                          const Icon(Icons.near_me_rounded,
                              size: 14, color: Color(0xFF2563EB)),
                          const SizedBox(width: 6),
                          Text(
                            _filteredSuggestions.isNotEmpty
                                ? 'Lokasi Terdekat (${_filteredSuggestions.length} ditemukan)'
                                : 'Tidak ada hasil untuk "${_searchController.text}"',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),

                    // Suggestions List
                    if (_filteredSuggestions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'Coba ketik nama kelurahan, kecamatan, atau kota lain di Jabodetabek.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemCount: _filteredSuggestions.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          itemBuilder: (context, index) {
                            final area = _filteredSuggestions[index];
                            final distKm = area.location != null
                                ? _calculateDistanceKm(
                                    refLat,
                                    refLng,
                                    area.location!.latitude,
                                    area.location!.longitude,
                                  )
                                : 0.0;

                            return ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              leading: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEFF6FF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.location_on,
                                  size: 16,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                              title: Text(
                                area.areaName,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              subtitle: Text(
                                '${area.location?.district ?? area.location?.subdistrict ?? 'Wilayah'} • ${area.location?.city ?? 'Jabodetabek'}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${distKm.toStringAsFixed(1)} km',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                              onTap: () => _selectSuggestion(area),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

        // Selected Area Bottom Card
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
      ],
    );
  }

  Marker _buildMarker(AreaModel area) {
    Color markerColor;
    switch (area.status) {
      case AreaStatus.active:
        markerColor = AppColors.green500;
        break;
      case AreaStatus.inactive:
        markerColor = AppColors.gray500;
        break;
      case AreaStatus.maintenance:
        markerColor = AppColors.orange500;
        break;
      default:
        markerColor = AppColors.gray500;
    }

    final isSelected = _controller.selectedArea?.areaId == area.areaId;
    final size = isSelected ? 48.0 : 36.0;

    return Marker(
      point: LatLng(area.location!.latitude, area.location!.longitude),
      width: size,
      height: size,
      alignment: Alignment.topCenter,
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: markerColor,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.water_drop,
                color: AppColors.white,
                size: isSelected ? 24.0 : 16.0,
              ),
            ),
            // Map pin tail
            Container(
              width: 2,
              height: 6,
              color: markerColor,
            ),
          ],
        ),
      ),
    );
  }
}
