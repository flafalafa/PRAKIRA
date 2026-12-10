class ActivityProfileItem {
  final String key;
  final String label;
  final List<int> durationsMin;
  final int defaultDurationMin;
  final int thresholdClass;
  final int bufferMin;
  final String staticAdvice;

  const ActivityProfileItem({
    required this.key,
    required this.label,
    required this.durationsMin,
    required this.defaultDurationMin,
    required this.thresholdClass,
    required this.bufferMin,
    required this.staticAdvice,
  });

  factory ActivityProfileItem.fromJson(Map<String, dynamic> json) {
    return ActivityProfileItem(
      key: json['key']?.toString() ?? 'run',
      label: json['label']?.toString() ?? 'Lari',
      durationsMin: (json['durations_min'] as List<dynamic>? ?? [30, 45, 60, 90])
          .map((e) => (e as num).toInt())
          .toList(),
      defaultDurationMin:
          (json['default_duration_min'] as num?)?.toInt() ?? 45,
      thresholdClass: (json['threshold_class'] as num?)?.toInt() ?? 2,
      bufferMin: (json['buffer_min'] as num?)?.toInt() ?? 10,
      staticAdvice: json['static_advice']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'durations_min': durationsMin,
        'default_duration_min': defaultDurationMin,
        'threshold_class': thresholdClass,
        'buffer_min': bufferMin,
        'static_advice': staticAdvice,
      };
}

const List<ActivityProfileItem> kDefaultActivityProfiles = [
  ActivityProfileItem(
    key: 'run',
    label: 'Lari',
    durationsMin: [30, 45, 60, 90],
    defaultDurationMin: 45,
    thresholdClass: 2,
    bufferMin: 10,
    staticAdvice: 'Bawa jas hujan tipis bila rentang mepet.',
  ),
  ActivityProfileItem(
    key: 'walk',
    label: 'Jalan santai',
    durationsMin: [30, 45, 60, 90],
    defaultDurationMin: 45,
    thresholdClass: 2,
    bufferMin: 10,
    staticAdvice: 'Pilih rute yang punya tempat berteduh.',
  ),
  ActivityProfileItem(
    key: 'bike',
    label: 'Bersepeda',
    durationsMin: [30, 60, 90, 120],
    defaultDurationMin: 60,
    thresholdClass: 1,
    bufferMin: 15,
    staticAdvice: 'Jalan licin lebih cepat dari hujan terlihat; kurangi kecepatan.',
  ),
  ActivityProfileItem(
    key: 'hike',
    label: 'Hiking / camping',
    durationsMin: [60, 90, 120, 180],
    defaultDurationMin: 120,
    thresholdClass: 1,
    bufferMin: 30,
    staticAdvice:
        'Jauhi sungai dan lembah bila hujan terjadi di hulu. Hindari lapangan terbuka dan pohon tinggi saat hujan deras.',
  ),
];

class RainNowData {
  final int rainClass;
  final String label;

  const RainNowData({
    required this.rainClass,
    required this.label,
  });

  factory RainNowData.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const RainNowData(rainClass: 0, label: 'Tidak hujan');
    }
    return RainNowData(
      rainClass: (json['class'] as num?)?.toInt() ?? 0,
      label: json['label']?.toString() ?? 'Tidak hujan',
    );
  }
}

class FirstRainData {
  final int etaMin;
  final int etaMinLow;
  final int etaMinHigh;
  final int peakClass;
  final String peakLabel;

  const FirstRainData({
    required this.etaMin,
    required this.etaMinLow,
    required this.etaMinHigh,
    required this.peakClass,
    required this.peakLabel,
  });

  factory FirstRainData.fromJson(Map<String, dynamic> json) {
    return FirstRainData(
      etaMin: (json['eta_min'] as num?)?.toInt() ?? 0,
      etaMinLow: (json['eta_min_low'] as num?)?.toInt() ?? 0,
      etaMinHigh: (json['eta_min_high'] as num?)?.toInt() ?? 0,
      peakClass: (json['peak_class'] as num?)?.toInt() ?? 1,
      peakLabel: json['peak_label']?.toString() ?? 'Ringan',
    );
  }
}

class RainTimelinePoint {
  final int tMin;
  final int rainClass;

  const RainTimelinePoint({
    required this.tMin,
    required this.rainClass,
  });

  factory RainTimelinePoint.fromJson(Map<String, dynamic> json) {
    return RainTimelinePoint(
      tMin: (json['t_min'] as num?)?.toInt() ?? 0,
      rainClass: (json['class'] as num?)?.toInt() ?? 0,
    );
  }
}

class ConfidenceData {
  final double score;
  final String level; // tinggi, sedang, rendah
  final List<String> reasons;

  const ConfidenceData({
    required this.score,
    required this.level,
    this.reasons = const [],
  });

