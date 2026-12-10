import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/models/outdoor_models.dart';

/// 60-minute rain timeline bar with both icon and text labels (never color alone).
class RainTimelineBar extends StatelessWidget {
  final List<RainTimelinePoint> timeline;

  const RainTimelineBar({
    super.key,
    required this.timeline,
  });

  static String classLabel(int cls) {
    switch (cls) {
      case 1:
        return 'Ringan';
      case 2:
        return 'Sedang';
      case 3:
        return 'Lebat';
      case 4:
        return 'Sangat lebat';
      default:
        return 'Tidak hujan';
    }
  }

  Color _classColor(int cls) {
    switch (cls) {
      case 1:
        return AppColors.blue500;
      case 2:
        return AppColors.blue900;
      case 3:
        return AppColors.orange700;
      case 4:
        return AppColors.red700;
      default:
        return AppColors.green700;
    }
  }

  IconData _classIcon(int cls) {
    switch (cls) {
      case 1:
        return Icons.grain_rounded;
      case 2:
        return Icons.water_drop_outlined;
      case 3:
        return Icons.water_drop_rounded;
      case 4:
        return Icons.thunderstorm_outlined;
      default:
        return Icons.wb_sunny_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Garis Waktu 60 Menit ke Depan',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: timeline.map((pt) {
              final color = _classColor(pt.rainClass);
              final label = classLabel(pt.rainClass);
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      '+${pt.tMin}m',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: color.withValues(alpha: 0.4)),
                      ),
                      child: Icon(_classIcon(pt.rainClass), size: 16, color: color),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
