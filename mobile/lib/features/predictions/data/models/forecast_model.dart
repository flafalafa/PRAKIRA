import 'package:flutter/material.dart';
import 'prediction_model.dart';

enum WarningLevelTier {
  rendah,
  waspada,
  bahaya,
}

class FloodWarningLevelInfo {
  final WarningLevelTier tier;
  final String label;
  final String siagaBadge;
  final Color primaryColor;
  final Color backgroundColor;
  final Color borderColor;
  final String etaText;
  final String depthEstimateText;
  final String headline;
  final String description;
  final List<String> actionChecklist;
  final double riskScore;
  final bool isEvacuate;

  const FloodWarningLevelInfo({
    required this.tier,
    required this.label,
    required this.siagaBadge,
    required this.primaryColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.etaText,
    required this.depthEstimateText,
    required this.headline,
    required this.description,
    required this.actionChecklist,
    required this.riskScore,
    this.isEvacuate = false,
  });

  static FloodWarningLevelInfo fromTier(WarningLevelTier tier) {
    switch (tier) {
      case WarningLevelTier.rendah:
        return const FloodWarningLevelInfo(
          tier: WarningLevelTier.rendah,
          label: 'Rendah (Kondisi Aman)',
          siagaBadge: 'SIAGA 3 • NORMAL',
          primaryColor: Color(0xFF10B981), // Emerald 500
          backgroundColor: Color(0xFFF0FDF4),
          borderColor: Color(0xFFBBF7D0),
          etaText: 'Aman (Tidak Ada Ancaman)',
          depthEstimateText: '0 cm (Normal)',
          headline: 'Aliran Sungai & Drainase Normal',
          description:
              'Tidak ada indikasi genangan atau ancaman banjir dalam kurun 24 jam ke depan. Sistem terus memantau sensor radar & TMA.',
          riskScore: 12.0,
          isEvacuate: false,
          actionChecklist: [
            'Pantau prakiraan cuaca berkala di aplikasi PRAKIRA',
            'Pastikan saluran air depan rumah bebas dari sampah',
            'Kondisi aktivitas warga dapat berlangsung normal',
          ],
        );
      case WarningLevelTier.waspada:
        return const FloodWarningLevelInfo(
          tier: WarningLevelTier.waspada,
          label: 'Peringatan Waspada',
          siagaBadge: 'SIAGA 2 • WASPADA',
          primaryColor: Color(0xFFF59E0B), // Amber 500
          backgroundColor: Color(0xFFFFFBEB),
          borderColor: Color(0xFFFDE68A),
          etaText: 'Potensi Genangan: 3 - 5 Jam',
          depthEstimateText: '15 - 35 cm',
          headline: 'Potensi Genangan di Titik Cekungan',
          description:
              'Curah hujan lebat di hulu menyebabkan tinggi muka air sungai meningkat mendekati ambang batas aman. Siapkan antisipasi awal.',
          riskScore: 54.5,
          isEvacuate: false,
          actionChecklist: [
            'Pindahkan peralatan elektronik ke tempat lebih tinggi',
            'Amankan stop kontak bagian bawah dan matikan MCB jika air masuk',
            'Pindahkan kendaraan ke dataran yang lebih tinggi',
            'Siapkan berkas penting dalam plastik pelindung anti air',
          ],
        );
      case WarningLevelTier.bahaya:
        return const FloodWarningLevelInfo(
          tier: WarningLevelTier.bahaya,
          label: 'Peringatan Bahaya (Siaga Penuh)',
          siagaBadge: 'SIAGA 1 • BAHAYA',
          primaryColor: Color(0xFFEF4444), // Red 500
          backgroundColor: Color(0xFFFEF2F2),
          borderColor: Color(0xFFFECACA),
          etaText: 'Banjir Tiba dalam ~45 Menit!',
          depthEstimateText: '50 - 110 cm',
          headline: 'Air Sungai Meluap, Segera Bersiap!',
          description:
              'Peringatan darurat banjir! Debit air bendung hulu meluap ditambah hujan lokal berintensitas tinggi. Warga bantaran sungai wajib waspada penuh.',
          riskScore: 88.0,
          isEvacuate: true,
          actionChecklist: [
            'SEGERA evakuasi kendaraan ke lokasi titik kumpul aman',
            'Bawa tas siaga darurat (obat, senter, dokumen, uang tunai)',
            'Bantu lansia, anak-anak, dan hewan peliharaan menuju tempat aman',
            'Hubungi posko siaga banjir RT/RW atau call center BPBD (112)',
          ],
        );
    }
  }

  static FloodWarningLevelInfo fromPrediction(PredictionModel? prediction) {
    if (prediction == null) {
      return fromTier(WarningLevelTier.rendah);
    }

    switch (prediction.riskLevel) {
      case RiskLevel.emergency:
      case RiskLevel.danger:
        return fromTier(WarningLevelTier.bahaya);
      case RiskLevel.warning:
      case RiskLevel.watch:
        return fromTier(WarningLevelTier.waspada);
      case RiskLevel.safe:
      default:
        return fromTier(WarningLevelTier.rendah);
    }
  }
}

class HourlyForecastItem {
  final String timeLabel;
  final double temperature;
  final String condition;
  final IconData icon;
  final int rainProbability;
  final double rainfallIntensityMm;

  const HourlyForecastItem({
    required this.timeLabel,
    required this.temperature,
    required this.condition,
    required this.icon,
    required this.rainProbability,
    required this.rainfallIntensityMm,
  });
}

