import 'package:flutter/material.dart';
import '../../../predictions/data/models/live_conditions_model.dart';

class StationDetailSheet extends StatelessWidget {
  final FloodLikelihoodData floodLikelihood;
  final List<WaterGateStationTelemetryData> stations;

  const StationDetailSheet({
    super.key,
    required this.floodLikelihood,
    required this.stations,
  });

  static Future<void> show(
    BuildContext context, {
    required FloodLikelihoodData floodLikelihood,
    required List<WaterGateStationTelemetryData> stations,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StationDetailSheet(
        floodLikelihood: floodLikelihood,
        stations: stations,
      ),
    );
  }

  String _trendLabel(String raw) {
    final upper = raw.toUpperCase();
    if (upper == 'NAIK') return 'Naik';
    if (upper == 'TURUN') return 'Turun';
    return 'Stabil';
  }

  IconData _trendIcon(String trend) {
    final upper = trend.toUpperCase();
    if (upper == 'NAIK') return Icons.trending_up;
    if (upper == 'TURUN') return Icons.trending_down;
    return Icons.trending_flat;
  }

  Color _trendColor(String trend) {
    final upper = trend.toUpperCase();
    if (upper == 'NAIK') return const Color(0xFFEF4444);
    if (upper == 'TURUN') return const Color(0xFF10B981);
    return const Color(0xFF64748B);
  }

  Color _tierColor(String tier) {
    final upper = tier.toUpperCase();
    if (upper.contains('SIAGA 1')) return const Color(0xFFDC2626);
    if (upper.contains('SIAGA 2')) return const Color(0xFFEA580C);
    if (upper.contains('SIAGA 3')) return const Color(0xFFD97706);
    return const Color(0xFF16A34A);
  }

  Color _tierBg(String tier) {
    final upper = tier.toUpperCase();
    if (upper.contains('SIAGA 1')) return const Color(0xFFFEF2F2);
    if (upper.contains('SIAGA 2')) return const Color(0xFFFFF7ED);
    if (upper.contains('SIAGA 3')) return const Color(0xFFFFFBEB);
    return const Color(0xFFF0FDF4);
  }

