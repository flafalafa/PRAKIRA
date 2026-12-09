import 'package:flutter/material.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../areas/data/models/location_model.dart';

class AreaSelectorSheet extends StatefulWidget {
  final List<AreaModel> areas;
  final String selectedAreaId;
  final ValueChanged<AreaModel> onAreaSelected;
  final VoidCallback onUseGps;
  final String? currentRealLocationName;
  final bool isGpsActive;

  const AreaSelectorSheet({
    super.key,
    required this.areas,
    required this.selectedAreaId,
    required this.onAreaSelected,
    required this.onUseGps,
    this.currentRealLocationName,
    this.isGpsActive = false,
  });

  static List<AreaModel> get defaultJabodetabekAreas =>
      _AreaSelectorSheetState.defaultJabodetabekAreas;

  static Future<void> show({
    required BuildContext context,
    required List<AreaModel> areas,
    required String selectedAreaId,
    required ValueChanged<AreaModel> onAreaSelected,
    required VoidCallback onUseGps,
    String? currentRealLocationName,
    bool isGpsActive = false,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AreaSelectorSheet(
        areas: areas,
        selectedAreaId: selectedAreaId,
        onAreaSelected: onAreaSelected,
        onUseGps: onUseGps,
        currentRealLocationName: currentRealLocationName,
        isGpsActive: isGpsActive,
      ),
    );
  }

  @override
  State<AreaSelectorSheet> createState() => _AreaSelectorSheetState();
}

class _AreaSelectorSheetState extends State<AreaSelectorSheet> {
  String _searchQuery = '';
  final Set<String> _expandedRegionIds = {'btn'}; // Banten (Pilot area) default expanded

