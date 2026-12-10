import 'dart:math';
import 'package:flutter/material.dart';
import '../../../predictions/data/models/live_conditions_model.dart';

// ============================================================================
// 1. LOCATION BAR — Area selector only (GPS is inside the bottom sheet)
// ============================================================================
class DribbbleLocationBar extends StatelessWidget {
  final String activeAreaName;
  final bool isGpsActive;
  final bool isHomeLocation;
  final VoidCallback onChangeArea;

  const DribbbleLocationBar({
    super.key,
    required this.activeAreaName,
    this.isGpsActive = false,
    this.isHomeLocation = false,
    required this.onChangeArea,
  });

  @override
  Widget build(BuildContext context) {
    Color iconBg;
    Color iconColor;
    IconData iconData;
    String modeLabel;
    Color labelColor;
    String badgeText;

    if (isGpsActive) {
      iconBg = const Color(0xFFF0FDF4);
      iconColor = const Color(0xFF16A34A);
      iconData = Icons.my_location_rounded;
      modeLabel = 'LOKASI GPS (TERKUNCI)';
      labelColor = const Color(0xFF16A34A);
      badgeText = 'Akurat';
    } else if (isHomeLocation) {
      iconBg = const Color(0xFFEFF6FF);
      iconColor = const Color(0xFF2563EB);
      iconData = Icons.home_rounded;
      modeLabel = 'LOKASI RUMAH SAYA';
      labelColor = const Color(0xFF2563EB);
      badgeText = 'Rumah';
    } else {
      iconBg = const Color(0xFFFEF3C7);
      iconColor = const Color(0xFFD97706);
      iconData = Icons.visibility_rounded;
      modeLabel = 'MEMANTAU WILAYAH';
      labelColor = const Color(0xFFB45309);
      badgeText = 'Mode Pantau';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: InkWell(
        onTap: onChangeArea,
        borderRadius: BorderRadius.circular(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                iconData,
                color: iconColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        modeLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: labelColor,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: labelColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          activeAreaName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 24,
                        color: Color(0xFF0F172A),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 2. HIGHLIGHT HERO FLOOD WARNING CARD — UNIFIED WITH LOCATION BAR (MASTER HOME)
// ============================================================================
class MockupHeroFloodCard extends StatelessWidget {
  final FloodLikelihoodData floodLikelihood;
  final VoidCallback onEvacuationPressed;
  final VoidCallback? onStationDetail;
  final String? activeAreaName;
  final String? realLocationName;
  final String? referenceAreaName;
  final double? referenceDistanceKm;
  final bool isDirectPrakiraCoverage;
  final bool isGpsActive;
  final bool isHomeLocation;
  final VoidCallback? onChangeArea;

  const MockupHeroFloodCard({
    super.key,
    required this.floodLikelihood,
    required this.onEvacuationPressed,
    this.onStationDetail,
    this.activeAreaName,
    this.realLocationName,
    this.referenceAreaName,
    this.referenceDistanceKm,
    this.isDirectPrakiraCoverage = true,
    this.isGpsActive = false,
    this.isHomeLocation = false,
    this.onChangeArea,
  });

  @override
  Widget build(BuildContext context) {
    final tier = floodLikelihood.warningTier.toUpperCase();

    Color accentColor;
    Color gradientEndColor;
    String riskTitle;

    if (tier == 'BAHAYA') {
      accentColor = const Color(0xFFDC2626);
      gradientEndColor = const Color(0xFFB91C1C);
      riskTitle = 'Risiko Banjir Tinggi';
    } else if (tier == 'WASPADA') {
      accentColor = const Color(0xFFEA580C);
      gradientEndColor = const Color(0xFFC2410C);
      riskTitle = 'Risiko Banjir Sedang';
    } else {
      // Solid Vibrant Emerald Green matching master home
      accentColor = const Color(0xFF16A34A);
      gradientEndColor = const Color(0xFF15803D);
      riskTitle = 'Risiko Banjir Rendah';
    }

    String predictionText;
    if (floodLikelihood.isFloodWithin1h) {
      predictionText = 'Bahaya dalam 1 jam ke depan';
    } else if (tier == 'WASPADA') {
      predictionText = 'Waspada dalam 1 jam ke depan';
    } else {
      predictionText = 'Aman dalam 1 jam ke depan';
    }

    final probability = floodLikelihood.floodProbabilityPercent.clamp(0.0, 100.0);

    Color locIconBg;
    Color locIconColor;
    IconData locIconData;
    String locModeLabel;
    Color locLabelColor;
    String locBadgeText;

    final String displayLocationName = (isGpsActive &&
            realLocationName != null &&
            realLocationName!.trim().isNotEmpty)
        ? realLocationName!
        : (activeAreaName ?? '');

    if (isGpsActive) {
      locIconBg = const Color(0xFFF0FDF4);
      locIconColor = const Color(0xFF16A34A);
      locIconData = Icons.my_location_rounded;
      locModeLabel = 'LOKASI SAAT INI';
      locLabelColor = const Color(0xFF16A34A);
      locBadgeText = isDirectPrakiraCoverage ? 'Data PRAKIRA' : 'Lokasi Real';
    } else if (isHomeLocation) {
      locIconBg = const Color(0xFFEFF6FF);
      locIconColor = const Color(0xFF2563EB);
      locIconData = Icons.home_rounded;
      locModeLabel = 'LOKASI RUMAH SAYA';
      locLabelColor = const Color(0xFF2563EB);
      locBadgeText = 'Rumah';
    } else {
      locIconBg = const Color(0xFFFEF3C7);
      locIconColor = const Color(0xFFD97706);
      locIconData = Icons.visibility_rounded;
      locModeLabel = 'DATA WILAYAH PRAKIRA';
      locLabelColor = const Color(0xFFB45309);
      locBadgeText = 'Terdaftar';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 0.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Location Bar Row (Point 2: Unified inside one single card)
            if (activeAreaName != null && onChangeArea != null) ...[
              InkWell(
                onTap: onChangeArea,
                borderRadius: BorderRadius.circular(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: locIconBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        locIconData,
                        color: locIconColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                locModeLabel,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: locLabelColor,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: locIconBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  locBadgeText,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: locLabelColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            displayLocationName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (isGpsActive &&
                              !isDirectPrakiraCoverage &&
                              referenceAreaName != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Ref. data PRAKIRA: $referenceAreaName'
                              '${referenceDistanceKm != null ? ' (${referenceDistanceKm!.toStringAsFixed(1)} km)' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 24,
                      color: Color(0xFF0F172A),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // 2. Solid Green Flood Status Hero Block (Point 3: Matching master home)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(18.0),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accentColor, gradientEndColor],
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Circular Shield Icon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.verified_user_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Middle Text: Risk level, headline, prediction text in white
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          riskTitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.90),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          floodLikelihood.headline,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          predictionText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Donut Chart Progress Ring (15% Tingkat Risiko) in white
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: probability / 100.0,
                              strokeWidth: 5.0,
                              strokeCap: StrokeCap.round,
                              backgroundColor: Colors.white.withValues(alpha: 0.22),
                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                            Text(
                              '${probability.toInt()}%',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tingkat Risiko',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3. Middle Row: 3 Sub-Metrics in soft rounded pill containers
            Row(
              children: [
                // 3.1 Debit Air
                Expanded(
                  child: _buildMetricPill(
                    icon: Icons.water_drop_rounded,
                    iconColor: const Color(0xFF0284C7),
                    iconBg: const Color(0xFFE0F2FE),
                    label: 'Debit air',
                    value: '${floodLikelihood.flowVelocityMps.toStringAsFixed(1).replaceAll('.', ',')} m³/dtk',
                  ),
                ),
                const SizedBox(width: 8),

                // 3.2 Waktu Transit
                Expanded(
                  child: _buildMetricPill(
                    icon: Icons.air_rounded,
                    iconColor: const Color(0xFF0891B2),
                    iconBg: const Color(0xFFE0F7FA),
                    label: 'Waktu transit',
                    value: '~ ${floodLikelihood.transitTimeMinutes} mnt',
                  ),
                ),
                const SizedBox(width: 8),

                // 3.3 Hujan 1 Jam
                Expanded(
                  child: _buildMetricPill(
                    icon: Icons.cloudy_snowing,
                    iconColor: const Color(0xFF2563EB),
                    iconBg: const Color(0xFFEFF6FF),
                    label: 'Hujan 1 jam',
                    value: '${floodLikelihood.rainfallNext1hMm.toStringAsFixed(1).replaceAll('.', ',')} mm',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 4. Bottom Action 1: Status Narration Accordion Card
            InkWell(
              onTap: onStationDetail,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      color: accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        floodLikelihood.prediction1hExplanation.isNotEmpty &&
                                (tier == 'BAHAYA' || tier == 'WASPADA')
                            ? floodLikelihood.prediction1hExplanation
                            : 'Curah hujan dan debit air terpantau normal',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF0F172A),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // 5. Bottom Action 2: Panduan Evakuasi Card
            InkWell(
              onTap: onEvacuationPressed,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.article_outlined,
                      color: accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Panduan evakuasi',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF0F172A),
                      size: 20,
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

  Widget _buildMetricPill({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 13),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9.8,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 3.0),
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 3. WEATHER CARD (EXACT MOCKUP MATCH)
// ============================================================================
class MockupWeatherCard extends StatelessWidget {
  final String areaName;
  final CurrentWeatherData weather;
  final VoidCallback? onTap;

  const MockupWeatherCard({
    super.key,
    required this.areaName,
    required this.weather,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rainVal = weather.precipitationRateMmH;
    final rainText = rainVal % 1 == 0 ? '${rainVal.toInt()} mm/jam' : '${rainVal.toStringAsFixed(1)} mm/jam';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Baris Atas: Icon Cuaca + Nama Area (Lebar penuh, tidak terpotong) + Suhu & Kondisi
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(14.0),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 9,
                      left: 9,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFBBF24),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const Positioned(
                      bottom: 8,
                      right: 8,
                      child: Icon(
                        Icons.cloud,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Cuaca di $areaName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${weather.condition} • ${weather.temperature.round()}°C',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          // Baris Bawah: Curah Hujan Saat Ini
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.water_drop_rounded,
                    size: 16,
                    color: Color(0xFF2563EB),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Curah hujan saat ini',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
                ),
                child: Text(
                  rainText,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}

// ============================================================================
// 4. WATER LEVEL LINE CHART CARD (EXACT MOCKUP MATCH WITH DROPDOWN)
// ============================================================================
class MockupWaterLevelChartCard extends StatefulWidget {
  final List<WaterGateStationTelemetryData> stations;

  const MockupWaterLevelChartCard({
    super.key,
    required this.stations,
  });

  @override
  State<MockupWaterLevelChartCard> createState() =>
      _MockupWaterLevelChartCardState();
}

class _MockupWaterLevelChartCardState extends State<MockupWaterLevelChartCard> {
  WaterGateStationTelemetryData? _selectedStation;

  @override
  void initState() {
    super.initState();
    if (widget.stations.isNotEmpty) {
      _selectedStation = widget.stations.firstWhere(
        (s) => s.stationName.toUpperCase().contains('KATULAMPA'),
        orElse: () => widget.stations.first,
      );
    }
  }

  @override
  void didUpdateWidget(covariant MockupWaterLevelChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedStation == null && widget.stations.isNotEmpty) {
      _selectedStation = widget.stations.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stations.isEmpty) {
      return const SizedBox.shrink();
    }

    // Deduplicate stations by stationId to prevent Flutter Dropdown duplicate value assertions
    final uniqueStations = <int, WaterGateStationTelemetryData>{};
    for (final s in widget.stations) {
      uniqueStations.putIfAbsent(s.stationId, () => s);
    }
    final stationList = uniqueStations.values.toList();
    if (stationList.isEmpty) {
      return const SizedBox.shrink();
    }

    final currentStationId = (_selectedStation != null && uniqueStations.containsKey(_selectedStation!.stationId))
        ? _selectedStation!.stationId
        : (stationList.any((s) => s.stationName.toUpperCase().contains('KATULAMPA'))
            ? stationList.firstWhere((s) => s.stationName.toUpperCase().contains('KATULAMPA')).stationId
            : stationList.first.stationId);
    final station = uniqueStations[currentStationId]!;
    final points = station.historyPoints;

    String currentShortName = station.stationName
        .replaceAll('P.A. ', '')
        .replaceAll('Bendung. ', '')
        .replaceAll('P.S. ', '')
        .replaceAll('Pompa ', '');
    if (currentShortName.length > 14) {
      currentShortName = '${currentShortName.substring(0, 12)}...';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Title & Bottom Sheet Selector Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Grafik Ketinggian Air',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.2,
                ),
              ),

              // Bottom Sheet selector button
              InkWell(
                onTap: () => _showStationSelectorBottomSheet(
                  context,
                  stationList,
                  currentStationId,
                ),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currentShortName,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Station Details Subtitle
          Row(
            children: [
              Text(
                'Pos: ${station.stationName}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: station.trend == 'NAIK'
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      station.trend == 'NAIK'
                          ? Icons.trending_up
                          : (station.trend == 'TURUN'
                              ? Icons.trending_down
                              : Icons.trending_flat),
                      size: 14,
                      color: station.trend == 'NAIK'
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF10B981),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${station.waterLevelCm.toInt()} cm (${station.trend})',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: station.trend == 'NAIK'
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Custom Line Chart
          SizedBox(
            height: 160,
            width: double.infinity,
            child: CustomPaint(
              painter: WaterLevelChartPainter(
                points: points,
                siagaThreshold: station.thresholdSiaga3,
                currentLevel: station.waterLevelCm,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Threshold Indicator Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 16,
                height: 2,
                color: const Color(0xFFF97316),
              ),
              const SizedBox(width: 6),
              Text(
                'Ambang Siaga 3: ${station.thresholdSiaga3.toInt()} cm',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF2563EB),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Tinggi Muka Air (cm)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showStationSelectorBottomSheet(
    BuildContext context,
    List<WaterGateStationTelemetryData> stations,
    int currentStationId,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).padding.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Title & Close Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.water_rounded,
                        color: Color(0xFF2563EB),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pilih Pos Pemantauan Air',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Grafik ketinggian air & status siaga',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                      onPressed: () => Navigator.pop(ctx),
                      splashRadius: 20,
                    ),
                  ],
                ),
              ),
              const Divider(height: 24, thickness: 1, color: Color(0xFFF1F5F9)),
              // Station List
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.55,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  itemCount: stations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = stations[index];
                    final isSelected = item.stationId == currentStationId;

                    Color statusColor;
                    Color statusBg;
                    String statusLabel = item.statusTier.toUpperCase();
                    if (statusLabel.contains('SIAGA 1') || statusLabel.contains('BAHAYA')) {
                      statusColor = const Color(0xFFDC2626);
                      statusBg = const Color(0xFFFEF2F2);
                    } else if (statusLabel.contains('SIAGA 2') || statusLabel.contains('WASPADA')) {
                      statusColor = const Color(0xFFEA580C);
                      statusBg = const Color(0xFFFFF7ED);
                    } else if (statusLabel.contains('SIAGA 3') || statusLabel.contains('HATI')) {
                      statusColor = const Color(0xFFD97706);
                      statusBg = const Color(0xFFFFFBEB);
                    } else {
                      statusColor = const Color(0xFF16A34A);
                      statusBg = const Color(0xFFF0FDF4);
                    }

                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedStation = item;
                        });
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                            width: isSelected ? 1.6 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.waves_rounded,
                                size: 18,
                                color: isSelected ? Colors.white : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.stationName,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                                      color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.location.isNotEmpty ? "${item.location} • " : ""}Tinggi: ${item.waterLevelCm.toInt()} cm',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Custom Painter for clean, high-DPI water level telemetry chart
class WaterLevelChartPainter extends CustomPainter {
  final List<WaterLevelPointData> points;
  final double siagaThreshold;
  final double currentLevel;

  WaterLevelChartPainter({
    required this.points,
    required this.siagaThreshold,
    required this.currentLevel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const double chartBottom = 136;
    const double chartTop = 14;
    const double chartLeft = 10;
    final double chartRight = size.width - 10;
    final double chartWidth = chartRight - chartLeft;
    const double chartHeight = chartBottom - chartTop;

    // Calculate max and min values for vertical scaling
    double maxVal = siagaThreshold * 1.25;
    double minVal = 0.0;
    for (var p in points) {
      if (p.waterLevelCm > maxVal) maxVal = p.waterLevelCm * 1.15;
    }
    if (maxVal == minVal) maxVal = 100.0;

    double getY(double val) {
      final ratio = (val - minVal) / (maxVal - minVal);
      return chartBottom - (ratio * chartHeight);
    }

    double getX(int index, int total) {
      if (total <= 1) return chartLeft + chartWidth / 2;
      return chartLeft + (index / (total - 1)) * chartWidth;
    }

    // 1. Draw Siaga threshold dashed line
    final thresholdY = getY(siagaThreshold);
    if (thresholdY >= chartTop && thresholdY <= chartBottom) {
      final dashPaint = Paint()
        ..color = const Color(0xFFF97316).withValues(alpha: 0.8)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;

      double startX = chartLeft;
      while (startX < chartRight) {
        canvas.drawLine(
          Offset(startX, thresholdY),
          Offset(min(startX + 6, chartRight), thresholdY),
          dashPaint,
        );
        startX += 10;
      }
    }

    // 2. Prepare Path for Line and Gradient Fill
    final linePath = Path();
    final fillPath = Path();

    final List<Offset> pointOffsets = [];
    for (int i = 0; i < points.length; i++) {
      final x = getX(i, points.length);
      final y = getY(points[i].waterLevelCm);
      pointOffsets.add(Offset(x, y));
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, chartBottom);
        fillPath.lineTo(x, y);
      } else {
        // Cubic bezier smoothing
        final prev = pointOffsets[i - 1];
        final midX = (prev.dx + x) / 2;
        linePath.cubicTo(midX, prev.dy, midX, y, x, y);
        fillPath.cubicTo(midX, prev.dy, midX, y, x, y);
      }
    }
    fillPath.lineTo(pointOffsets.last.dx, chartBottom);
    fillPath.close();

    // 3. Draw Gradient Fill under line
    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF3B82F6).withValues(alpha: 0.28),
          const Color(0xFF3B82F6).withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(chartLeft, chartTop, chartWidth, chartHeight));

    canvas.drawPath(fillPath, fillPaint);

    // 4. Draw Line
    final linePaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, linePaint);

    // 5. Draw Point Markers & Value Labels
    final pointPaint = Paint()..color = const Color(0xFF2563EB);
    final innerWhitePaint = Paint()..color = Colors.white;

    for (int i = 0; i < pointOffsets.length; i++) {
      final pt = pointOffsets[i];
      canvas.drawCircle(pt, 5.0, pointPaint);
      canvas.drawCircle(pt, 2.5, innerWhitePaint);

      // Label below chart
      final textSpan = TextSpan(
        text: points[i].timestampLabel,
        style: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(pt.dx - textPainter.width / 2, chartBottom + 6),
      );

      // Value label on active latest point
      if (i == pointOffsets.length - 1) {
        final valSpan = TextSpan(
          text: '${points[i].waterLevelCm.toInt()} cm',
          style: const TextStyle(
            color: Color(0xFF1E3A8A),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        );
        final valPainter = TextPainter(
          text: valSpan,
          textDirection: TextDirection.ltr,
        );
        valPainter.layout();
        valPainter.paint(
          canvas,
          Offset(pt.dx - valPainter.width / 2, pt.dy - 16),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant WaterLevelChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.currentLevel != currentLevel;
  }
}

// ============================================================================
// 5. REAL HOURLY FORECAST HORIZONTAL STRIP
// ============================================================================
class DribbbleHourlyForecastCard extends StatelessWidget {
  final List<HourlyForecastItemData> items;

  const DribbbleHourlyForecastCard({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Prakiraan Cuaca Per Jam',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.2,
                ),
              ),
              Row(
                children: [
                  Icon(Icons.schedule, size: 14, color: Color(0xFF64748B)),
                  SizedBox(width: 4),
                  Text(
                    'Real BMKG & Radar',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          height: 136,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final isNow = index == 0;

              final isLowRainNoise =
                  item.rainProbability < 15 && item.rainfallMm < 0.5;
              final effectiveIconType = (isLowRainNoise &&
                      (item.iconType == 'drizzle' ||
                          item.iconType == 'rain_light'))
                  ? 'cloudy'
                  : item.iconType;

              IconData icon;
              switch (effectiveIconType) {
                case 'rain_heavy':
                case 'thunderstorm':
                  icon = Icons.thunderstorm;
                  break;
                case 'rain_light':
                case 'rain_medium':
                case 'drizzle':
                  icon = Icons.grain;
                  break;
                case 'cloudy':
                case 'partly_cloudy':
                  icon = Icons.cloud_outlined;
                  break;
                case 'sunny':
                  icon = Icons.wb_sunny_outlined;
                  break;
                default:
                  icon = Icons.water_drop_outlined;
              }

              return Container(
                width: 90,
                padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
                decoration: BoxDecoration(
                  color: isNow ? const Color(0xFFEFF6FF) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isNow ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0),
                    width: isNow ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.timeLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isNow ? FontWeight.w800 : FontWeight.w600,
                        color: isNow ? const Color(0xFF1D4ED8) : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Icon(
                      icon,
                      size: 22,
                      color: isNow ? const Color(0xFF2563EB) : const Color(0xFF475569),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.temperature.round()}°',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.rainProbability >= 15
                          ? '${item.rainProbability}% hujan'
                          : 'Tidak hujan',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: item.rainProbability > 50
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 6. EVACUATION CHECKLIST & FACTORS BOTTOM SHEET
// ============================================================================
class EvacuationInstructionSheet {
  static void show(BuildContext context, FloodLikelihoodData data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final bottomInset = MediaQuery.of(context).padding.bottom;
        return Container(
          padding: EdgeInsets.fromLTRB(24, 16, 24, bottomInset > 0 ? bottomInset + 16 : 28),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.emergency_rounded, color: Color(0xFFEF4444), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.headline,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              data.etaText,
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'FAKTOR PENYEBAB RISIKO',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.8),
                  ),
                  const SizedBox(height: 8),
                  ...data.contributingFactors.map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                          Expanded(
                            child: Text(f, style: const TextStyle(fontSize: 13, color: Color(0xFF334155))),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'PANDUAN LANGKAH SIAGA / EVAKUASI',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.8),
                  ),
                  const SizedBox(height: 8),
                  ...data.evacuationChecklist.map(
                    (step) => Container(
                      margin: const EdgeInsets.only(bottom: 8.0),
                      padding: const EdgeInsets.all(10.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle, size: 16, color: Color(0xFF10B981)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              step,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Tutup Panduan', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
