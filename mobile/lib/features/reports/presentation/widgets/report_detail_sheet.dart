import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/service_locator.dart';
import '../../data/models/citizen_report_models.dart';
import '../controllers/report_controller.dart';

/// Detail card / bottom sheet for a citizen flood report marker on the map (R-09).
class ReportDetailSheet extends StatefulWidget {
  final CitizenReportItem report;
  final ReportController? controller;

  const ReportDetailSheet({
    super.key,
    required this.report,
    this.controller,
  });

  static Future<void> show(
    BuildContext context, {
    required CitizenReportItem report,
    ReportController? controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReportDetailSheet(
        report: report,
        controller: controller,
      ),
    );
  }

  @override
  State<ReportDetailSheet> createState() => _ReportDetailSheetState();
}

class _ReportDetailSheetState extends State<ReportDetailSheet> {
  late CitizenReportItem _report;
  bool _busy = false;
  String? _feedback;

  ReportController get _controller =>
      widget.controller ?? ServiceLocator.instance.reportController;

  @override
  void initState() {
    super.initState();
    _report = widget.report;
  }

  String _trendLabel(String trend) {
    switch (trend) {
      case 'rising':
        return 'Naik';
      case 'falling':
        return 'Surut';
      default:
        return 'Stabil';
    }
  }

  String _spotLabel(String spot) {
    switch (spot) {
      case 'yard':
        return 'Halaman';
      case 'inside_house':
        return 'Dalam Rumah';
      case 'river_gauge':
        return 'Tepi Kali';
      default:
        return 'Jalan';
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'corroborated':
        return 'Terkorroborasi';
      case 'expired':
        return 'Surut / Kedaluwarsa';
      case 'rejected':
        return 'Ditolak';
      default:
        return 'Menunggu Konfirmasi';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'corroborated':
        return AppColors.green700;
      case 'expired':
        return AppColors.gray600;
      case 'rejected':
        return AppColors.red700;
      default:
        return AppColors.orange700;
    }
  }

  Future<void> _confirm(String kind) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    final res = await _controller.confirmReport(_report.id, kind);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res != null) {
        _report = CitizenReportItem(
          id: _report.id,
          clientReportId: _report.clientReportId,
          lat: _report.lat,
          lng: _report.lng,
          distanceM: _report.distanceM,
          levelCode: _report.levelCode,
          levelLabel: _report.levelLabel,
          trend: _report.trend,
          spotType: _report.spotType,
          observedAt: _report.observedAt,
          status: res.status,
          trustScore: _report.trustScore,
          confirmations: res.confirmations,
          isMine: _report.isMine,
          hasPhoto: _report.hasPhoto,
        );
        _feedback = kind == 'still_there'
            ? 'Terima kasih! Konfirmasi "Masih Ada" tercatat.'
            : 'Terima kasih! Konfirmasi "Sudah Surut" tercatat.';
      } else {
        _feedback = _controller.errorMessage ?? 'Konfirmasi gagal.';
      }
    });
  }

  Future<void> _flag(String reason) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    final ok = await _controller.flagReport(_report.id, reason);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _feedback = ok
          ? 'Laporan telah ditandai untuk peninjauan moderator.'
          : (_controller.errorMessage ?? 'Gagal menandai laporan.');
    });
  }

  Future<void> _deleteMine() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _controller.deleteReport(_report.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _feedback = _controller.errorMessage ?? 'Gagal menghapus laporan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(_report.status);
    final localTime = _report.observedAt.toLocal();
    final hh = localTime.hour.toString().padLeft(2, '0');
    final mm = localTime.minute.toString().padLeft(2, '0');

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(_report.status),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Pukul $hh:$mm',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.gray600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: AppColors.gray600,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Genangan: ${_report.levelLabel}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.gray900,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _metaChip(Icons.trending_up_rounded,
                    'Tren: ${_trendLabel(_report.trend)}'),
                _metaChip(Icons.place_outlined,
                    'Titik: ${_spotLabel(_report.spotType)}'),
                if (_report.distanceM != null)
                  _metaChip(Icons.near_me_outlined,
                      'Jarak ~${_report.distanceM} m'),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.gray100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _countCol(
                    'Masih Ada',
                    _report.confirmations.stillThere,
                    AppColors.blue700,
                  ),
                  Container(width: 1, height: 28, color: AppColors.gray300),
                  _countCol(
                    'Sudah Surut',
                    _report.confirmations.receded,
                    AppColors.green700,
                  ),
                ],
              ),
            ),
            if (_feedback != null) ...[
              const SizedBox(height: 12),
              Text(
                _feedback!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blue700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_report.isMine)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _deleteMine,
                  icon: const Icon(Icons.delete_outline, color: AppColors.red700),
                  label: const Text(
                    'Hapus Laporan Saya',
                    style: TextStyle(color: AppColors.red700),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.red300),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed:
                          _busy ? null : () => _confirm('still_there'),
                      icon: const Icon(Icons.thumb_up_alt_outlined, size: 18),
                      label: const Text('Masih Ada'),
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _confirm('receded'),
                      icon: const Icon(Icons.water_damage_outlined, size: 18),
                      label: const Text('Sudah Surut'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.green700,
                        side: const BorderSide(color: AppColors.green700),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: PopupMenuButton<String>(
                  onSelected: _flag,
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                        value: 'wrong_info', child: Text('Info tidak akurat')),
                    PopupMenuItem(
                        value: 'abuse', child: Text('Konten tidak pantas')),
                    PopupMenuItem(
                        value: 'privacy', child: Text('Masalah privasi')),
                    PopupMenuItem(value: 'other', child: Text('Lainnya')),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      'Laporkan konten ini',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.gray600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.gray600),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 12.5, color: AppColors.gray700),
        ),
      ],
    );
  }

  Widget _countCol(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
        ),
      ],
    );
  }
}