  // Master baseline integrated Jabodetabek flood areas
  static final List<AreaModel> defaultJabodetabekAreas = [
    // --- DKI JAKARTA ---
    AreaModel(
      areaId: 'area-1',
      areaName: 'Jakarta Pusat',
      areaCode: 'JKT-PST',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.1754,
        longitude: 106.8272,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Kota Administrasi Jakarta Pusat',
        district: 'Gambir',
        subdistrict: 'Kebon Kelapa',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-2',
      areaName: 'Jakarta Selatan',
      areaCode: 'JKT-SLT',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2615,
        longitude: 106.8106,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Kota Administrasi Jakarta Selatan',
        district: 'Kebayoran Baru',
        subdistrict: 'Melawai',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-kp-melayu',
      areaName: 'Kampung Melayu',
      areaCode: 'JKT-KPM',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2248,
        longitude: 106.8631,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Timur',
        district: 'Jatinegara',
        subdistrict: 'Kampung Melayu',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-bukit-duri',
      areaName: 'Bukit Duri',
      areaCode: 'JKT-BKD',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2201,
        longitude: 106.8584,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Selatan',
        district: 'Tebet',
        subdistrict: 'Bukit Duri',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-cawang',
      areaName: 'Cawang',
      areaCode: 'JKT-CWG',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2482,
        longitude: 106.8711,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Timur',
        district: 'Kramat Jati',
        subdistrict: 'Cawang',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-pluit',
      areaName: 'Pluit & Muara Baru',
      areaCode: 'JKT-PLT',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.1184,
        longitude: 106.7923,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Utara',
        district: 'Penjaringan',
        subdistrict: 'Pluit',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-kemang',
      areaName: 'Kemang & Bangka',
      areaCode: 'JKT-KMG',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2625,
        longitude: 106.8155,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Selatan',
        district: 'Mampang Prapatan',
        subdistrict: 'Bangka',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-cengkareng',
      areaName: 'Cengkareng Barat',
      areaCode: 'JKT-CKR',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.1528,
        longitude: 106.7335,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Barat',
        district: 'Cengkareng',
        subdistrict: 'Cengkareng Barat',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-kelapa-gading',
      areaName: 'Kelapa Gading Barat',
      areaCode: 'JKT-KLG',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.1554,
        longitude: 106.8998,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Utara',
        district: 'Kelapa Gading',
        subdistrict: 'Kelapa Gading Barat',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-cipinang-melayu',
      areaName: 'Cipinang Melayu',
      areaCode: 'JKT-CPM',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2458,
        longitude: 106.9075,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Timur',
        district: 'Makasar',
        subdistrict: 'Cipinang Melayu',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-rawajati',
      areaName: 'Rawajati',
      areaCode: 'JKT-RWJ',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2575,
        longitude: 106.8572,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'DKI Jakarta',
        city: 'Jakarta Selatan',
        district: 'Pancoran',
        subdistrict: 'Rawajati',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),

    // --- BANTEN (PILOT UTAMA PRAKIRA) ---
    AreaModel(
      areaId: 'area-pondok-kacang-prima',
      areaName: 'Pondok Kacang Prima (Tangsel)',
      areaCode: 'TGS-PKP',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2564,
        longitude: 106.6971,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'Banten',
        city: 'Kota Tangerang Selatan',
        district: 'Pondok Aren',
        subdistrict: 'Pondok Kacang Timur',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-tangerang',
      areaName: 'Periuk (Kali Sabi)',
      areaCode: 'TNG-PRK',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.1842,
        longitude: 106.5925,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'Banten',
        city: 'Kota Tangerang',
        district: 'Periuk',
        subdistrict: 'Periuk Jaya',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),

    // --- JAWA BARAT ---
    AreaModel(
      areaId: 'area-depok',
      areaName: 'Bantaran Ciliwung Depok',
      areaCode: 'DPK-CLW',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.4025,
        longitude: 106.8342,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'Jawa Barat',
        city: 'Kota Depok',
        district: 'Pancoran Mas',
        subdistrict: 'Depok',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    AreaModel(
      areaId: 'area-bekasi',
      areaName: 'Teluk Pucung (Kali Bekasi)',
      areaCode: 'BKS-TLK',
      status: AreaStatus.active,
      areaType: 'CITY',
      location: const LocationModel(
        latitude: -6.2167,
        longitude: 107.0028,
        timezone: 'Asia/Jakarta',
        country: 'Indonesia',
        province: 'Jawa Barat',
        city: 'Kota Bekasi',
        district: 'Bekasi Utara',
        subdistrict: 'Teluk Pucung',
      ),
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Auto expand region of selected area
    final currentRegion = _resolveRegionForId(widget.selectedAreaId);
    _expandedRegionIds.add(currentRegion);
  }

  String _resolveRegionForId(String areaId) {
    if (areaId.contains('pondok-kacang') || areaId.contains('tangerang')) {
      return 'btn';
    }
    if (areaId.contains('depok') || areaId.contains('bekasi')) {
      return 'jbr';
    }
    return 'jkt';
  }

  String _resolveRegion(AreaModel area) {
    final code = area.areaCode.toUpperCase();
    final name = area.areaName.toLowerCase();
    final prov = area.location?.province?.toLowerCase() ?? '';
    final city = area.location?.city?.toLowerCase() ?? '';

    if (prov.contains('banten') ||
        city.contains('tangerang') ||
        code.startsWith('TGS') ||
        code.startsWith('TNG') ||
        name.contains('pondok kacang') ||
        name.contains('tangsel') ||
        name.contains('periuk') ||
        name.contains('banten')) {
      return 'btn';
    }

    if (prov.contains('jawa barat') ||
        city.contains('depok') ||
        city.contains('bekasi') ||
        city.contains('bogor') ||
        code.startsWith('DPK') ||
        code.startsWith('BKS') ||
        code.startsWith('BGR') ||
        name.contains('depok') ||
        name.contains('bekasi') ||
        name.contains('ciliwung depok')) {
      return 'jbr';
    }

    return 'jkt';
  }

  String _getAreaSubtitle(AreaModel area) {
    final name = area.areaName.toLowerCase();
    final code = area.areaCode.toUpperCase();

    if (code == 'TGS-PKP' || name.contains('pondok kacang')) {
      return 'Kec. Pondok Aren • Sub-DAS Kali Serua (Elevasi 18 mdpl)';
    }
    if (code == 'TNG-PRK' || name.contains('periuk')) {
      return 'Kec. Periuk • Wilayah Rawan Luapan Kali Sabi';
    }
    if (code == 'DPK-CLW' || name.contains('depok')) {
      return 'Kec. Pancoran Mas • Pos Pantau Arus Tengah Ciliwung';
    }
    if (code == 'BKS-TLK' || name.contains('bekasi')) {
      return 'Kec. Bekasi Utara • Pertemuan Kali Cileungsi - Cikeas';
    }
    if (code == 'JKT-KPM' || name.contains('kampung melayu')) {
      return 'Kec. Jatinegara • Bantaran Luapan Kali Ciliwung';
    }
    if (code == 'JKT-BKD' || name.contains('bukit duri')) {
      return 'Kec. Tebet • Bantaran Ciliwung';
    }
    if (code == 'JKT-PLT' || name.contains('pluit')) {
      return 'Kec. Penjaringan • Kawasan Pasang Air Laut & Rob';
    }
    if (code == 'JKT-KMG' || name.contains('kemang')) {
      return 'Kec. Mampang Prapatan • Aliran Kali Krukut';
    }
    if (code == 'JKT-CKR' || name.contains('cengkareng')) {
      return 'Kec. Cengkareng • Aliran Kali Mookervaart';
    }
    if (code == 'JKT-KLG' || name.contains('kelapa gading')) {
      return 'Kec. Kelapa Gading • Sub-DAS Sunter';
    }
    if (code == 'JKT-CPM' || name.contains('cipinang')) {
      return 'Kec. Makasar • Aliran Kali Sunter';
    }
    if (code == 'JKT-RWJ' || name.contains('rawajati')) {
      return 'Kec. Pancoran • Bantaran Ciliwung';
    }

    final city = area.location?.city ?? '';
    final district = area.location?.district ?? '';
    if (city.isNotEmpty && district.isNotEmpty) {
      return '$city • Kec. $district';
    } else if (city.isNotEmpty) {
      return city;
    }
    return '${area.areaCode} • ${area.areaType.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    // Merge provided areas with baseline Jabodetabek to guarantee all pilot areas exist
    final mergedMap = <String, AreaModel>{};
    for (final a in widget.areas) {
      mergedMap[a.areaId] = a;
    }
    for (final def in defaultJabodetabekAreas) {
      if (!mergedMap.containsKey(def.areaId)) {
        mergedMap[def.areaId] = def;
      }
    }
    final allAreas = mergedMap.values.toList();

    // Filter by query
    final filtered = allAreas.where((a) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return a.areaName.toLowerCase().contains(q) ||
          a.areaCode.toLowerCase().contains(q) ||
          a.areaType.toLowerCase().contains(q) ||
          (a.location?.city?.toLowerCase().contains(q) ?? false) ||
          (a.location?.district?.toLowerCase().contains(q) ?? false) ||
          (a.location?.subdistrict?.toLowerCase().contains(q) ?? false) ||
          (a.location?.province?.toLowerCase().contains(q) ?? false);
    }).toList();

    // Group by Region
    final jktAreas = filtered.where((a) => _resolveRegion(a) == 'jkt').toList();
    final btnAreas = filtered.where((a) => _resolveRegion(a) == 'btn').toList();
    final jbrAreas = filtered.where((a) => _resolveRegion(a) == 'jbr').toList();

    // If searching, auto-expand any region that has matches
    final isSearching = _searchQuery.trim().isNotEmpty;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F0F172A),
            blurRadius: 30,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Wilayah Pantauan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Pilih per provinsi atau kota untuk pantauan banjir & AI',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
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

          // GPS — Aktifkan Lokasi Saat Ini (Real Jabodetabek Location)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                widget.onUseGps();
              },
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: widget.isGpsActive
                      ? const Color(0xFFF0FDF4)
                      : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: widget.isGpsActive
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFFBFDBFE),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: widget.isGpsActive
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.my_location_rounded,
                        color: widget.isGpsActive
                            ? const Color(0xFF16A34A)
                            : const Color(0xFF2563EB),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                widget.isGpsActive
                                    ? 'Lokasi Saat Ini Aktif'
                                    : 'Aktifkan Lokasi Saat Ini',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: widget.isGpsActive
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFF1D4ED8),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: widget.isGpsActive
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFF2563EB),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'JABODETABEK',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.currentRealLocationName != null &&
                                    widget.currentRealLocationName!.isNotEmpty
                                ? 'Terdeteksi: ${widget.currentRealLocationName} • Ketuk untuk perbarui GPS'
                                : 'Gunakan koordinat real Anda (OpenStreetMap) + referensi pantauan terdekat',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: widget.isGpsActive
                                  ? const Color(0xFF166534)
                                  : const Color(0xFF3B82F6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: widget.isGpsActive
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF2563EB),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 2),
            child: Row(
              children: [
                const Text(
                  'LOKASI TERSEDIA DI DATA PRAKIRA',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.7,
                  ),
                ),
                const Spacer(),
                Text(
                  '${allAreas.length} Titik',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ],
            ),
          ),

          // Search Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 6.0),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Cari kota, kelurahan, atau daerah aliran sungai...',
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8), size: 20),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFF2563EB)),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),

          const SizedBox(height: 6),

          // Region Groups & Areas List
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20.0,
                8.0,
                20.0,
                MediaQuery.of(context).padding.bottom + 24.0,
              ),
              children: [
                // 1. REGION: BANTEN (Kawasan Pilot Utama PRAKIRA)
                if (btnAreas.isNotEmpty)
                  _buildRegionGroupCard(
                    regionId: 'btn',
                    regionName: 'Banten',
                    subtitle: 'Kawasan Prioritas Uji Coba (Pondok Kacang Prima & Periuk)',
                    badgeText: 'Wilayah Pilot AI (${btnAreas.length} Titik)',
                    icon: Icons.water_drop_rounded,
                    accentColor: const Color(0xFF059669), // Emerald
                    badgeBgColor: const Color(0xFFDCFCE7),
                    badgeTextColor: const Color(0xFF166534),
                    areas: btnAreas,
                    isExpanded: isSearching || _expandedRegionIds.contains('btn'),
                    onToggle: () {
                      setState(() {
                        if (_expandedRegionIds.contains('btn')) {
                          _expandedRegionIds.remove('btn');
                        } else {
                          _expandedRegionIds.add('btn');
                        }
                      });
                    },
                  ),

                const SizedBox(height: 12),

                // 2. REGION: DKI JAKARTA
                if (jktAreas.isNotEmpty)
                  _buildRegionGroupCard(
                    regionId: 'jkt',
                    regionName: 'DKI Jakarta',
                    subtitle: 'Jakarta Pusat, Selatan, Timur, Barat & Utara',
                    badgeText: '${jktAreas.length} Wilayah Terpantau',
                    icon: Icons.apartment_rounded,
                    accentColor: const Color(0xFF2563EB), // Blue
                    badgeBgColor: const Color(0xFFEFF6FF),
                    badgeTextColor: const Color(0xFF1D4ED8),
                    areas: jktAreas,
                    isExpanded: isSearching || _expandedRegionIds.contains('jkt'),
                    onToggle: () {
                      setState(() {
                        if (_expandedRegionIds.contains('jkt')) {
                          _expandedRegionIds.remove('jkt');
                        } else {
                          _expandedRegionIds.add('jkt');
                        }
                      });
                    },
                  ),

                const SizedBox(height: 12),

                // 3. REGION: JAWA BARAT
                if (jbrAreas.isNotEmpty)
                  _buildRegionGroupCard(
                    regionId: 'jbr',
                    regionName: 'Jawa Barat',
                    subtitle: 'Depok & Bekasi (Aliran Sungai Hulu ke Hilir)',
                    badgeText: '${jbrAreas.length} Wilayah Aliran Hulu',
                    icon: Icons.landscape_rounded,
                    accentColor: const Color(0xFFD97706), // Amber
                    badgeBgColor: const Color(0xFFFEF3C7),
                    badgeTextColor: const Color(0xFF92400E),
                    areas: jbrAreas,
                    isExpanded: isSearching || _expandedRegionIds.contains('jbr'),
                    onToggle: () {
                      setState(() {
                        if (_expandedRegionIds.contains('jbr')) {
                          _expandedRegionIds.remove('jbr');
                        } else {
                          _expandedRegionIds.add('jbr');
                        }
                      });
                    },
                  ),

                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            'Tidak ada wilayah yang cocok dengan "$_searchQuery"',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionGroupCard({
    required String regionId,
    required String regionName,
    required String subtitle,
    required String badgeText,
    required IconData icon,
    required Color accentColor,
    required Color badgeBgColor,
    required Color badgeTextColor,
    required List<AreaModel> areas,
    required bool isExpanded,
    required VoidCallback onToggle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isExpanded ? accentColor.withValues(alpha: 0.4) : const Color(0xFFE2E8F0),
          width: isExpanded ? 1.5 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row (Clickable to Expand/Collapse)
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accentColor, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              regionName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: badgeBgColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: badgeTextColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF64748B),
                    size: 24,
                  ),
                ],
              ),
            ),
          ),

          // Expanded Child Areas List
          if (isExpanded) ...[
            const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12.0),
              itemCount: areas.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final area = areas[index];
                final bool isSelected = area.areaId == widget.selectedAreaId ||
                    (widget.selectedAreaId.isEmpty && index == 0 && regionId == 'jkt');
                final bool isPilot = area.areaId == 'area-pondok-kacang-prima' ||
                    area.areaName.toLowerCase().contains('pondok kacang');

                return InkWell(
                  onTap: () {
                    widget.onAreaSelected(area);
                    Navigator.pop(context);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFF0FDF4)
                          : (isPilot ? const Color(0xFFF8FAFC) : Colors.white),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF86EFAC)
                            : (isPilot ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0)),
                        width: isSelected ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFDCFCE7)
                                : (isPilot
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFEFF6FF)),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isPilot ? Icons.verified_rounded : Icons.location_on,
                            color: isSelected || isPilot
                                ? const Color(0xFF16A34A)
                                : const Color(0xFF2563EB),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      area.areaName,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  if (isPilot) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF16A34A),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'PILOT UJI COBA',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _getAreaSubtitle(area),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF10B981),
                            size: 22,
                          )
                        else
                          const Icon(
                            Icons.chevron_right,
                            color: Color(0xFFCBD5E1),
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
