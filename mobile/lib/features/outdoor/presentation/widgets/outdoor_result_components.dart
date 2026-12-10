import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/models/outdoor_models.dart';

class OfficialWarningBanner extends StatelessWidget {
  final OfficialWarningData warning;

  const OfficialWarningBanner({super.key, required this.warning});

  @override
  Widget build(BuildContext context) {
    if (!warning.active) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.orange50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.orange700),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign_rounded,
              color: AppColors.orange900, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Peringatan Resmi ${warning.source}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.orange900,
                  ),
                ),
                if (warning.headline != null && warning.headline!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    warning.headline!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.gray900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ConfidenceChipCard extends StatelessWidget {
  final ConfidenceData confidence;
  final List<String> notes;

  const ConfidenceChipCard({
    super.key,
    required this.confidence,
    this.notes = const [],
  });

  static String translateCode(String code) {
    switch (code) {
      case 'gerak_hujan_stabil':
        return 'Gerak awan hujan stabil di radar';
      case 'sel_kecil':
        return 'Sel hujan berukuran kecil';
      case 'data_radar_tertunda':
        return 'Data radar agak tertunda';
      case 'gerak_tidak_konsisten':
        return 'Arah gerak hujan belum konsisten';
      case 'tidak_ada_hujan_di_radar':
        return 'Tidak ada hujan terdeteksi di radar';
      case 'radar_tidak_tersedia':
        return 'Radar sementara tidak tersedia';
      case 'tidak_memprediksi_sel_baru':
        return 'Tidak memprediksi sel hujan baru yang tumbuh mendadak';
      default:
        return code;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = (confidence.score * 100).round();
    final levelText =
        confidence.level[0].toUpperCase() + confidence.level.substring(1);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_outlined,
                  size: 16, color: AppColors.blue700),
              const SizedBox(width: 6),
              Text(
                'Keyakinan: $levelText ($pct%)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          if (confidence.reasons.isNotEmpty || notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...[...confidence.reasons, ...notes].map(
              (code) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• ${translateCode(code)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AttributionFooter extends StatelessWidget {
  final RadarSourceData source;
  final bool hasBmkgBanner;

  const AttributionFooter({
    super.key,
    required this.source,
    required this.hasBmkgBanner,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            source.attribution,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF334155),
            ),
          ),
          if (hasBmkgBanner) ...[
            const SizedBox(height: 2),
            const Text(
              'Peringatan: BMKG',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
