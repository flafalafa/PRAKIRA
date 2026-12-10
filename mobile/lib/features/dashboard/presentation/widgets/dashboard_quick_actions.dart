import 'package:flutter/material.dart';
import '../../../../app/router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/feature_flag_service.dart';

class DashboardQuickActions extends StatelessWidget {
  final VoidCallback? onAirQualityTap;
  final VoidCallback? onEarthquakeTap;
  final VoidCallback? onStormTap;
  final VoidCallback? onOutdoorTap;
  final FeatureFlagService? featureFlagService;

  const DashboardQuickActions({
    super.key,
    this.onAirQualityTap,
    this.onEarthquakeTap,
    this.onStormTap,
    this.onOutdoorTap,
    this.featureFlagService,
  });

  FeatureFlagService? _resolveFlagService() {
    if (featureFlagService != null) return featureFlagService;
    try {
      return ServiceLocator.instance.featureFlagService;
    } catch (_) {
      return null;
    }
  }

  void _showAirQualitySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _buildInfoSheet(
        ctx,
        icon: Icons.air_rounded,
        iconBg: const Color(0xFFE0F2FE),
        iconColor: const Color(0xFF0284C7),
        badgeText: 'Akan Rilis',
        badgeBg: const Color(0xFFE0F2FE),
        badgeColor: const Color(0xFF0369A1),
        title: 'Indeks Kualitas Udara (AQI)',
        subtitle: 'Pantauan Polusi Udara & Partikulat PM2.5',
        description:
            'PRAKIRA sedang mengembangkan integrasi sensor kualitas udara real-time untuk mengukur partikulat PM2.5, PM10, dan Indeks Standar Pencemar Udara (ISPU) di wilayah Jabodetabek. Anda akan mendapatkan rekomendasi masker dan panduan kesehatan otomatis saat kualitas udara memburuk.',
        checklist: [
          'Pengukuran real-time PM2.5 & PM10 per kelurahan',
          'Rekomendasi aktivitas luar ruang & masker medis',
          'Notifikasi peringatan dini polusi udara berbahaya',
        ],
      ),
    );
  }

  void _showEarthquakeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _buildInfoSheet(
        ctx,
        icon: Icons.vibration_rounded,
        iconBg: const Color(0xFFFEF3C7),
        iconColor: const Color(0xFFD97706),
        badgeText: 'Akan Rilis',
        badgeBg: const Color(0xFFFEF3C7),
        badgeColor: const Color(0xFFB45309),
        title: 'Pantauan Gempa Bumi',
        subtitle: 'Peringatan Dini Aktivitas Seismik Terkini',
        description:
            'Fitur ini menghubungkan PRAKIRA langsung ke jaringan seismograf terbuka BMKG untuk menyajikan informasi gempa bumi mutakhir (magnitudo, kedalaman pusat gempa, jarak ke lokasi rumah Anda, dan potensi tsunami) dalam hitungan detik.',
        checklist: [
          'Informasi gempa dirasakan M > 5.0 dalam hitungan detik',
          'Kalkulasi jarak episentrum gempa ke rumah Anda',
          'Status potensi tsunami & panduan mitigasi lindu',
        ],
      ),
    );
  }

  void _showStormSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _buildInfoSheet(
        ctx,
        icon: Icons.bolt_rounded,
        iconBg: const Color(0xFFF3E8FF),
        iconColor: const Color(0xFF7C3AED),
        badgeText: 'Akan Rilis',
        badgeBg: const Color(0xFFF3E8FF),
        badgeColor: const Color(0xFF6D28D9),
        title: 'Deteksi Badai & Petir',
        subtitle: 'Peringatan Awan Cumulonimbus & Kilat',
        description:
            'Memantau pergerakan badai konvektif lokal, pertumbuhan awan cumulonimbus (Cb), hembusan angin kencang (*downburst*), dan frekuensi sambaran kilat di sekitar perimeter rumah Anda sebelum hujan badai tiba.',
        checklist: [
          'Deteksi dini awan badai Cb penyebab hujan es & angin kencang',
          'Radius peringatan sambaran petir di sekitar tempat tinggal',
          'Panduan keamanan perlindungan peralatan elektronik rumah',
        ],
      ),
    );
  }

  Widget _buildInfoSheet(
    BuildContext context, {
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String badgeText,
    required Color badgeBg,
    required Color badgeColor,
    required String title,
    required String subtitle,
    required String description,
    required List<String> checklist,
  }) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 12, 24, bottomInset > 0 ? bottomInset + 16 : 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Header with Icon & Badge
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                splashRadius: 20,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 16),

          // Checklist highlights
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: checklist.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: Color(0xFF16A34A),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 22),

          // Action button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Mengerti',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 12,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'PEMANTAUAN LAINNYA',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                // 1. Kualitas Udara
                Expanded(
                  child: _buildActionButton(
                    context: context,
                    icon: Icons.air_rounded,
                    iconColor: const Color(0xFF0284C7),
                    bgColor: const Color(0xFFE0F2FE),
                    title: 'Udara (AQI)',
                    subtitle: 'Akan Rilis',
                    onTap: () {
                      onAirQualityTap?.call();
                      _showAirQualitySheet(context);
                    },
                  ),
                ),
                const SizedBox(width: 10),

                // 2. Gempa
                Expanded(
                  child: _buildActionButton(
                    context: context,
                    icon: Icons.vibration_rounded,
                    iconColor: const Color(0xFFD97706),
                    bgColor: const Color(0xFFFEF3C7),
                    title: 'Info Gempa',
                    subtitle: 'Akan Rilis',
                    onTap: () {
                      onEarthquakeTap?.call();
                      _showEarthquakeSheet(context);
                    },
                  ),
                ),
                const SizedBox(width: 10),

                // 3. Badai & Petir
                Expanded(
                  child: _buildActionButton(
                    context: context,
                    icon: Icons.bolt_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    bgColor: const Color(0xFFF3E8FF),
                    title: 'Badai & Petir',
                    subtitle: 'Akan Rilis',
                    onTap: () {
                      onStormTap?.call();
                      _showStormSheet(context);
                    },
                  ),
                ),
              ],
            ),
            if (_resolveFlagService() != null)
              ListenableBuilder(
                listenable: _resolveFlagService()!,
                builder: (context, _) {
                  if (!_resolveFlagService()!.isEnabled('outdoor_enabled')) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: _buildActionButton(
                        context: context,
                        icon: Icons.directions_run_rounded,
                        iconColor: const Color(0xFF059669),
                        bgColor: const Color(0xFFD1FAE5),
                        title: 'Kegiatan Outdoor',
                        subtitle: 'Jendela Hujan',
                        onTap: () {
                          if (onOutdoorTap != null) {
                            onOutdoorTap!();
                          } else {
                            Navigator.pushNamed(
                                context, AppRouter.outdoorHubRoute);
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

