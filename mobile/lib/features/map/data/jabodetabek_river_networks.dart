import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum RiverStatusTier {
  normal,
  waspada,
  siaga,
  bahaya,
}

class RiverPath {
  final String id;
  final String name;
  final List<LatLng> coordinates;
  final bool hasMonitoringStation;
  final String stationName;
  final RiverStatusTier statusTier;
  final String aiStatusSummary;
  final int aiConfidencePercent;
  final double estimatedDischargeM3;
  final String transitTime;
  final Color color;
  final Color glowColor;
  final double width;

  const RiverPath({
    required this.id,
    required this.name,
    required this.coordinates,
    required this.hasMonitoringStation,
    required this.stationName,
    this.statusTier = RiverStatusTier.normal,
    required this.aiStatusSummary,
    this.aiConfidencePercent = 92,
    this.estimatedDischargeM3 = 1.0,
    required this.transitTime,
    required this.color,
    required this.glowColor,
    this.width = 3.8,
  });

  bool get isAiEngineOnly => !hasMonitoringStation;

  String get tierLabel {
    switch (statusTier) {
      case RiverStatusTier.normal:
        return 'Normal';
      case RiverStatusTier.waspada:
        return 'Waspada (Siaga 3)';
      case RiverStatusTier.siaga:
        return 'Siaga (Siaga 2)';
      case RiverStatusTier.bahaya:
        return 'Bahaya (Siaga 1)';
    }
  }

  Color get tierColor {
    switch (statusTier) {
      case RiverStatusTier.normal:
        return const Color(0xFF16A34A); // Emerald
      case RiverStatusTier.waspada:
        return const Color(0xFFEAB308); // Yellow
      case RiverStatusTier.siaga:
        return const Color(0xFFF97316); // Orange
      case RiverStatusTier.bahaya:
        return const Color(0xFFEF4444); // Red
    }
  }
}

