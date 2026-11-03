import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../areas/data/models/area_model.dart';

class AreaPreviewCard extends StatelessWidget {
  final AreaModel area;
  final VoidCallback onViewDetails;
  final VoidCallback? onSelectAsActive;
  final VoidCallback onClose;

  const AreaPreviewCard({
    super.key,
    required this.area,
    required this.onViewDetails,
    this.onSelectAsActive,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset > 0 ? bottomInset + 16 : 24),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area.areaName,
                        style: AppTypography.headline.copyWith(
                          fontSize: 20,
                          color: AppColors.gray900,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${area.areaCode} • ${area.location?.city ?? 'Wilayah Pantauan Jabodetabek'}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.gray500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.gray500),
                  onPressed: onClose,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.monitor_heart,
                    size: 16, color: AppColors.gray500),
                const SizedBox(width: 8),
                Text(
                  'Monitoring Status: ',
                  style: AppTypography.body.copyWith(
                    color: AppColors.gray600,
                  ),
                ),
                _buildStatusBadge(),
              ],
            ),
            if (area.location != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on,
                      size: 16, color: AppColors.gray500),
                  const SizedBox(width: 8),
                  Text(
                    '${area.location!.latitude.toStringAsFixed(4)}, ${area.location!.longitude.toStringAsFixed(4)}',
                    style: AppTypography.body.copyWith(
                      color: AppColors.gray600,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                if (onSelectAsActive != null) ...[
                  Expanded(
                    flex: 3,
                    child: ElevatedButton.icon(
                      onPressed: onSelectAsActive,
                      icon: const Icon(Icons.check_circle_outline, size: 18, color: Colors.white),
                      label: const Text(
                        'Pantau Wilayah Ini',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: onViewDetails,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    child: const Text(
                      'Detail',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF0F172A)),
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

  Widget _buildStatusBadge() {
    Color color;
    switch (area.status) {
      case AreaStatus.active:
        color = AppColors.green500;
        break;
      case AreaStatus.inactive:
        color = AppColors.gray500;
        break;
      case AreaStatus.maintenance:
        color = AppColors.orange500;
        break;
      default:
        color = AppColors.gray500;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        area.status.name.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
