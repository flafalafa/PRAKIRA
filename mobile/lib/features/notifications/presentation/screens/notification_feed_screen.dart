import 'package:flutter/material.dart';

class NotificationFeedScreen extends StatefulWidget {
  const NotificationFeedScreen({super.key});

  @override
  State<NotificationFeedScreen> createState() => _NotificationFeedScreenState();
}

class _NotificationFeedScreenState extends State<NotificationFeedScreen> {
  String _selectedFilter = 'Semua';

  final List<Map<String, dynamic>> _alerts = [
    {
      'id': 'notif-1',
      'title': 'Siaga 3: Kenaikan Debit Air Manggarai',
      'message':
          'Tinggi air Pintu Air Manggarai mencapai 620 cm (Tren Naik). Warga bantaran kali dihimbau waspada genangan.',
      'time': '12 mnt yang lalu',
      'type': 'danger',
      'tag': 'SIAGA 3',
      'area': 'Tebet & Manggarai',
    },
    {
      'id': 'notif-2',
      'title': 'Peringatan Hujan Lebat 1 Jam ke Depan',
      'message':
          'BMKG mendeteksi awan konvektif intensif di wilayah Tangerang Selatan & Jakarta Selatan. Curah hujan diperkirakan >15 mm/jam.',
      'time': '35 mnt yang lalu',
      'type': 'warning',
      'tag': 'WASPADA',
      'area': 'Bintaro & Jaksel',
    },
    {
      'id': 'notif-3',
      'title': 'Debit Air Pos Pesanggrahan Stabil',
      'message':
          'Ketinggian air terpantau 110 cm (Normal/Stabil). Prediksi aliran sungai menuju kawasan Bintaro Jaya aman terkendali.',
      'time': '1 jam yang lalu',
      'type': 'safe',
      'tag': 'NORMAL',
      'area': 'Bintaro Jaya',
    },
    {
      'id': 'notif-4',
      'title': 'Update Pos Pantau Katulampa (Bogor)',
      'message':
          'Ketinggian muka air Bendung Katulampa normal di angka 80 cm. Debit aliran Sungai Ciliwung menuju hilir lancar.',
      'time': '2 jam yang lalu',
      'type': 'info',
      'tag': 'INFO SENSOR',
      'area': 'Bogor Timur',
    },
    {
      'id': 'notif-5',
      'title': 'Kesiapsiagaan Pompa Pasar Ikan & Pluit',
      'message':
          'Unit pompa stasioner Pasar Ikan beroperasi optimal dalam mengantisipasi pasang air laut pasang (rob).',
      'time': '3 jam yang lalu',
      'type': 'info',
      'tag': 'INFO POMPA',
      'area': 'Pluit & Muara Baru',
    },
  ];

  List<Map<String, dynamic>> get _filteredAlerts {
    if (_selectedFilter == 'Peringatan') {
      return _alerts
          .where((a) => a['type'] == 'danger' || a['type'] == 'warning')
          .toList();
    }
    if (_selectedFilter == 'Info Sensor') {
      return _alerts
          .where((a) => a['type'] == 'info' || a['type'] == 'safe')
          .toList();
    }
    return _alerts;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredAlerts;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifikasi & Peringatan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
                letterSpacing: -0.3,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Informasi telemetri & siaga banjir Jabodetabek',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Filter Chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
            color: Colors.white,
            child: Row(
              children: [
                _buildFilterChip('Semua'),
                const SizedBox(width: 8),
                _buildFilterChip('Peringatan'),
                const SizedBox(width: 8),
                _buildFilterChip('Info Sensor'),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // List of notifications
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(20.0),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = filtered[index];
                return _buildAlertCard(item);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildAlertCard(Map<String, dynamic> item) {
    Color tagBg;
    Color tagColor;
    IconData icon;
    Color iconBg;

    switch (item['type']) {
      case 'danger':
        tagBg = const Color(0xFFFEE2E2);
        tagColor = const Color(0xFFDC2626);
        icon = Icons.warning_rounded;
        iconBg = const Color(0xFFFEE2E2);
        break;
      case 'warning':
        tagBg = const Color(0xFFFFEDD5);
        tagColor = const Color(0xFFEA580C);
        icon = Icons.bolt_rounded;
        iconBg = const Color(0xFFFFEDD5);
        break;
      case 'safe':
        tagBg = const Color(0xFFDCFCE7);
        tagColor = const Color(0xFF16A34A);
        icon = Icons.check_circle_rounded;
        iconBg = const Color(0xFFDCFCE7);
        break;
      default:
        tagBg = const Color(0xFFEFF6FF);
        tagColor = const Color(0xFF2563EB);
        icon = Icons.info_rounded;
        iconBg = const Color(0xFFEFF6FF);
    }

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x040F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: tagColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['area'],
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.3,
                      ),
                    ),
                    Text(
                      item['title'],
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tagBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item['tag'],
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: tagColor,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item['message'],
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.access_time_rounded,
                  size: 13, color: Color(0xFF94A3B8)),
              const SizedBox(width: 4),
              Text(
                item['time'],
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