  factory ConfidenceData.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ConfidenceData(score: 0.5, level: 'sedang');
    }
    return ConfidenceData(
      score: (json['score'] as num?)?.toDouble() ?? 0.5,
      level: json['level']?.toString() ?? 'sedang',
      reasons: (json['reasons'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class OfficialWarningData {
  final bool active;
  final String? headline;
  final String? event;
  final DateTime? expiresAt;
  final String source;

  const OfficialWarningData({
    this.active = false,
    this.headline,
    this.event,
    this.expiresAt,
    this.source = 'BMKG',
  });

  factory OfficialWarningData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OfficialWarningData();
    return OfficialWarningData(
      active: json['active'] == true,
      headline: json['headline']?.toString(),
      event: json['event']?.toString(),
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      source: json['source']?.toString() ?? 'BMKG',
    );
  }
}

class RadarSourceData {
  final String radar;
  final String attribution;
  final String attributionUrl;
  final int maxZoom;
  final String? latestTileUrlTemplate;

  const RadarSourceData({
    this.radar = 'rainviewer',
    this.attribution = 'Weather data by RainViewer',
    this.attributionUrl = 'https://www.rainviewer.com',
    this.maxZoom = 7,
    this.latestTileUrlTemplate,
  });

  factory RadarSourceData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const RadarSourceData();
    return RadarSourceData(
      radar: json['radar']?.toString() ?? 'rainviewer',
      attribution: json['attribution']?.toString() ?? 'Weather data by RainViewer',
      attributionUrl:
          json['attribution_url']?.toString() ?? 'https://www.rainviewer.com',
      maxZoom: (json['max_zoom'] as num?)?.toInt() ?? 7,
      latestTileUrlTemplate: json['latest_tile_url_template']?.toString(),
    );
  }
}

class RainWindowData {
  final DateTime generatedAt;
  final DateTime? dataTime;
  final int? dataAgeMin;
  final String status; // ok, degraded, unavailable
  final String verdict; // go, tight, wait, raining_now, unavailable
  final String activity;
  final int durationMin;
  final String staticAdvice;
  final RainNowData rainNow;
  final FirstRainData? firstRain;
  final int? clearAfterMin;
  final List<RainTimelinePoint> timeline;
  final ConfidenceData confidence;
  final OfficialWarningData officialWarning;
  final List<String> notes;
  final RadarSourceData source;

  const RainWindowData({
    required this.generatedAt,
    this.dataTime,
    this.dataAgeMin,
    required this.status,
    required this.verdict,
    required this.activity,
    required this.durationMin,
    this.staticAdvice = '',
    required this.rainNow,
    this.firstRain,
    this.clearAfterMin,
    required this.timeline,
    required this.confidence,
    required this.officialWarning,
    this.notes = const [],
    required this.source,
  });

  factory RainWindowData.fromJson(Map<String, dynamic> json) {
    final firstRainRaw = json['first_rain'] as Map<String, dynamic>?;
    final tlRaw = json['timeline'] as List<dynamic>? ?? [];
    return RainWindowData(
      generatedAt: DateTime.parse(json['generated_at'].toString()),
      dataTime: json['data_time'] != null
          ? DateTime.tryParse(json['data_time'].toString())
          : null,
      dataAgeMin: (json['data_age_min'] as num?)?.toInt(),
      status: json['status']?.toString() ?? 'unavailable',
      verdict: json['verdict']?.toString() ?? 'unavailable',
      activity: json['activity']?.toString() ?? 'run',
      durationMin: (json['duration_min'] as num?)?.toInt() ?? 45,
      staticAdvice: json['static_advice']?.toString() ?? '',
      rainNow: RainNowData.fromJson(json['rain_now'] as Map<String, dynamic>?),
      firstRain:
          firstRainRaw != null ? FirstRainData.fromJson(firstRainRaw) : null,
      clearAfterMin: (json['clear_after_min'] as num?)?.toInt(),
      timeline: tlRaw
          .map((e) => RainTimelinePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      confidence: ConfidenceData.fromJson(
        json['confidence'] as Map<String, dynamic>?,
      ),
      officialWarning: OfficialWarningData.fromJson(
        json['official_warning'] as Map<String, dynamic>?,
      ),
      notes: (json['notes'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      source: RadarSourceData.fromJson(json['source'] as Map<String, dynamic>?),
    );
  }
}

class OutdoorReminderCreatePayload {
  final double lat;
  final double lng;
  final String activityType;
  final DateTime targetTime;
  final int notifyBeforeMinutes;

  const OutdoorReminderCreatePayload({
    required this.lat,
    required this.lng,
    this.activityType = 'run',
    required this.targetTime,
    this.notifyBeforeMinutes = 30,
  });

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'activity_type': activityType,
        'target_time': targetTime.toUtc().toIso8601String(),
        'notify_before_minutes': notifyBeforeMinutes,
      };
}

class OutdoorReminderItem {
  final String id;
  final double latRounded;
  final double lngRounded;
  final String activityType;
  final DateTime targetTime;
  final int notifyBeforeMinutes;
  final DateTime notifyAt;
  final String status;
  final String? lastRainRisk;
  final DateTime? sentAt;
  final DateTime createdAt;

  const OutdoorReminderItem({
    required this.id,
    required this.latRounded,
    required this.lngRounded,
    required this.activityType,
    required this.targetTime,
    required this.notifyBeforeMinutes,
    required this.notifyAt,
    required this.status,
    this.lastRainRisk,
    this.sentAt,
    required this.createdAt,
  });

  factory OutdoorReminderItem.fromJson(Map<String, dynamic> json) {
    return OutdoorReminderItem(
      id: json['id']?.toString() ?? '',
      latRounded: (json['lat_rounded'] as num).toDouble(),
      lngRounded: (json['lng_rounded'] as num).toDouble(),
      activityType: json['activity_type']?.toString() ?? 'run',
      targetTime: DateTime.parse(json['target_time'].toString()),
      notifyBeforeMinutes:
          (json['notify_before_minutes'] as num?)?.toInt() ?? 30,
      notifyAt: DateTime.parse(json['notify_at'].toString()),
      status: json['status']?.toString() ?? 'pending',
      lastRainRisk: json['last_rain_risk']?.toString(),
      sentAt: json['sent_at'] != null
          ? DateTime.parse(json['sent_at'].toString())
          : null,
      createdAt: DateTime.parse(json['created_at'].toString()),
    );
  }
}
