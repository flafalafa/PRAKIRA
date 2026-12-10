import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/models/citizen_report_models.dart';

/// Displays corroborated citizen water report summary for an area (R-16).
class AreaReportSummaryCard extends StatelessWidget {
  final int corroboratedCount;
  final int? maxLevelCode;
  final String? maxLevelLabel;
  final String? dominantTrend;
  final bool tierAdjusted;
  final String? note;

  const AreaReportSummaryCard({
    super.key,
    required this.corroboratedCount,
    this.maxLevelCode,
    this.maxLevelLabel,
    this.dominantTrend,
    this.tierAdjusted = false,
    this.note,
  });

  factory AreaReportSummaryCard.fromSummary(AreaReportSummary summary) {
    final matchedLevel = summary.maxLevelCode != null
        ? kCitizenReportLevels.where((l) => l.code == summary.maxLevelCode)
        : const <ReportLevelSpec>[];
    final label = matchedLevel.isNotEmpty ? matchedLevel.first.label : null;
    return AreaReportSummaryCard(
      corroboratedCount: summary.corroboratedCount,
      maxLevelCode: summary.maxLevelCode,
      maxLevelLabel: label,
      dominantTrend: summary.dominantTrend,
    );
  }

  String _trendText(String? trend) {
    switch (trend) {
      case 'rising':
        return 'Cenderung naik';
      case 'falling':
        return 'Cenderung surut';
      case 'steady':
        return 'Stabil';
      default:
        return 'Terpantau warga';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (corroboratedCount <= 0) {
      return const SizedBox.shrink();
    }

    final accent = tierAdjusted ? AppColors.orange700 : AppColors.blue700;
    final bg = tierAdjusted ? AppColors.orange50 : AppColors.blue50;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$corroboratedCount Laporan Warga Terkorroborasi',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (maxLevelLabel != null) 'Maks: $maxLevelLabel',
                    _trendText(dominantTrend),
                  ].join(' • '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.gray800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (note != null && note!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    note!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.gray700,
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
