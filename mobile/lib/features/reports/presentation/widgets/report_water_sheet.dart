import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/service_locator.dart';
import '../../data/models/citizen_report_models.dart';
import '../../data/services/report_photo_processor.dart';
import '../controllers/report_controller.dart';

/// Quick 20-second bottom sheet for submitting a citizen water-level report (R-08).
class ReportWaterSheet extends StatefulWidget {
  final double latitude;
  final double longitude;
  final double? gpsAccuracyM;
  final String locationSource;
  final String locationLabel;
  final ReportController? controller;
  final bool allowPhoto;
  final Future<Uint8List?> Function()? onPickPhoto;

  const ReportWaterSheet({
    super.key,
    required this.latitude,
    required this.longitude,
    this.gpsAccuracyM,
    this.locationSource = 'gps',
    required this.locationLabel,
    this.controller,
    this.allowPhoto = false,
    this.onPickPhoto,
  });

  static Future<ReportCreateResult?> show(
    BuildContext context, {
    required double latitude,
    required double longitude,
    double? gpsAccuracyM,
    String locationSource = 'gps',
    required String locationLabel,
    ReportController? controller,
    bool? allowPhoto,
  }) {
    final flagEnabled = allowPhoto ??
        ServiceLocator.instance.featureFlagService
            .isEnabled('citizen_report_photos');

    return showModalBottomSheet<ReportCreateResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReportWaterSheet(
        latitude: latitude,
        longitude: longitude,
        gpsAccuracyM: gpsAccuracyM,
        locationSource: locationSource,
        locationLabel: locationLabel,
        controller: controller,
        allowPhoto: flagEnabled,
      ),
    );
  }

  @override
  State<ReportWaterSheet> createState() => _ReportWaterSheetState();
}

class _ReportWaterSheetState extends State<ReportWaterSheet> {
  int _selectedLevel = 2; // Default: Setinggi betis (20 cm)
  String _selectedTrend = 'steady';
  String _selectedSpot = 'street';
  Uint8List? _photoBytes;
  String? _photoError;

  ReportController get _controller =>
      widget.controller ?? ServiceLocator.instance.reportController;

  Color _levelColor(int code) {
    if (code <= 0) return AppColors.green700;
    if (code == 1) return AppColors.blue700;
    if (code == 2) return AppColors.orange700;
    return AppColors.red700;
  }

  Future<void> _handleSubmit() async {
    final result = await _controller.submitReport(
      lat: widget.latitude,
      lng: widget.longitude,
      gpsAccuracyM: widget.gpsAccuracyM,
      locationSource: widget.locationSource,
      levelCode: _selectedLevel,
      trend: _selectedTrend,
      spotType: _selectedSpot,
      photoBytes: _photoBytes,
    );

    if (!mounted) return;
    if (result != null || _controller.lastSubmitQueued) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.gray300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Laporkan Air Sekarang',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.gray900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  size: 14,
                                  color: AppColors.blue700,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    widget.locationLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.gray600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.gray600,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '1. Seberapa tinggi air saat ini?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gray800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kCitizenReportLevels.map((lvl) {
                      final selected = _selectedLevel == lvl.code;
                      final tint = _levelColor(lvl.code);
                      return ChoiceChip(
                        label: Text('${lvl.label} (${lvl.midCm} cm)'),
                        selected: selected,
                        selectedColor: tint.withValues(alpha: 0.14),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? tint : AppColors.gray800,
                        ),
                        side: BorderSide(
                          color: selected ? tint : AppColors.gray300,
                        ),
                        onSelected: (_) {
                          setState(() => _selectedLevel = lvl.code);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '2. Tren & lokasi titik pantau',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gray800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildTrendPill('rising', 'Naik', Icons.trending_up),
                      const SizedBox(width: 8),
                      _buildTrendPill('steady', 'Stabil', Icons.trending_flat),
                      const SizedBox(width: 8),
                      _buildTrendPill('falling', 'Surut', Icons.trending_down),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildSpotChip('street', 'Jalan'),
                      _buildSpotChip('yard', 'Halaman'),
                      _buildSpotChip('inside_house', 'Dalam Rumah'),
                      _buildSpotChip('river_gauge', 'Tepi Kali'),
                    ],
                  ),
                  if (widget.allowPhoto && widget.onPickPhoto != null) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await widget.onPickPhoto!();
                        if (picked != null && mounted) {
                          try {
                            final processed =
                                ReportPhotoProcessor.sanitizeForUpload(picked);
                            setState(() {
                              _photoBytes = processed.bytes;
                              _photoError = null;
                            });
                          } on ReportPhotoValidationException catch (e) {
                            setState(() {
                              _photoBytes = null;
                              _photoError = e.message;
                            });
                          }
                        }
                      },
                      icon: Icon(
                        _photoBytes == null
                            ? Icons.camera_alt_outlined
                            : Icons.check_circle_outline,
                        size: 18,
                      ),
                      label: Text(
                        _photoBytes == null
                            ? 'Tambah Foto (Opsional)'
                            : 'Foto siap dikirim (EXIF dihapus)',
                      ),
                    ),
                    if (_photoError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _photoError!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.red700,
                        ),
                      ),
                    ],
                  ],
                  if (_controller.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _controller.errorMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.red700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed:
                          _controller.isSubmitting ? null : _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blue700,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _controller.isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Kirim Laporan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTrendPill(String value, String label, IconData icon) {
    final selected = _selectedTrend == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTrend = value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.blue50 : AppColors.gray100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.blue700 : AppColors.gray300,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.blue700 : AppColors.gray600,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.blue700 : AppColors.gray800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpotChip(String value, String label) {
    final selected = _selectedSpot == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.blue50,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? AppColors.blue700 : AppColors.gray700,
      ),
      side: BorderSide(
        color: selected ? AppColors.blue700 : AppColors.gray300,
      ),
      onSelected: (_) => setState(() => _selectedSpot = value),
    );
  }
}
