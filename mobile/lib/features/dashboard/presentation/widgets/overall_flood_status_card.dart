import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../controllers/dashboard_controller.dart';

class OverallFloodStatusCard extends StatelessWidget {
  final DashboardController controller;

  const OverallFloodStatusCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    // Determine overall system state based strictly on loaded areas
    final bool hasAreas = controller.totalAreas > 0;
    final bool systemActive = hasAreas;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: systemActive ? AppColors.blue50 : AppColors.gray100,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: systemActive ? AppColors.blue100 : AppColors.gray200,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                systemActive ? Icons.check_circle : Icons.info_outline,
                color: systemActive ? AppColors.blue500 : AppColors.gray500,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'SYSTEM STATUS',
                style: AppTypography.label.copyWith(
                  color: systemActive ? AppColors.blue700 : AppColors.gray600,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            systemActive ? 'Monitoring Active' : 'No Monitored Areas',
            style: AppTypography.headline.copyWith(
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            systemActive
                ? 'The PRAKIRA global monitoring system is tracking ${controller.totalAreas} areas.'
                : 'There are currently no areas assigned for monitoring.',
            style: AppTypography.body.copyWith(
              color: AppColors.gray600,
            ),
          ),
        ],
      ),
    );
  }
}
