import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/features/areas/data/models/area_model.dart';
import 'package:flood_guardian/features/areas/data/models/location_model.dart';
import 'package:flood_guardian/features/outdoor/presentation/pages/rain_window_picker_page.dart';

AreaModel _sampleHomeArea() => AreaModel(
      areaId: 'area-pkp',
      areaName: 'Pondok Kacang Prima',
      areaCode: 'BTN-PKP',
      status: AreaStatus.active,
      areaType: 'perumahan',
      location: const LocationModel(
        latitude: -6.2568,
        longitude: 106.6871,
        country: 'Indonesia',
        timezone: 'Asia/Jakarta',
      ),
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );

void main() {
  testWidgets(
      'RainWindowPickerPage sets default duration per activity, shows denied explanation, and supports home fallback',
      (tester) async {
    RainWindowResultArgs? submittedArgs;

    await tester.pumpWidget(
      MaterialApp(
        home: RainWindowPickerPage(
          homeAreaOverride: _sampleHomeArea(),
          onResolveCurrentLocation: () async =>
              const OutdoorLocationResolveResult(
            granted: false,
            label: 'Izin Ditolak',
            errorMessage: 'Izin lokasi ditolak oleh pengguna.',
          ),
          onSubmit: (args) => submittedArgs = args,
        ),
      ),
    );

    // 1. Default activity Lari -> default 45 menit
    ChoiceChip chip45 = tester.widget(find.widgetWithText(ChoiceChip, '45 menit'));
    expect(chip45.selected, isTrue);

    // Switch to Bersepeda -> default 60 menit
    await tester.tap(find.text('Bersepeda'));
    await tester.pump();
    ChoiceChip chip60 = tester.widget(find.widgetWithText(ChoiceChip, '60 menit'));
    expect(chip60.selected, isTrue);

    // Switch to Hiking / camping -> default 120 menit
    await tester.tap(find.text('Hiking / camping'));
    await tester.pump();
    ChoiceChip chip120 =
        tester.widget(find.widgetWithText(ChoiceChip, '120 menit'));
    expect(chip120.selected, isTrue);

    // 2. Tap Cek Jendela Hujan with denied GPS -> shows explanation + fallback button
    await tester.ensureVisible(find.text('Cek Jendela Hujan'));
    await tester.tap(find.text('Cek Jendela Hujan'));
    await tester.pumpAndSettle();

    expect(find.text('Izin lokasi ditolak oleh pengguna.'), findsOneWidget);
    expect(find.text('Buka Pengaturan'), findsOneWidget);
    expect(find.text('Pakai Lokasi Rumah'), findsOneWidget);
    expect(submittedArgs, isNull);

    // 3. Switch to home area & submit
    await tester.tap(find.text('Pakai Lokasi Rumah'));
    await tester.pump();
    await tester.tap(find.text('Cek Jendela Hujan'));
    await tester.pumpAndSettle();

    expect(submittedArgs, isNotNull);
    expect(submittedArgs!.activity.key, 'hike');
    expect(submittedArgs!.durationMin, 120);
    expect(submittedArgs!.lat, -6.2568);
    expect(submittedArgs!.lng, 106.6871);
  });
}
