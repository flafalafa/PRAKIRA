import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/app/router.dart';
import 'package:flood_guardian/core/network/api_client.dart';
import 'package:flood_guardian/core/services/feature_flag_service.dart';
import 'package:flood_guardian/features/dashboard/presentation/widgets/dashboard_quick_actions.dart';
import 'package:flood_guardian/features/outdoor/presentation/pages/outdoor_hub_page.dart';

class _NoopApiClient implements ApiClient {
  @override
  Future<Response> delete(String path,
          {Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();

  @override
  Future<Response> get(String path,
          {Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();

  @override
  Future<Response> patch(String path,
          {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();

  @override
  Future<Response> post(String path,
          {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();

  @override
  Future<Response> put(String path,
          {data, Map<String, dynamic>? queryParameters, bool allowRetry = false}) =>
      throw UnimplementedError();
}

void main() {
  testWidgets(
      'DashboardQuickActions hides Outdoor when flag is off, opens OutdoorHubPage when on',
      (tester) async {
    final flags = FeatureFlagService(apiClient: _NoopApiClient());

    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.generateRoute,
        home: Scaffold(
          body: DashboardQuickActions(featureFlagService: flags),
        ),
      ),
    );

    // Existing 3 tiles visible, Kegiatan Outdoor hidden while flag is false
    expect(find.text('Udara (AQI)'), findsOneWidget);
    expect(find.text('Info Gempa'), findsOneWidget);
    expect(find.text('Badai & Petir'), findsOneWidget);
    expect(find.text('Kegiatan Outdoor'), findsNothing);

    // Enable outdoor_enabled flag
    flags.setFlagsForTesting({'outdoor_enabled': true});
    await tester.pump();

    expect(find.text('Kegiatan Outdoor'), findsOneWidget);

    await tester.tap(find.text('Kegiatan Outdoor'));
    await tester.pumpAndSettle();

    expect(find.byType(OutdoorHubPage), findsOneWidget);
    expect(find.text('Cek hujan sebelum berangkat'), findsOneWidget);
    expect(find.text('Jendela Hujan'), findsOneWidget);
    expect(find.text('Fitur lain menyusul'), findsOneWidget);

    // Tapping Jendela Hujan opens /outdoor/rain-window and Back returns to Hub
    await tester.tap(find.text('Jendela Hujan'));
    await tester.pumpAndSettle();
    expect(find.byType(OutdoorHubPage), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(OutdoorHubPage), findsOneWidget);
  });
}
