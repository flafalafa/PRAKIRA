import 'package:flutter/material.dart';
import '../../../../core/services/emergency_alarm_service.dart';

class BpbdContact {
  final String region;
  final String shortName;
  final String primaryPhone;
  final String directPhone;
  final String waNumber;
  final String address;
  final String coverage;

  const BpbdContact({
    required this.region,
    required this.shortName,
    required this.primaryPhone,
    required this.directPhone,
    required this.waNumber,
    required this.address,
    required this.coverage,
  });
}

class BpbdCallBottomSheet extends StatefulWidget {
  const BpbdCallBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const BpbdCallBottomSheet(),
    );
  }

  @override
  State<BpbdCallBottomSheet> createState() => _BpbdCallBottomSheetState();
}

class _BpbdCallBottomSheetState extends State<BpbdCallBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  final EmergencyAlarmService _alarmService = EmergencyAlarmService();

  static const List<BpbdContact> _bpbdList = [
    BpbdContact(
      region: 'DKI Jakarta',
      shortName: 'BPBD Provinsi DKI Jakarta',
      primaryPhone: '112',
      directPhone: '0216344766',
      waNumber: '081318882112',
      address: 'Jl. K.H. Zainul Arifin No.71, Duri Pulo, Gambir, Jakarta Pusat 10130',
      coverage: 'Jakarta Pusat, Selatan, Timur, Barat, Utara & Kep. Seribu',
    ),
    BpbdContact(
      region: 'Kota Tangerang Selatan',
      shortName: 'BPBD Kota Tangsel',
      primaryPhone: '112',
      directPhone: '02175671515',
      waNumber: '081380201112',
      address: 'Jl. Raya Pamulang II No.78B, Benda Baru, Pamulang, Tangerang Selatan 15416',
      coverage: 'Serpong, BSD, Pamulang, Ciputat, Bintaro, Pondok Aren',
    ),
    BpbdContact(
      region: 'Kota Tangerang',
      shortName: 'BPBD Kota Tangerang',
      primaryPhone: '112',
      directPhone: '0215582144',
      waNumber: '08111500112',
      address: 'Jl. Raya Daan Mogot No.67, Sukarasa, Kec. Tangerang, Kota Tangerang 15112',
      coverage: 'Kota Tangerang, Ciledug, Cipondoh, Karawaci, Periuk',
    ),
    BpbdContact(
      region: 'Kabupaten Tangerang',
      shortName: 'BPBD Kab. Tangerang',
      primaryPhone: '112',
      directPhone: '0215984343',
      waNumber: '081212294343',
      address: 'Jl. Raya PLP - Curug KM 2, Kec. Curug, Kab. Tangerang',
      coverage: 'Curug, Cikupa, Balaraja, Kelapa Dua, Tigaraksa, Kosambi',
    ),
    BpbdContact(
      region: 'Kota Bogor',
      shortName: 'BPBD Kota Bogor',
      primaryPhone: '112',
      directPhone: '02517596006',
      waNumber: '088809112569',
      address: 'Jl. Pool Bina Marga No.2, Kayumanis, Tanah Sareal, Kota Bogor 16169',
      coverage: 'Kota Bogor, Katulampa, Sukasari, Tanah Sareal',
    ),
    BpbdContact(
      region: 'Kabupaten Bogor',
      shortName: 'BPBD Kab. Bogor',
      primaryPhone: '112',
      directPhone: '02187914800',
      waNumber: '081210109002',
      address: 'Jl. Raya Tegar Beriman No.1, Pakansari, Cibinong, Kab. Bogor 16915',
      coverage: 'Cibinong, Sentul, Bojonggede, Cileungsi, Puncak Hulu',
    ),
    BpbdContact(
      region: 'Kota Depok',
      shortName: 'BPBD Kota Depok',
      primaryPhone: '112',
      directPhone: '02177827280',
      waNumber: '08111255792',
      address: 'Jl. Boulevard Grand Depok City, Sukmajaya, Depok',
      coverage: 'Depok, Sawangan, Cimanggis, Beji, Pancoran Mas, Cinere',
    ),
    BpbdContact(
      region: 'Kota Bekasi',
      shortName: 'BPBD Kota Bekasi',
      primaryPhone: '112',
      directPhone: '02188950205',
      waNumber: '081283957877',
      address: 'Komplek Perkantoran Pemkot Bekasi, Jl. A. Yani No.1, Marga Jaya, Bekasi Selatan 17141',
      coverage: 'Bekasi Barat, Timur, Utara, Selatan, Rawalumbu, Pondok Gede',
    ),
    BpbdContact(
      region: 'Kabupaten Bekasi',
      shortName: 'BPBD Kab. Bekasi',
      primaryPhone: '112',
      directPhone: '02189970506',
      waNumber: '081219071900',
      address: 'Komplek Perkantoran Pemda Kab. Bekasi, Sukamahi, Cikarang Pusat 17530',
      coverage: 'Cikarang, Tambun, Babelan, Cibitung, Tarumajaya',
    ),
  ];

  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _callPhone(String phone) {
    _alarmService.dialPhoneNumber(phone);
  }

  void _sendWhatsApp(BpbdContact bpbd) {
    final message =
        'Halo ${bpbd.shortName}, saya warga pengguna aplikasi PRAKIRA ingin melaporkan/konfirmasi informasi potensi genangan/banjir di wilayah ${bpbd.region}.';
    _alarmService.openWhatsApp(number: bpbd.waNumber, message: message);
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _bpbdList.where((b) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return b.region.toLowerCase().contains(q) ||
          b.shortName.toLowerCase().contains(q) ||
          b.coverage.toLowerCase().contains(q);
    }).toList();

    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.phone_in_talk_rounded,
                    color: Color(0xFFDC2626),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Panggil Posko BPBD',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pilih posko BPBD daerah sesuai kebutuhan Anda',
                        style: TextStyle(
                          fontSize: 12.5,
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
          ),

          // Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Cari kota, kabupaten, atau kecamatan...',
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // BPBD List
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(context).padding.bottom + 24,
              ),
              itemCount: filteredList.length,
              separatorBuilder: (ctx, i) => const SizedBox(height: 12),
              itemBuilder: (ctx, index) {
                final bpbd = filteredList[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x040F172A),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Region Title + Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              bpbd.shortName,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              bpbd.region,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Coverage Areas
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              bpbd.coverage,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Action Buttons: 112, Direct Hotline, WhatsApp
                      Row(
                        children: [
                          // 112 Call (Free)
                          Expanded(
                            flex: 4,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFDC2626),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => _callPhone(bpbd.primaryPhone),
                              icon: const Icon(Icons.call_rounded, size: 16),
                              label: const Text(
                                'Call 112',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Direct Posko Phone
                          Expanded(
                            flex: 4,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF0F172A),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => _callPhone(bpbd.directPhone),
                              icon: const Icon(Icons.phone_forwarded_rounded, size: 15, color: Color(0xFF2563EB)),
                              label: const Text(
                                'Posko',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // WhatsApp
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFF25D366),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () => _sendWhatsApp(bpbd),
                            icon: const Icon(Icons.chat_bubble_rounded, size: 18),
                            tooltip: 'Chat WhatsApp Posko',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