class AreaForecastData {
  final String areaName;
  final double currentTemp;
  final String weatherCondition;
  final String weatherDescription;
  final int humidityPercent;
  final double windSpeedKmH;
  final String windDirection;
  final double riverWaterLevelCm;
  final double riverWarningThresholdCm;
  final String riverName;
  final List<HourlyForecastItem> hourlyForecasts;
  final FloodWarningLevelInfo activeWarningLevel;

  const AreaForecastData({
    required this.areaName,
    required this.currentTemp,
    required this.weatherCondition,
    required this.weatherDescription,
    required this.humidityPercent,
    required this.windSpeedKmH,
    required this.windDirection,
    required this.riverWaterLevelCm,
    required this.riverWarningThresholdCm,
    required this.riverName,
    required this.hourlyForecasts,
    required this.activeWarningLevel,
  });

  /// Factory helper that produces realistic hourly forecast and hydrology telemetry
  static AreaForecastData generateForArea({
    required String areaName,
    PredictionModel? prediction,
    WarningLevelTier? overrideTier,
  }) {
    final warningLevel = overrideTier != null
        ? FloodWarningLevelInfo.fromTier(overrideTier)
        : FloodWarningLevelInfo.fromPrediction(prediction);

    final now = DateTime.now();

    final conditionsByTier = {
      WarningLevelTier.rendah: [
        const HourlyForecastItem(
          timeLabel: 'Sekarang',
          temperature: 29.0,
          condition: 'Berawan',
          icon: Icons.cloud_outlined,
          rainProbability: 20,
          rainfallIntensityMm: 0.2,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 1) % 24}:00',
          temperature: 29.5,
          condition: 'Cerah Berawan',
          icon: Icons.wb_sunny_outlined,
          rainProbability: 15,
          rainfallIntensityMm: 0.0,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 2) % 24}:00',
          temperature: 28.5,
          condition: 'Hujan Ringan',
          icon: Icons.grain,
          rainProbability: 35,
          rainfallIntensityMm: 2.1,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 3) % 24}:00',
          temperature: 28.0,
          condition: 'Berawan',
          icon: Icons.cloud_outlined,
          rainProbability: 25,
          rainfallIntensityMm: 0.5,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 5) % 24}:00',
          temperature: 27.5,
          condition: 'Mendung',
          icon: Icons.cloud,
          rainProbability: 30,
          rainfallIntensityMm: 1.0,
        ),
      ],
      WarningLevelTier.waspada: [
        const HourlyForecastItem(
          timeLabel: 'Sekarang',
          temperature: 27.5,
          condition: 'Hujan Sedang',
          icon: Icons.grain,
          rainProbability: 75,
          rainfallIntensityMm: 8.5,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 1) % 24}:00',
          temperature: 26.8,
          condition: 'Hujan Lebat',
          icon: Icons.thunderstorm,
          rainProbability: 85,
          rainfallIntensityMm: 18.2,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 2) % 24}:00',
          temperature: 26.0,
          condition: 'Hujan Lebat',
          icon: Icons.thunderstorm,
          rainProbability: 90,
          rainfallIntensityMm: 22.0,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 3) % 24}:00',
          temperature: 25.5,
          condition: 'Hujan Sedang',
          icon: Icons.grain,
          rainProbability: 70,
          rainfallIntensityMm: 12.0,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 5) % 24}:00',
          temperature: 26.0,
          condition: 'Hujan Ringan',
          icon: Icons.grain,
          rainProbability: 50,
          rainfallIntensityMm: 4.5,
        ),
      ],
      WarningLevelTier.bahaya: [
        const HourlyForecastItem(
          timeLabel: 'Sekarang',
          temperature: 25.0,
          condition: 'Hujan Ekstrem',
          icon: Icons.thunderstorm,
          rainProbability: 95,
          rainfallIntensityMm: 38.0,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 1) % 24}:00',
          temperature: 24.5,
          condition: 'Badai Petir',
          icon: Icons.flash_on,
          rainProbability: 95,
          rainfallIntensityMm: 45.0,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 2) % 24}:00',
          temperature: 24.0,
          condition: 'Hujan Deras',
          icon: Icons.thunderstorm,
          rainProbability: 90,
          rainfallIntensityMm: 32.0,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 3) % 24}:00',
          temperature: 24.5,
          condition: 'Hujan Lebat',
          icon: Icons.grain,
          rainProbability: 85,
          rainfallIntensityMm: 24.0,
        ),
        HourlyForecastItem(
          timeLabel: '${(now.hour + 5) % 24}:00',
          temperature: 25.0,
          condition: 'Hujan Sedang',
          icon: Icons.grain,
          rainProbability: 70,
          rainfallIntensityMm: 14.0,
        ),
      ],
    };

    final items = conditionsByTier[warningLevel.tier]!;

    double waterLevel = 75.0;
    if (warningLevel.tier == WarningLevelTier.waspada) waterLevel = 135.0;
    if (warningLevel.tier == WarningLevelTier.bahaya) waterLevel = 210.0;

    return AreaForecastData(
      areaName: areaName,
      currentTemp: items.first.temperature,
      weatherCondition: items.first.condition,
      weatherDescription: warningLevel.headline,
      humidityPercent: warningLevel.tier == WarningLevelTier.rendah
          ? 76
          : (warningLevel.tier == WarningLevelTier.waspada ? 86 : 94),
      windSpeedKmH: warningLevel.tier == WarningLevelTier.rendah
          ? 12.0
          : (warningLevel.tier == WarningLevelTier.waspada ? 22.0 : 38.5),
      windDirection: 'Barat Laut (NW)',
      riverWaterLevelCm: waterLevel,
      riverWarningThresholdCm: 150.0,
      riverName: 'Aliran Kali Serua / Ciliwung',
      hourlyForecasts: items,
      activeWarningLevel: warningLevel,
    );
  }
}
