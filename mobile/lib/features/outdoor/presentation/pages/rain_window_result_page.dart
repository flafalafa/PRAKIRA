import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/feature_flag_service.dart';
import '../../data/models/outdoor_models.dart';
import '../controllers/outdoor_controller.dart';
import '../widgets/outdoor_result_components.dart';
import '../widgets/rain_timeline_bar.dart';
import '../widgets/rain_verdict_card.dart';
import 'rain_window_picker_page.dart';

/// Result screen for Jendela Hujan (/outdoor/rain-window/result — O-12).
/// Auto-refreshes every 5 minutes only while this screen is mounted.
class RainWindowResultPage extends StatefulWidget {
  final RainWindowResultArgs args;
  final OutdoorController? controller;
  final FeatureFlagService? featureFlagService;
  final RainWindowData? initialDataOverride;

  const RainWindowResultPage({
    super.key,
    required this.args,
    this.controller,
    this.featureFlagService,
    this.initialDataOverride,
  });

  @override
  State<RainWindowResultPage> createState() => _RainWindowResultPageState();
}

class _RainWindowResultPageState extends State<RainWindowResultPage> {
  Timer? _autoRefreshTimer;

  OutdoorController? _resolvedController() {
    if (widget.controller != null) return widget.controller;
    try {
      return ServiceLocator.instance.outdoorController;
    } catch (_) {
      return null;
    }
  }

  FeatureFlagService? _resolvedFlagService() {
    if (widget.featureFlagService != null) return widget.featureFlagService;
    try {
      return ServiceLocator.instance.featureFlagService;
    } catch (_) {
      return null;
    }
  }

  Future<void> _openRemindMeSheet() async {
    final ctrl = _resolvedController();
    if (ctrl == null) return;

    final now = DateTime.now();
    int offsetHours = 1;

    final pickedTime = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final target = now.add(Duration(hours: offsetHours));
          final hh = target.hour.toString().padLeft(2, '0');
          final mm = target.minute.toString().padLeft(2, '0');
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ingatkan Saya Sebelum Berangkat',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pengingat satu kali hanya mengirim notifikasi bila kondisi mepet atau hujan (maks 3 pengingat/hari).',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [1, 2, 3, 4].map((h) {
                    final selected = offsetHours == h;
                    return ChoiceChip(
                      label: Text('+$h jam'),
                      selected: selected,
                      onSelected: (_) => setSheetState(() => offsetHours = h),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text(
                  'Jam mulai target: $hh:$mm WIB (notifikasi H-30 menit)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue900,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, target),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blue700,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Simpan Pengingat',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (pickedTime == null || !mounted) return;
    final created = await ctrl.createReminder(
      lat: widget.args.lat,
      lng: widget.args.lng,
      activityType: widget.args.activity.key,
      targetTime: pickedTime,
      notifyBeforeMinutes: 30,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created != null
              ? 'Pengingat disimpan untuk ${widget.args.activity.label}.'
              : (ctrl.errorMessage ?? 'Gagal menyimpan pengingat.'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _fetchData() async {
    final ctrl = _resolvedController();
    if (ctrl == null) return;
    await ctrl.loadRainWindow(
      lat: widget.args.lat,
      lng: widget.args.lng,
      activity: widget.args.activity.key,
      durationMin: widget.args.durationMin,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialDataOverride == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fetchData();
      });
    }
    _autoRefreshTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _fetchData(),
    );
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _resolvedController();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Jendela Hujan • ${widget.args.activity.label}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            Text(
              widget.args.locationLabel,
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _fetchData,
            tooltip: 'Segarkan',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: widget.initialDataOverride != null
          ? _buildContent(widget.initialDataOverride!)
          : (ctrl == null
              ? const Center(child: Text('Controller tidak tersedia'))
              : ListenableBuilder(
                  listenable: ctrl,
                  builder: (context, _) {
                    if (ctrl.isLoadingRainWindow && ctrl.rainWindow == null) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.blue700,
                        ),
                      );
                    }
                    final data = ctrl.rainWindow;
                    if (data == null) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                ctrl.errorMessage ?? 'Gagal memuat hasil.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _fetchData,
                                child: const Text('Segarkan'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return _buildContent(data);
                  },
                )),
    );
  }

  Widget _buildContent(RainWindowData data) {
    final advice = data.staticAdvice.isNotEmpty
        ? data.staticAdvice
        : widget.args.activity.staticAdvice;

    return RefreshIndicator(
      onRefresh: _fetchData,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (data.officialWarning.active) ...[
            OfficialWarningBanner(warning: data.officialWarning),
            const SizedBox(height: 14),
          ],
          RainVerdictCard(
            data: data,
            activity: widget.args.activity,
          ),
          const SizedBox(height: 14),
          if (data.timeline.isNotEmpty) ...[
            RainTimelineBar(timeline: data.timeline),
            const SizedBox(height: 14),
          ],
          ConfidenceChipCard(
            confidence: data.confidence,
            notes: data.notes,
          ),
          if (advice.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.blue50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.tips_and_updates_outlined,
                      size: 18, color: AppColors.blue700),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      advice,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF1E3A8A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (_resolvedFlagService() != null)
            ListenableBuilder(
              listenable: _resolvedFlagService()!,
              builder: (context, _) {
                if (!_resolvedFlagService()!.isEnabled('outdoor_reminders')) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openRemindMeSheet,
                      icon: const Icon(Icons.notifications_active_outlined,
                          size: 18),
                      label: const Text('Ingatkan saya'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blue700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _fetchData,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Segarkan'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          AttributionFooter(
            source: data.source,
            hasBmkgBanner: data.officialWarning.active,
          ),
        ],
      ),
    );
  }
}