  @override
  Widget build(BuildContext context) {
    final trend = floodLikelihood.primaryStationTrend;
    final trendLabel = _trendLabel(trend);
    final trendIcon = _trendIcon(trend);
    final trendColor = _trendColor(trend);
    final statusTier = floodLikelihood.statusBadge.replaceAll('STATUS: ', '');
    final tierColor = _tierColor(statusTier);
    final tierBg = _tierBg(statusTier);
    final waterLevel = floodLikelihood.primaryStationWaterLevelCm;

    WaterGateStationTelemetryData? primaryStation;
    if (stations.isNotEmpty) {
      try {
        primaryStation = stations.firstWhere(
          (s) => s.stationName == floodLikelihood.primaryStationName,
          orElse: () => stations.first,
        );
      } catch (_) {
        primaryStation = null;
      }
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.80,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.sensors_rounded,
                    color: Color(0xFF2563EB),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Pos Pantau & Tinggi Muka Air',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                  splashRadius: 20,
                ),
              ],
            ),
          ),
          const Divider(height: 20, thickness: 1, color: Color(0xFFF1F5F9)),

          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.fromLTRB(
                24.0,
                4.0,
                24.0,
                MediaQuery.of(context).padding.bottom + 24.0,
              ),
              children: [
                // Primary Station Card
                Container(
                  padding: const EdgeInsets.all(18.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Station name + status badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.location_on, size: 18, color: Color(0xFF2563EB)),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    floodLikelihood.primaryStationName.isNotEmpty
                                        ? floodLikelihood.primaryStationName
                                        : 'Pos Pantau Terdekat',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F172A),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: tierBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              statusTier,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: tierColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Water level big number + trend
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            waterLevel.toInt().toString(),
                            style: const TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                              letterSpacing: -1.0,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8.0),
                            child: Text(
                              'cm',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                          const Spacer(),
                          // Trend badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: trendColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(trendIcon, size: 16, color: trendColor),
                                const SizedBox(width: 4),
                                Text(
                                  trendLabel,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: trendColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tinggi Muka Air (TMA) saat ini',
                        style: TextStyle(
                          fontSize: 12,
                          color: const Color(0xFF64748B).withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Threshold bar visualization
                      if (primaryStation != null) ...[
                        _buildThresholdBar(primaryStation),
                        const SizedBox(height: 18),
                      ],

                      // Distance + flow info
                      Row(
                        children: [
                          _buildInfoChip(
                            icon: Icons.straighten,
                            label: 'Jarak',
                            value: '${floodLikelihood.nearestWatergateDistanceKm.toStringAsFixed(1)} km',
                          ),
                          const SizedBox(width: 12),
                          _buildInfoChip(
                            icon: Icons.waves,
                            label: 'Debit',
                            value: '${floodLikelihood.flowVelocityMps.toStringAsFixed(1)} m³/dtk',
                          ),
                          const SizedBox(width: 12),
                          _buildInfoChip(
                            icon: Icons.access_time_rounded,
                            label: 'Transit',
                            value: '~${floodLikelihood.transitTimeMinutes} mnt',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Threshold legend
                if (primaryStation != null) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Ambang Siaga',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildThresholdLegend(primaryStation),
                ],

                // All stations list (if more than 1)
                if (stations.length > 1) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Pos Pantau Lainnya',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...stations
                      .where((s) => s.stationName != floodLikelihood.primaryStationName)
                      .map((s) => _buildStationRow(s)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThresholdBar(WaterGateStationTelemetryData station) {
    final maxThreshold = station.thresholdSiaga1 > 0 ? station.thresholdSiaga1 : 950.0;
    final currentPct = (station.waterLevelCm / maxThreshold).clamp(0.0, 1.0);
    final siaga3Pct = (station.thresholdSiaga3 / maxThreshold).clamp(0.0, 1.0);
    final siaga2Pct = (station.thresholdSiaga2 / maxThreshold).clamp(0.0, 1.0);
    final siaga1Pct = (station.thresholdSiaga1 / maxThreshold).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Stack(
              children: [
                // Background segments
                Row(
                  children: [
                    Expanded(
                      flex: (siaga3Pct * 100).toInt(),
                      child: Container(color: const Color(0xFFDCFCE7)),
                    ),
                    Expanded(
                      flex: ((siaga2Pct - siaga3Pct) * 100).toInt(),
                      child: Container(color: const Color(0xFFFEF3C7)),
                    ),
                    Expanded(
                      flex: ((siaga1Pct - siaga2Pct) * 100).toInt(),
                      child: Container(color: const Color(0xFFFED7AA)),
                    ),
                    Expanded(
                      flex: ((1.0 - siaga1Pct) * 100).toInt(),
                      child: Container(color: const Color(0xFFFECACA)),
                    ),
                  ],
                ),
                // Current level marker
                Positioned(
                  left: currentPct * 100 * 2.8,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '0 cm',
              style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
            ),
            Text(
              'S3: ${station.thresholdSiaga3.toInt()}',
              style: const TextStyle(fontSize: 10, color: Color(0xFFD97706), fontWeight: FontWeight.w600),
            ),
            Text(
              'S2: ${station.thresholdSiaga2.toInt()}',
              style: const TextStyle(fontSize: 10, color: Color(0xFFEA580C), fontWeight: FontWeight.w600),
            ),
            Text(
              'S1: ${station.thresholdSiaga1.toInt()}',
              style: const TextStyle(fontSize: 10, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildThresholdLegend(WaterGateStationTelemetryData station) {
    return Column(
      children: [
        _buildLegendRow(color: const Color(0xFF16A34A), label: 'Normal', value: '< ${station.thresholdSiaga3.toInt()} cm'),
        _buildLegendRow(color: const Color(0xFFD97706), label: 'Siaga 3', value: '${station.thresholdSiaga3.toInt()}-${station.thresholdSiaga2.toInt()} cm'),
        _buildLegendRow(color: const Color(0xFFEA580C), label: 'Siaga 2', value: '${station.thresholdSiaga2.toInt()}-${station.thresholdSiaga1.toInt()} cm'),
        _buildLegendRow(color: const Color(0xFFDC2626), label: 'Siaga 1', value: '≥ ${station.thresholdSiaga1.toInt()} cm'),
      ],
    );
  }

  Widget _buildLegendRow({required Color color, required String label, required String value}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({required IconData icon, required String label, required String value}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: const Color(0xFF64748B)),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
          ),
        ],
      ),
    );
  }

  Widget _buildStationRow(WaterGateStationTelemetryData station) {
    final tier = station.statusTier;
    final tierColor = _tierColor(tier);
    final tierBg = _tierBg(tier);
    final trendColor = _trendColor(station.trend);
    final trendIcon = _trendIcon(station.trend);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    station.stationName,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    station.location.isNotEmpty ? station.location : 'Pos Pantau',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${station.waterLevelCm.toInt()} cm',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(trendIcon, size: 12, color: trendColor),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: tierBg, borderRadius: BorderRadius.circular(6)),
                      child: Text(
                        tier,
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: tierColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
