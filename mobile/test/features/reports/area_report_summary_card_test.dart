import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/predictions/data/models/live_conditions_model.dart';
import 'package:flood_guardian/features/reports/data/models/citizen_report_models.dart';
import 'package:flood_guardian/features/reports/presentation/widgets/area_report_summary_card.dart';

void main() {
  test('FloodLikelihoodData parses engine_tier, effective_tier, and overlay', () {
    final data = FloodLikelihoodData.fromJson({
      'flood_probability_percent': 20.0,
      'warning_tier': 'WASPADA',
      'engine_tier': 'RENDAH',
      'effective_tier': 'WASPADA',
      'citizen_report_overlay': {
        'corroborated_count': 3,
        'max_level_code': 2,
        'max_level_label': 'Setinggi betis',
        'tier_adjusted': true,
        'note': 'Tampilan ditingkatkan 1 tingkat berdasarkan 3 laporan warga terkorroborasi.',
      },
    });

    expect(data.engineTier, 'RENDAH');
    expect(data.effectiveTier, 'WASPADA');
    expect(data.citizenReportOverlay, isNotNull);
    expect(data.citizenReportOverlay!.corroboratedCount, 3);
    expect(data.citizenReportOverlay!.tierAdjusted, isTrue);
  });

  testWidgets('AreaReportSummaryCard renders summary and hides when zero',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AreaReportSummaryCard.fromSummary(
                const AreaReportSummary(
                  areaId: 'area-pkp',
                  corroboratedCount: 2,
                  maxLevelCode: 3,
                  dominantTrend: 'rising',
                ),
              ),
              const AreaReportSummaryCard(corroboratedCount: 0),
            ],
          ),
        ),
      ),
    );

    expect(find.text('2 Laporan Warga Terkorroborasi'), findsOneWidget);
    expect(find.textContaining('Maks: Setinggi lutut'), findsOneWidget);
    expect(find.textContaining('Cenderung naik'), findsOneWidget);
  });
}
