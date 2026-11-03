import 'package:flutter/material.dart';

class RiverMapLegendSheet extends StatelessWidget {
  const RiverMapLegendSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RiverMapLegendSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 16, 24, bottomInset > 0 ? bottomInset + 16 : 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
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
              const SizedBox(height: 18),

              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF2563EB), size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Legenda Peta Hidrologi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'Standar Ambang Batas BPBD & Engine AI PRAKIRA',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 1. Tipe Pengawasan Sungai (Pos Fisik vs Engine AI)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TIPE PENGAWASAN ALIRAN SUNGAI',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0284C7),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Garis Solid: Sungai dengan Pos Fisik BBWSCC (7 Jalur)',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Garis Ungu/Kuning: Blind Spot Dimonitor Penuh Engine AI (5 Jalur)',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4 Tiers matching exactly the Home Screen Popup
              _buildTierCard(
                color: const Color(0xFF16A34A),
                bgLight: const Color(0xFFF0FDF4),
                title: 'NORMAL (AMAN)',
                subtitle: 'Debit & Tinggi Muka Air Terpantau Normal',
                description:
                    'Tinggi muka air berada jauh di bawah bibir tanggul. Aliran sungai lancar dan tidak ada risiko luapan ke pemukiman warga.',
                actionGuide: 'Aktivitas normal. Pantau prakiraan cuaca secara berkala.',
              ),
              const SizedBox(height: 10),

              _buildTierCard(
                color: const Color(0xFFD97706),
                bgLight: const Color(0xFFFFFBEB),
                title: 'SIAGA III (WASPADA)',
                subtitle: 'Kenaikan Signifikan di Pos Hulu / Prediksi AI',
                description:
                    'Debit air mulai mengalami peningkatan akibat hujan lebat di hulu. Engine AI mendeteksi potensi genangan di titik cekungan.',
                actionGuide: 'Warga di bantaran sungai mulai bersiap dan memindahkan kendaraan ke tempat tinggi.',
              ),
              const SizedBox(height: 10),

              _buildTierCard(
                color: const Color(0xFFEA580C),
                bgLight: const Color(0xFFFFF7ED),
                title: 'SIAGA II (KRITIS)',
                subtitle: 'Muka Air Mendekati Ambang Batas Bahaya',
                description:
                    'Ketinggian air mendekati bibir tanggul. Potensi luapan dan genangan air dalam 1-2 jam ke depan di titik rendah.',
                actionGuide: 'Amankan dokumen & barang elektronik. Siapkan tas siaga bencana keluarga.',
              ),
              const SizedBox(height: 10),

              _buildTierCard(
                color: const Color(0xFFDC2626),
                bgLight: const Color(0xFFFEF2F2),
                title: 'SIAGA I (BAHAYA / AWAS)',
                subtitle: 'Tanggul Terlampaui & Air Meluap',
                description:
                    'Ambang batas kritis terlampaui. Air telah meluap masuk ke kawasan permukiman dengan arus kuat.',
                actionGuide: 'Putuskan aliran listrik utama. Segera lakukan evakuasi mandiri ke titik kumpul aman.',
              ),
              const SizedBox(height: 20),

              // Bottom Button with safe elevation
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Tutup Legenda', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTierCard({
    required Color color,
    required Color bgLight,
    required String title,
    required String subtitle,
    required String description,
    required String actionGuide,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: color,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.directions_run_rounded, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  actionGuide,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
