import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/service_locator.dart';
import '../../data/models/citizen_report_models.dart';
import '../controllers/report_controller.dart';

/// Screen showing the user's own submitted water reports with delete support (R-10).
class MyReportsScreen extends StatefulWidget {
  final ReportController? controller;

  const MyReportsScreen({super.key, this.controller});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  ReportController get _controller =>
      widget.controller ?? ServiceLocator.instance.reportController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.loadMine();
    });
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

  Future<void> _confirmAndDelete(CitizenReportItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Laporan?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Laporan "${item.levelLabel}" akan dihapus permanen beserta foto lampirannya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final ok = await _controller.deleteReport(item.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Laporan berhasil dihapus.'
                  : (_controller.errorMessage ?? 'Gagal menghapus laporan.'),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: const Text(
          'Laporan Air Saya',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.isLoadingMine && _controller.myReports.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2563EB)),
            );
          }

          if (_controller.myReports.isEmpty) {
            return RefreshIndicator(
              onRefresh: _controller.loadMine,
              child: ListView(
                padding: const EdgeInsets.all(32),
                children: const [
                  SizedBox(height: 80),
                  Icon(
                    Icons.water_drop_outlined,
                    size: 56,
                    color: AppColors.gray400,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Belum Ada Laporan Air',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gray800,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Laporan kondisi air yang Anda kirim akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.gray600,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _controller.loadMine,
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: _controller.myReports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = _controller.myReports[index];
                final statusColor = _statusColor(item.status);
                final localTime = item.observedAt.toLocal();
                final timeStr =
                    '${localTime.hour.toString().padLeft(2, '0')}:${localTime.minute.toString().padLeft(2, '0')}';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _statusLabel(item.status),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  timeStr,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.gray600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.levelLabel,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.gray900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Masih ada: ${item.confirmations.stillThere} • Sudah surut: ${item.confirmations.receded}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.gray600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus laporan',
                        onPressed: () => _confirmAndDelete(item),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.red700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