class JabodetabekRiverNetworks {
  static List<RiverPath> getAllRivers() {
    return [
      // =========================================================================
      // KELOMPOK A: SUNGAI DENGAN POS PANTAU FISIK TELEMETRI (BBWSCC / DINAS SDA)
      // =========================================================================

      // 1. Sungai Ciliwung (Hulu Gadog -> Katulampa -> Depok -> Manggarai -> Pasar Ikan)
      const RiverPath(
        id: 'ciliwung',
        name: 'Sungai Ciliwung',
        hasMonitoringStation: true,
        stationName: 'Pos Katulampa, Depok, Manggarai & Pasar Ikan',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'TMA Katulampa 30 cm (Normal). Aliran air hulu menuju hilir lancar.',
        aiConfidencePercent: 96,
        estimatedDischargeM3: 4.8,
        transitTime: '~9-11 jam ke Manggarai',
        coordinates: [
          LatLng(-6.6600, 106.8600), // Cisarua Puncak
          LatLng(-6.6450, 106.8450), // Gadog
          LatLng(-6.6322, 106.8378), // Bendung Katulampa
          LatLng(-6.5820, 106.8280), // Sukaraja
          LatLng(-6.5250, 106.8200), // Cibinong
          LatLng(-6.4650, 106.8250), // Pondok Rajeg
          LatLng(-6.4025, 106.8306), // Pos Depok
          LatLng(-6.3450, 106.8380), // Lenteng Agung
          LatLng(-6.2900, 106.8520), // Pasar Minggu / Kalibata
          LatLng(-6.2450, 106.8620), // MT Haryono
          LatLng(-6.2078, 106.8486), // Pintu Air Manggarai
          LatLng(-6.1850, 106.8420), // Gondangdia / Salemba
          LatLng(-6.1680, 106.8300), // Istiqlal / Harmoni
          LatLng(-6.1420, 106.8150), // Gajah Mada / Kota
          LatLng(-6.1264, 106.8086), // Pos Pasar Ikan / Muara Baru
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 4.0,
      ),

      // 2. Kali Pesanggrahan (Sawangan -> Pamulang -> Ciputat -> Kebayoran Lama)
      const RiverPath(
        id: 'pesanggrahan',
        name: 'Kali Pesanggrahan',
        hasMonitoringStation: true,
        stationName: 'Pos Pantau Sawangan & Pos Pengayoman',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'TMA Sawangan 75 cm (Normal). Potensi limpasan terendah ke permukiman.',
        aiConfidencePercent: 93,
        estimatedDischargeM3: 1.8,
        transitTime: '~4-5 jam ke Kebayoran',
        coordinates: [
          LatLng(-6.4150, 106.7550), // Bedahan Sawangan Hulu
          LatLng(-6.3850, 106.7520), // Sawangan
          LatLng(-6.3350, 106.7580), // Cinere / Limo
          LatLng(-6.2950, 106.7620), // Lebak Bulus
          LatLng(-6.2550, 106.7650), // Kebayoran Lama / Cipulir
          LatLng(-6.2100, 106.7580), // Pos Pengayoman
          LatLng(-6.1750, 106.7550), // Kedoya Selatan
          LatLng(-6.1550, 106.7480), // Daan Mogot
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 3.5,
      ),

      // 3. Sungai Cisadane (Bogor -> Serpong -> Pintu Air 10 Tangerang)
      const RiverPath(
        id: 'cisadane',
        name: 'Sungai Cisadane',
        hasMonitoringStation: true,
        stationName: 'Pos Empang, Pos Serpong & Pintu Air 10',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'Debit Pintu Air 10 terpantau 85 m³/dtk (Ambang Normal). Aliran ke laut stabil.',
        aiConfidencePercent: 95,
        estimatedDischargeM3: 3.2,
        transitTime: '~6 jam ke Tangerang Kota',
        coordinates: [
          LatLng(-6.6200, 106.7850), // Empang Bogor
          LatLng(-6.5500, 106.7300), // Ciampea
          LatLng(-6.4500, 106.6900), // Rumpin
          LatLng(-6.3500, 106.6600), // Cisauk
          LatLng(-6.3050, 106.6500), // Serpong
          LatLng(-6.2350, 106.6350), // Cikokol Tangerang
          LatLng(-6.1650, 106.6350), // Pintu Air 10 Tangerang
          LatLng(-6.0850, 106.6380), // Teluknaga
          LatLng(-6.0250, 106.6450), // Tanjung Burung / Muara
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 4.2,
      ),

      // 4. Kali Angke & Cengkareng Drain
      const RiverPath(
        id: 'angke',
        name: 'Kali Angke & Cengkareng Drain',
        hasMonitoringStation: true,
        stationName: 'Pos Angke Hulu & Pintu Air Cengkareng Drain',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'TMA Angke Hulu 80 cm (Normal). Muara Cengkareng Drain beroperasi optimal.',
        aiConfidencePercent: 91,
        estimatedDischargeM3: 1.5,
        transitTime: '~3 jam ke Cengkareng',
        coordinates: [
          LatLng(-6.3650, 106.7150), // Pamulang Barat
          LatLng(-6.3050, 106.7180), // Jombang Ciputat
          LatLng(-6.2450, 106.7200), // Bintaro Sektor 9
          LatLng(-6.1950, 106.7350), // Pos Angke Hulu
          LatLng(-6.1620, 106.7380), // Cengkareng
          LatLng(-6.1250, 106.7320), // Cengkareng Drain
          LatLng(-6.0950, 106.7350), // Pantai Indah Kapuk
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 3.6,
      ),

      // 5. Sungai Sunter (Pondok Ranggon -> Cipinang Melayu -> Pulomas -> Sunter)
      const RiverPath(
        id: 'sunter',
        name: 'Sungai Sunter',
        hasMonitoringStation: true,
        stationName: 'Pos Sunter Hulu & Pintu Air Pulomas',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'TMA Sunter Hulu 95 cm (Normal). Pompa waduk Sunter Selatan siaga.',
        aiConfidencePercent: 94,
        estimatedDischargeM3: 2.1,
        transitTime: '~2.5 jam ke Danau Sunter',
        coordinates: [
          LatLng(-6.3400, 106.9150), // Pondok Ranggon
          LatLng(-6.2800, 106.9050), // Sunter Hulu
          LatLng(-6.2350, 106.8920), // Cipinang Melayu
          LatLng(-6.1950, 106.8880), // Pulomas
          LatLng(-6.1550, 106.8850), // Danau Sunter
          LatLng(-6.1150, 106.8850), // Muara Sunter Tanjung Priok
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 3.5,
      ),

      // 6. Kali Bekasi (Hulu Cileungsi/Cikeas -> Pintu Air Prisdo)
      const RiverPath(
        id: 'bekasi',
        name: 'Kali Bekasi (Cileungsi - Cikeas)',
        hasMonitoringStation: true,
        stationName: 'Pos Cileungsi, Pos Cikeas & Bendung Bekasi (Prisdo)',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'Pertemuan Cileungsi-Cikeas terpantau normal. Debit Bendung Prisdo 45 m³/dtk.',
        aiConfidencePercent: 92,
        estimatedDischargeM3: 2.9,
        transitTime: '~3-4 jam ke Kota Bekasi',
        coordinates: [
          LatLng(-6.4250, 106.9650), // Cileungsi Hulu
          LatLng(-6.3650, 106.9680), // Pertemuan P2C
          LatLng(-6.2850, 106.9850), // Jatiasih
          LatLng(-6.2420, 106.9980), // Bendung Prisdo Bekasi
          LatLng(-6.1850, 107.0120), // Tambun Utara
          LatLng(-6.1200, 107.0350), // Babelan / Laut Jawa
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 3.8,
      ),

      // 7. Kali Cakung & Cakung Drain
      const RiverPath(
        id: 'cakung',
        name: 'Kali Cakung & Cakung Drain',
        hasMonitoringStation: true,
        stationName: 'Pos Pantau Cakung Drain',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'Elevasi air 65 cm (Normal). Jalur pembuangan kanal timur mengalir lancar.',
        aiConfidencePercent: 90,
        estimatedDischargeM3: 1.2,
        transitTime: '~2 jam ke Muara Marunda',
        coordinates: [
          LatLng(-6.2750, 106.9450), // Pondok Gede
          LatLng(-6.2250, 106.9480), // Klender
          LatLng(-6.1850, 106.9520), // Cakung Drain
          LatLng(-6.1420, 106.9550), // Rorotan
          LatLng(-6.1050, 106.9580), // Muara Marunda
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 3.4,
      ),

      // =========================================================================
      // KELOMPOK B: SUNGAI MIKRO TANPA POS FISIK (MONITORING PENUH ENGINE AI PRAKIRA)
      // =========================================================================

      // 8. Kali Serua (Kawasan Pilot: Pondok Kacang Prima, Tangsel)
      const RiverPath(
        id: 'serua',
        name: 'Kali Serua (Kawasan Pilot PKP)',
        hasMonitoringStation: false,
        stationName: 'Tanpa Pos Fisik • Full Engine AI PRAKIRA',
        statusTier: RiverStatusTier.waspada, // Flagging AI
        aiStatusSummary: 'FLAGGING AI PRAKIRA: Cekungan topografi mikro elevasi 18 mdpl mendeteksi potensi genangan jika hujan lebat > 40 mm/jam.',
        aiConfidencePercent: 95,
        estimatedDischargeM3: 1.0,
        transitTime: '~15-20 menit limpasan lokal',
        coordinates: [
          LatLng(-6.3250, 106.7080), // Ciater Serua Hulu
          LatLng(-6.2850, 106.7050), // Bukit Indah Pamulang
          LatLng(-6.2550, 106.7030), // Pondok Aren
          LatLng(-6.2365, 106.7020), // Kawasan Pilot: Pondok Kacang Prima
          LatLng(-6.2220, 106.7010), // Tajur Ciledug
          LatLng(-6.2100, 106.7150), // Masuk Sub-DAS Angke
        ],
        color: Color(0xFFF59E0B), // Flagging Waspada (Amber)
        glowColor: Color(0x55F59E0B),
        width: 3.8,
      ),

      // 9. Kali Krukut (Depok -> Jagakarsa -> Kemang -> Bendungan Hilir)
      const RiverPath(
        id: 'krukut',
        name: 'Kali Krukut',
        hasMonitoringStation: false,
        stationName: 'Tanpa Pos Fisik • Full Engine AI PRAKIRA',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'Kalkulasi radar satelit & sensor presipitasi mencatat curah hujan hulu normal.',
        aiConfidencePercent: 92,
        estimatedDischargeM3: 1.4,
        transitTime: '~45 menit ke Kemang',
        coordinates: [
          LatLng(-6.3850, 106.8050), // Tanah Baru Depok
          LatLng(-6.3350, 106.8120), // Ciganjur
          LatLng(-6.2850, 106.8150), // Kemang Raya
          LatLng(-6.2420, 106.8180), // Petogogan
          LatLng(-6.2120, 106.8200), // Bendungan Hilir
          LatLng(-6.1850, 106.8220), // Cideng
        ],
        color: Color(0xFF6366F1), // Neon Indigo (Engine AI)
        glowColor: Color(0x446366F1),
        width: 3.2,
      ),

      // 10. Kali Buaran (Jatiwaringin -> Pondok Bambu -> Penggilingan)
      const RiverPath(
        id: 'buaran',
        name: 'Kali Buaran',
        hasMonitoringStation: false,
        stationName: 'Tanpa Pos Fisik • Full Engine AI PRAKIRA',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'Estimasi debit normal 0.9 m³/dtk. Belum terdeteksi backwater dari Kanal Timur.',
        aiConfidencePercent: 89,
        estimatedDischargeM3: 0.9,
        transitTime: '~30 menit ke Duren Sawit',
        coordinates: [
          LatLng(-6.2820, 106.9150), // Jatiwaringin
          LatLng(-6.2450, 106.9120), // Pondok Bambu
          LatLng(-6.2150, 106.9200), // Raden Inten / Duren Sawit
          LatLng(-6.1850, 106.9280), // Penggilingan
          LatLng(-6.1520, 106.9350), // Masuk KBT
        ],
        color: Color(0xFF6366F1), // Neon Indigo (Engine AI)
        glowColor: Color(0x446366F1),
        width: 3.0,
      ),

      // 11. Kali Grogol (Sawangan -> Cilandak -> Palmerah -> Grogol)
      const RiverPath(
        id: 'grogol',
        name: 'Kali Grogol',
        hasMonitoringStation: false,
        stationName: 'Tanpa Pos Fisik • Full Engine AI PRAKIRA',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'Aliran normal. Tidak terdeteksi hambatan drainase di saluran arteri barat.',
        aiConfidencePercent: 91,
        estimatedDischargeM3: 1.1,
        transitTime: '~40 menit ke Palmerah',
        coordinates: [
          LatLng(-6.3250, 106.7850), // Pondok Labu
          LatLng(-6.2750, 106.7880), // Radio Dalam
          LatLng(-6.2350, 106.7920), // Senayan City
          LatLng(-6.1950, 106.7900), // Palmerah
          LatLng(-6.1620, 106.7880), // Grogol Muara
        ],
        color: Color(0xFF6366F1), // Neon Indigo (Engine AI)
        glowColor: Color(0x446366F1),
        width: 3.1,
      ),

      // 12. Kali Mookervaart (Batuceper -> Kalideres -> Pesing)
      const RiverPath(
        id: 'mookervaart',
        name: 'Kali Mookervaart',
        hasMonitoringStation: true,
        stationName: 'Pos Pintu Air Cengkareng / Pos Batuceper',
        statusTier: RiverStatusTier.normal,
        aiStatusSummary: 'Kapasitas tampung kanal terisi 35%. Status siaga aman terkendali.',
        aiConfidencePercent: 93,
        estimatedDischargeM3: 1.6,
        transitTime: '~1 jam ke Pesing',
        coordinates: [
          LatLng(-6.1750, 106.6550), // Batuceper
          LatLng(-6.1620, 106.6950), // Kalideres
          LatLng(-6.1550, 106.7350), // Rawa Buaya
          LatLng(-6.1520, 106.7680), // Pesing
        ],
        color: Color(0xFF0284C7),
        glowColor: Color(0x330284C7),
        width: 3.4,
      ),
    ];
  }
}
