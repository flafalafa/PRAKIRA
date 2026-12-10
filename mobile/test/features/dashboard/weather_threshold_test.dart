import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:flood_guardian/features/dashboard/presentation/widgets/dribbble_forecast_widgets.dart';
import 'package:flood_guardian/features/predictions/data/models/live_conditions_model.dart';

void main() {
  group('Weather rain threshold filters', () {
    test('trace drizzle and low precip do not trigger rain animation', () {
      expect(
        DashboardScreen.isSignificantRainCondition('Gerimis Ringan', 'drizzle', 0.1),
        isFalse,
      );
      expect(
        DashboardScreen.isSignificantRainCondition('Cerah Berawan', 'partly_cloudy', 0.3),
        isFalse,
      );
      expect(
        DashboardScreen.isSignificantRainCondition('Berawan', 'cloudy', 0.0),
        isFalse,
      );
    });

    test('measurable rain and thunderstorms trigger rain animation', () {
      expect(
        DashboardScreen.isSignificantRainCondition('Hujan Ringan', 'rain_light', 0.6),
        isTrue,
      );
      expect(
        DashboardScreen.isHeavyRainCondition('Hujan Ringan', 'rain_light', 0.6),
        isFalse,
      );
      expect(
        DashboardScreen.isSignificantRainCondition('Hujan Lebat', 'rain_heavy', 8.0),
        isTrue,
      );
      expect(
        DashboardScreen.isHeavyRainCondition('Hujan Lebat', 'rain_heavy', 8.0),
        isTrue,
      );
    });

    testWidgets('DribbbleHourlyForecastCard suppresses <15% drizzle noise label', (
      WidgetTester tester,
    ) async {
      final items = [
        const HourlyForecastItemData(
          timeLabel: 'Sekarang',
          temperature: 31.0,
          condition: 'Gerimis Ringan',
          iconType: 'drizzle',
          rainProbability: 3,
          rainfallMm: 0.1,
        ),
        const HourlyForecastItemData(
          timeLabel: '16:00',
          temperature: 27.0,
          condition: 'Hujan Ringan',
          iconType: 'rain_light',
          rainProbability: 65,
          rainfallMm: 2.2,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DribbbleHourlyForecastCard(items: items),
          ),
        ),
      );

      expect(find.text('Tidak hujan'), findsOneWidget);
      expect(find.text('3% hujan'), findsNothing);
      expect(find.byIcon(Icons.cloud_outlined), findsOneWidget);
      expect(find.text('65% hujan'), findsOneWidget);
      expect(find.byIcon(Icons.grain), findsOneWidget);
    });
  });
}
