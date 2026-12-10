import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../../../shared/widgets/app_error_state.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_status_indicator.dart' show RiskState;
import '../../../areas/data/models/area_model.dart';
import '../controllers/area_detail_controller.dart';
import '../../../dashboard/presentation/widgets/dashboard_risk_card.dart';
import '../../../dashboard/presentation/widgets/dashboard_conditions_card.dart';
import '../../../dashboard/presentation/widgets/dashboard_explanation_card.dart';
import '../../../notifications/presentation/screens/notification_history_screen.dart';
import '../../../alerts/presentation/screens/alert_detail_screen.dart';
import '../../../reports/presentation/widgets/area_report_summary_card.dart';

class AreaDetailScreen extends StatefulWidget {
  final AreaModel area;

  const AreaDetailScreen({super.key, required this.area});

  @override
  State<AreaDetailScreen> createState() => _AreaDetailScreenState();
}

class _AreaDetailScreenState extends State<AreaDetailScreen> {
  late final AreaDetailController _controller;

  @override
  void initState() {
    super.initState();
    // Using the singleton controller, but could also be created fresh
    _controller = ServiceLocator.instance.areaDetailController;
    _controller.addListener(_onStateChanged);
    _controller.loadDetails(widget.area.areaId);
    if (ServiceLocator.instance.featureFlagService
        .isEnabled('citizen_reports_enabled')) {
      ServiceLocator.instance.reportController
          .loadAreaSummary(widget.area.areaId);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.area.areaName,
              style: AppTypography.headline,
            ),
            Text(
              widget.area.areaType,
              style: AppTypography.label.copyWith(color: AppColors.gray500),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NotificationHistoryScreen(
                    areaId: widget.area.areaId,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.loadDetails(widget.area.areaId),
            tooltip: 'Refresh Status',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_controller.status) {
      case AreaDetailStateStatus.loading:
        return const AppLoading();
      case AreaDetailStateStatus.error:
        return AppErrorState(
          title: 'Failed to Load Details',
          message: _controller.error?.message ?? 'An unknown error occurred.',
          onRetry: () => _controller.loadDetails(widget.area.areaId),
        );
      case AreaDetailStateStatus.loaded:
        return _buildContent();
    }
  }

  Widget _buildContent() {
    final prediction = _controller.currentPrediction;
    final alert = _controller.activeAlert;

    if (prediction == null) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: AppEmptyState(
          title: 'No Active Prediction',
          message:
              'There is currently no active flood prediction data for this area. Please check back later.',
          icon: Icons.analytics_outlined,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        if (alert != null) ...[
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AlertDetailScreen(alertId: alert.alertId),
                ),
              );
            },
            child: AppAlertBanner(
              title: alert.title,
              description: alert.message,
              state: _mapAlertState(alert.alertLevel.name),
              actionLabel: 'Details',
              onAction: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AlertDetailScreen(alertId: alert.alertId),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        DashboardRiskCard(prediction: prediction),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: ServiceLocator.instance.reportController,
          builder: (context, _) {
            final flags = ServiceLocator.instance.featureFlagService;
            final summary =
                ServiceLocator.instance.reportController.areaSummary;
            if (!flags.isEnabled('citizen_reports_enabled') ||
                summary == null ||
                summary.areaId != widget.area.areaId ||
                summary.corroboratedCount <= 0) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: AreaReportSummaryCard.fromSummary(summary),
            );
          },
        ),
        DashboardConditionsCard(prediction: prediction),
        if (prediction.explanation != null) ...[
          const SizedBox(height: 16),
          DashboardExplanationCard(explanation: prediction.explanation!),
        ],
      ],
    );
  }

  RiskState _mapAlertState(String level) {
    switch (level.toLowerCase()) {
      case 'emergency':
        return RiskState.emergency;
      case 'danger':
        return RiskState.danger;
      case 'warning':
        return RiskState.warning;
      case 'watch':
        return RiskState.watch;
      default:
        return RiskState.safe;
    }
  }
}
