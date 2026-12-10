class ReportLevelSpec {
  final int code;
  final String label;
  final int midCm;

  const ReportLevelSpec({
    required this.code,
    required this.label,
    required this.midCm,
  });
}

const List<ReportLevelSpec> kCitizenReportLevels = [
  ReportLevelSpec(code: 0, label: 'Kering', midCm: 0),
  ReportLevelSpec(code: 1, label: 'Semata kaki', midCm: 5),
  ReportLevelSpec(code: 2, label: 'Setinggi betis', midCm: 20),
  ReportLevelSpec(code: 3, label: 'Setinggi lutut', midCm: 40),
  ReportLevelSpec(code: 4, label: 'Setinggi paha/pinggang', midCm: 75),
  ReportLevelSpec(code: 5, label: 'Di atas pinggang', midCm: 120),
];

class ReportConfirmationsCount {
  final int stillThere;
  final int receded;

  const ReportConfirmationsCount({
    this.stillThere = 0,
    this.receded = 0,
  });

  factory ReportConfirmationsCount.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ReportConfirmationsCount();
    return ReportConfirmationsCount(
      stillThere: (json['still_there'] as num?)?.toInt() ?? 0,
      receded: (json['receded'] as num?)?.toInt() ?? 0,
    );
  }
}

class CitizenReportItem {
  final String id;
  final String? clientReportId;
  final double lat;
  final double lng;
  final int? distanceM;
  final int levelCode;
  final String levelLabel;
  final String trend;
  final String spotType;
  final DateTime observedAt;
  final String status;
  final double? trustScore;
  final ReportConfirmationsCount confirmations;
  final bool isMine;
  final bool hasPhoto;

  const CitizenReportItem({
    required this.id,
    this.clientReportId,
    required this.lat,
    required this.lng,
    this.distanceM,
    required this.levelCode,
    required this.levelLabel,
    required this.trend,
    required this.spotType,
    required this.observedAt,
    required this.status,
    this.trustScore,
    required this.confirmations,
    this.isMine = false,
    this.hasPhoto = false,
  });

  factory CitizenReportItem.fromJson(Map<String, dynamic> json) {
    return CitizenReportItem(
      id: json['id']?.toString() ?? '',
      clientReportId: json['client_report_id']?.toString(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      distanceM: (json['distance_m'] as num?)?.toInt(),
      levelCode: (json['level_code'] as num).toInt(),
      levelLabel: json['level_label']?.toString() ?? '',
      trend: json['trend']?.toString() ?? 'steady',
      spotType: json['spot_type']?.toString() ?? 'street',
      observedAt: DateTime.parse(json['observed_at'].toString()),
      status: json['status']?.toString() ?? 'pending',
      trustScore: (json['trust_score'] as num?)?.toDouble(),
      confirmations: ReportConfirmationsCount.fromJson(
        json['confirmations'] as Map<String, dynamic>?,
      ),
      isMine: json['is_mine'] == true,
      hasPhoto: json['has_photo'] == true,
    );
  }
}

class ReportCreatePayload {
  final String clientReportId;
  final double lat;
  final double lng;
  final double? gpsAccuracyM;
  final String locationSource;
  final int levelCode;
  final String trend;
  final String spotType;
  final DateTime observedAt;

  const ReportCreatePayload({
    required this.clientReportId,
    required this.lat,
    required this.lng,
    this.gpsAccuracyM,
    this.locationSource = 'gps',
    required this.levelCode,
    required this.trend,
    required this.spotType,
    required this.observedAt,
  });

  Map<String, dynamic> toJson() => {
        'client_report_id': clientReportId,
        'lat': lat,
        'lng': lng,
        if (gpsAccuracyM != null) 'gps_accuracy_m': gpsAccuracyM,
        'location_source': locationSource,
        'level_code': levelCode,
        'trend': trend,
        'spot_type': spotType,
        'observed_at': observedAt.toUtc().toIso8601String(),
      };

  factory ReportCreatePayload.fromJson(Map<String, dynamic> json) {
    return ReportCreatePayload(
      clientReportId: json['client_report_id']?.toString() ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      gpsAccuracyM: (json['gps_accuracy_m'] as num?)?.toDouble(),
      locationSource: json['location_source']?.toString() ?? 'gps',
      levelCode: (json['level_code'] as num).toInt(),
      trend: json['trend']?.toString() ?? 'steady',
      spotType: json['spot_type']?.toString() ?? 'street',
      observedAt: DateTime.parse(json['observed_at'].toString()).toUtc(),
    );
  }
}

class ReportCreateResult {
  final String id;
  final String clientReportId;
  final String status;
  final double trustScore;
  final int levelCode;
  final String levelLabel;
  final int nearbyReportsLast2h;
  final int? nearbyMaxLevelCode;

  const ReportCreateResult({
    required this.id,
    required this.clientReportId,
    required this.status,
    required this.trustScore,
    required this.levelCode,
    required this.levelLabel,
    required this.nearbyReportsLast2h,
    this.nearbyMaxLevelCode,
  });

  factory ReportCreateResult.fromJson(Map<String, dynamic> json) {
    final summary = json['nearby_summary'] as Map<String, dynamic>? ?? {};
    return ReportCreateResult(
      id: json['id']?.toString() ?? '',
      clientReportId: json['client_report_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      trustScore: (json['trust_score'] as num?)?.toDouble() ?? 0.5,
      levelCode: (json['level_code'] as num?)?.toInt() ?? 0,
      levelLabel: json['level_label']?.toString() ?? '',
      nearbyReportsLast2h:
          (summary['reports_last_2h'] as num?)?.toInt() ?? 0,
      nearbyMaxLevelCode: (summary['max_level_code'] as num?)?.toInt(),
    );
  }
}

class ReportConfirmResult {
  final String reportId;
  final String status;
  final ReportConfirmationsCount confirmations;

  const ReportConfirmResult({
    required this.reportId,
    required this.status,
    required this.confirmations,
  });

  factory ReportConfirmResult.fromJson(Map<String, dynamic> json) {
    return ReportConfirmResult(
      reportId: json['report_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      confirmations: ReportConfirmationsCount.fromJson(
        json['confirmations'] as Map<String, dynamic>?,
      ),
    );
  }
}

class AreaReportSummary {
  final String areaId;
  final int windowHours;
  final int reportCount;
  final int corroboratedCount;
  final int? maxLevelCode;
  final String? dominantTrend;
  final DateTime? latestObservedAt;

  const AreaReportSummary({
    required this.areaId,
    this.windowHours = 6,
    this.reportCount = 0,
    this.corroboratedCount = 0,
    this.maxLevelCode,
    this.dominantTrend,
    this.latestObservedAt,
  });

  factory AreaReportSummary.fromJson(Map<String, dynamic> json) {
    final latestRaw = json['latest_observed_at'];
    return AreaReportSummary(
      areaId: json['area_id']?.toString() ?? '',
      windowHours: (json['window_hours'] as num?)?.toInt() ?? 6,
      reportCount: (json['report_count'] as num?)?.toInt() ?? 0,
      corroboratedCount: (json['corroborated_count'] as num?)?.toInt() ?? 0,
      maxLevelCode: (json['max_level_code'] as num?)?.toInt(),
      dominantTrend: json['dominant_trend']?.toString(),
      latestObservedAt:
          latestRaw != null ? DateTime.parse(latestRaw.toString()) : null,
    );
  }
}
