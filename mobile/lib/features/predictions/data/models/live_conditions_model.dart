
class WaterLevelPointData {
  final String timestampLabel;
  final double waterLevelCm;

  const WaterLevelPointData({
    required this.timestampLabel,
    required this.waterLevelCm,
  });

  factory WaterLevelPointData.fromJson(Map<String, dynamic> json) {
    return WaterLevelPointData(
      timestampLabel: json['timestamp_label'] as String? ?? '',
      waterLevelCm: (json['water_level_cm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class WaterGateStationTelemetryData {
  final int stationId;
  final String stationCode;
  final String stationName;
  final String location;
  final double waterLevelCm;
  final double prevWaterLevelCm;
  final String trend;
  final String statusTier;
  final double thresholdSiaga1;
  final double thresholdSiaga2;
  final double thresholdSiaga3;
  final double thresholdSiaga4;
  final List<WaterLevelPointData> historyPoints;

  const WaterGateStationTelemetryData({
    required this.stationId,
    required this.stationCode,
    required this.stationName,
    required this.location,
    required this.waterLevelCm,
    required this.prevWaterLevelCm,
    required this.trend,
    required this.statusTier,
    required this.thresholdSiaga1,
    required this.thresholdSiaga2,
    required this.thresholdSiaga3,
    required this.thresholdSiaga4,
    required this.historyPoints,
  });

  factory WaterGateStationTelemetryData.fromJson(Map<String, dynamic> json) {
    final pointsRaw = json['history_points'] as List<dynamic>? ?? [];
    return WaterGateStationTelemetryData(
      stationId: (json['station_id'] as num?)?.toInt() ?? 0,
      stationCode: json['station_code'] as String? ?? '',
      stationName: json['station_name'] as String? ?? '',
      location: json['location'] as String? ?? '',
      waterLevelCm: (json['water_level_cm'] as num?)?.toDouble() ?? 0.0,
      prevWaterLevelCm: (json['prev_water_level_cm'] as num?)?.toDouble() ?? 0.0,
      trend: json['trend'] as String? ?? 'STABIL',
      statusTier: json['status_tier'] as String? ?? 'NORMAL',
      thresholdSiaga1: (json['threshold_siaga1'] as num?)?.toDouble() ?? 950.0,
      thresholdSiaga2: (json['threshold_siaga2'] as num?)?.toDouble() ?? 850.0,
      thresholdSiaga3: (json['threshold_siaga3'] as num?)?.toDouble() ?? 750.0,
      thresholdSiaga4: (json['threshold_siaga4'] as num?)?.toDouble() ?? 10.0,
      historyPoints: pointsRaw
          .map((e) => WaterLevelPointData.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class HourlyForecastItemData {
  final String timeLabel;
  final double temperature;
  final String condition;
  final String iconType;
  final int rainProbability;
  final double rainfallMm;

  const HourlyForecastItemData({
    required this.timeLabel,
    required this.temperature,
    required this.condition,
    required this.iconType,
    required this.rainProbability,
    required this.rainfallMm,
  });

  factory HourlyForecastItemData.fromJson(Map<String, dynamic> json) {
    return HourlyForecastItemData(
      timeLabel: json['time_label'] as String? ?? '',
      temperature: (json['temperature'] as num?)?.toDouble() ?? 28.0,
      condition: json['condition'] as String? ?? 'Berawan',
      iconType: json['icon_type'] as String? ?? 'cloudy',
      rainProbability: (json['rain_probability'] as num?)?.toInt() ?? 0,
      rainfallMm: (json['rainfall_mm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CurrentWeatherData {
  final double temperature;
  final String condition;
  final String iconType;
  final double precipitationRateMmH;
  final int humidity;
  final double windSpeedKmh;

  const CurrentWeatherData({
    required this.temperature,
    required this.condition,
    required this.iconType,
    required this.precipitationRateMmH,
    required this.humidity,
    required this.windSpeedKmh,
  });

  factory CurrentWeatherData.fromJson(Map<String, dynamic> json) {
    return CurrentWeatherData(
      temperature: (json['temperature'] as num?)?.toDouble() ?? 28.0,
      condition: json['condition'] as String? ?? 'Berawan',
      iconType: json['icon_type'] as String? ?? 'cloudy',
      precipitationRateMmH: (json['precipitation_rate_mm_h'] as num?)?.toDouble() ?? 0.0,
      humidity: (json['humidity'] as num?)?.toInt() ?? 70,
      windSpeedKmh: (json['wind_speed_kmh'] as num?)?.toDouble() ?? 10.0,
    );
  }
}

class CitizenReportOverlayData {
  final int corroboratedCount;
  final int? maxLevelCode;
  final String? maxLevelLabel;
  final bool tierAdjusted;
  final String? note;

  const CitizenReportOverlayData({
    this.corroboratedCount = 0,
    this.maxLevelCode,
    this.maxLevelLabel,
    this.tierAdjusted = false,
    this.note,
  });

  factory CitizenReportOverlayData.fromJson(Map<String, dynamic> json) {
    return CitizenReportOverlayData(
      corroboratedCount: (json['corroborated_count'] as num?)?.toInt() ?? 0,
      maxLevelCode: (json['max_level_code'] as num?)?.toInt(),
      maxLevelLabel: json['max_level_label'] as String?,
      tierAdjusted: json['tier_adjusted'] as bool? ?? false,
      note: json['note'] as String?,
    );
  }
}

class FloodLikelihoodData {
  final double floodProbabilityPercent;
  final String warningTier; // "RENDAH", "WASPADA", "BAHAYA"
  final String engineTier;
  final String effectiveTier;
  final CitizenReportOverlayData? citizenReportOverlay;
  final String statusBadge; // e.g. "STATUS: SIAGA 3"
  final String headline; // e.g. "Waspada Banjir"
  final String primaryStationName;
  final double primaryStationWaterLevelCm;
  final String primaryStationTrend;
  final String summaryText; // e.g. "Pintu Air Manggarai: 820 cm (Naik)"
  final String etaText;
  final String estimatedDepthText;
  final bool isEvacuationAlert;
  final List<String> contributingFactors;
  final List<String> evacuationChecklist;
  // 1-Hour AI Prediction & Hydrodynamic Flow Metrics
  final bool isFloodWithin1h;
  final String prediction1hLabel;
  final String prediction1hExplanation;
  final double flowVelocityMps;
  final int transitTimeMinutes;
  final double nearestWatergateDistanceKm;
  final double rainfallNext1hMm;

  const FloodLikelihoodData({
    required this.floodProbabilityPercent,
    required this.warningTier,
    String? engineTier,
    String? effectiveTier,
    this.citizenReportOverlay,
    required this.statusBadge,
    required this.headline,
    required this.primaryStationName,
    required this.primaryStationWaterLevelCm,
    required this.primaryStationTrend,
    required this.summaryText,
    required this.etaText,
    required this.estimatedDepthText,
    required this.isEvacuationAlert,
    required this.contributingFactors,
    required this.evacuationChecklist,
    this.isFloodWithin1h = false,
    this.prediction1hLabel = 'Diprediksi Aman dalam 1 Jam Kedepan',
    this.prediction1hExplanation = 'Debit aliran sungai dan curah hujan terpantau terkendali.',
    this.flowVelocityMps = 1.0,
    this.transitTimeMinutes = 60,
    this.nearestWatergateDistanceKm = 0.0,
    this.rainfallNext1hMm = 0.0,
  })  : engineTier = engineTier ?? warningTier,
        effectiveTier = effectiveTier ?? warningTier;

  factory FloodLikelihoodData.fromJson(Map<String, dynamic> json) {
    final wTier = json['warning_tier'] as String? ?? 'RENDAH';
    final overlayJson = json['citizen_report_overlay'] as Map<String, dynamic>?;
    return FloodLikelihoodData(
      floodProbabilityPercent:
          (json['flood_probability_percent'] as num?)?.toDouble() ?? 15.0,
      warningTier: wTier,
      engineTier: json['engine_tier'] as String? ?? wTier,
      effectiveTier: json['effective_tier'] as String? ?? wTier,
      citizenReportOverlay: overlayJson != null
          ? CitizenReportOverlayData.fromJson(overlayJson)
          : null,
      statusBadge: json['status_badge'] as String? ?? 'STATUS: NORMAL',
      headline: json['headline'] as String? ?? 'Kondisi Aman',
      primaryStationName: json['primary_station_name'] as String? ?? 'Pintu Air',
      primaryStationWaterLevelCm:
          (json['primary_station_water_level_cm'] as num?)?.toDouble() ?? 0.0,
      primaryStationTrend: json['primary_station_trend'] as String? ?? 'STABIL',
      summaryText: json['summary_text'] as String? ?? '',
      etaText: json['eta_text'] as String? ?? 'Aman',
      estimatedDepthText: json['estimated_depth_text'] as String? ?? '0 cm',
      isEvacuationAlert: json['is_evacuation_alert'] as bool? ?? false,
      contributingFactors: (json['contributing_factors'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      evacuationChecklist: (json['evacuation_checklist'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      isFloodWithin1h: json['is_flood_within_1h'] as bool? ?? false,
      prediction1hLabel: json['prediction_1h_label'] as String? ??
          'Diprediksi Aman dalam 1 Jam Kedepan',
      prediction1hExplanation: json['prediction_1h_explanation'] as String? ??
          'Debit aliran sungai dan curah hujan terpantau terkendali.',
      flowVelocityMps:
          (json['flow_velocity_mps'] as num?)?.toDouble() ?? 1.0,
      transitTimeMinutes:
          (json['transit_time_minutes'] as num?)?.toInt() ?? 60,
      nearestWatergateDistanceKm:
          (json['nearest_watergate_distance_km'] as num?)?.toDouble() ?? 0.0,
      rainfallNext1hMm:
          (json['rainfall_next_1h_mm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class LiveConditionsModel {
  final String areaId;
  final String areaName;
  final double latitude;
  final double longitude;
  final FloodLikelihoodData floodLikelihood;
  final CurrentWeatherData weather;
  final List<HourlyForecastItemData> hourlyForecasts;
  final List<WaterGateStationTelemetryData> waterGateStations;
  final String lastUpdated;

  const LiveConditionsModel({
    required this.areaId,
    required this.areaName,
    required this.latitude,
    required this.longitude,
    required this.floodLikelihood,
    required this.weather,
    required this.hourlyForecasts,
    required this.waterGateStations,
    required this.lastUpdated,
  });

  factory LiveConditionsModel.fromJson(Map<String, dynamic> json) {
    final hourlyRaw = json['hourly_forecasts'] as List<dynamic>? ?? [];
    final stationsRaw = json['water_gate_stations'] as List<dynamic>? ?? [];

    return LiveConditionsModel(
      areaId: json['area_id'] as String? ?? '',
      areaName: json['area_name'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      floodLikelihood: FloodLikelihoodData.fromJson(
        json['flood_likelihood'] as Map<String, dynamic>? ?? {},
      ),
      weather: CurrentWeatherData.fromJson(
        json['weather'] as Map<String, dynamic>? ?? {},
      ),
      hourlyForecasts: hourlyRaw
          .map((e) => HourlyForecastItemData.fromJson(e as Map<String, dynamic>))
          .toList(),
      waterGateStations: stationsRaw
          .map((e) =>
              WaterGateStationTelemetryData.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastUpdated: json['last_updated'] as String? ?? '',
    );
  }
}
