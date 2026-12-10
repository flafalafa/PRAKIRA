import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/outdoor/data/models/outdoor_models.dart';
import 'package:flood_guardian/features/outdoor/presentation/widgets/radar_overlay_attribution_pill.dart';

void main() {
  testWidgets('RadarOverlayAttributionPill renders mandatory RainViewer attribution',
      (tester) async {
    const source = RadarSourceData(
      radar: 'rainviewer',
      attribution: 'Weather data by RainViewer',
      maxZoom: 7,
      latestTileUrlTemplate:
          'https://tilecache.rainviewer.com/v2/radar/abc/256/{z}/{x}/{y}/2/1_1.png',
    );

    expect(source.maxZoom, 7);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RadarOverlayAttributionPill(
            attribution: source.attribution,
          ),
        ),
      ),
    );

    expect(find.text('Weather data by RainViewer'), findsOneWidget);
    expect(find.byIcon(Icons.radar_rounded), findsOneWidget);
  });
}
