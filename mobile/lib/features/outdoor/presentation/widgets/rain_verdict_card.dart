import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/models/outdoor_models.dart';

class RainVerdictCard extends StatelessWidget {
  final RainWindowData data;
  final ActivityProfileItem activity;

  const RainVerdictCard({
    super.key,
    required this.data,
    required this.activity,
  });

  @override
  Widget build(BuildContext context) {
    final style = _resolveStyle();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: style.bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: style.borderColor, width: 1.4),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: style.accentColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      style.title,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: style.accentColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      style.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF1E293B),
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFF64748B)),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Prakiraan sampai 60 menit. Hujan baru yang terbentuk mendadak tidak terbaca radar.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  _VerdictStyle _resolveStyle() {
    final fr = data.firstRain;
    switch (data.verdict) {
      case 'go':
        final h = data.durationMin + activity.bufferMin;
        return _VerdictStyle(
          title: 'Aman untuk ${activity.label} ${data.durationMin} menit',
          subtitle:
              'Tidak ada hujan terdeteksi bergerak ke lokasi Anda dalam $h menit.',
          bgColor: AppColors.green50,
          borderColor: AppColors.green500,
          accentColor: AppColors.green900,
          icon: Icons.check_circle_rounded,
        );
      case 'tight':
        final sub = fr != null
            ? 'Hujan diperkirakan ${fr.etaMinLow}–${fr.etaMinHigh} menit lagi.'
            : (data.officialWarning.active
                ? 'Peringatan dini resmi BMKG aktif di sekitar lokasi.'
                : 'Keyakinan rendah atau durasi melebihi jendela prakiraan 60 menit.');
        return _VerdictStyle(
          title: 'Mepet, hujan bisa datang sebelum selesai',
          subtitle: sub,
          bgColor: AppColors.yellow50,
          borderColor: AppColors.yellow700,
          accentColor: AppColors.yellow900,
          icon: Icons.warning_amber_rounded,
        );
      case 'wait':
        final sub = fr != null
            ? 'Hujan diperkirakan ${fr.etaMinLow}–${fr.etaMinHigh} menit lagi, sebelum aktivitas selesai.'
            : 'Hujan diperkirakan datang sebelum aktivitas selesai.';
        return _VerdictStyle(
          title: 'Sebaiknya tunda',
          subtitle: sub,
          bgColor: AppColors.red50,
          borderColor: AppColors.red300,
          accentColor: AppColors.red900,
          icon: Icons.umbrella_rounded,
        );
      case 'raining_now':
        final sub = data.clearAfterMin != null
            ? 'Perkirakan reda sekitar ${data.clearAfterMin} menit lagi.'
            : 'Belum terlihat kapan reda.';
        return _VerdictStyle(
          title: 'Sedang hujan di sekitar Anda',
          subtitle: sub,
          bgColor: AppColors.red50,
          borderColor: AppColors.red300,
          accentColor: AppColors.red900,
          icon: Icons.grain_rounded,
        );
      case 'unavailable':
      default:
        final extra = data.officialWarning.active &&
                data.officialWarning.headline != null
            ? ' ${data.officialWarning.headline}'
            : '';
        return _VerdictStyle(
          title: 'Data radar belum tersedia',
          subtitle: 'Coba lagi sebentar lagi.$extra',
          bgColor: AppColors.gray100,
          borderColor: AppColors.gray400,
          accentColor: AppColors.gray800,
          icon: Icons.cloud_off_rounded,
        );
    }
  }
}

class _VerdictStyle {
  final String title;
  final String subtitle;
  final Color bgColor;
  final Color borderColor;
  final Color accentColor;
  final IconData icon;

  const _VerdictStyle({
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.borderColor,
    required this.accentColor,
    required this.icon,
  });
}
