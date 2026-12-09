import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/core/services/location_service.dart';

void main() {
  group('LocationService Jabodetabek Coverage Tests', () {
    test('allows all Greater Jakarta (Jabodetabek) coordinates', () {
      // Jakarta Pusat
      expect(LocationService.isWithinJabodetabek(-6.1754, 106.8272), isTrue);
      // Tangerang Selatan (Pondok Kacang Prima)
      expect(LocationService.isWithinJabodetabek(-6.2568, 106.6871), isTrue);
      // Kota Bogor
      expect(LocationService.isWithinJabodetabek(-6.5971, 106.8060), isTrue);
      // Kota Depok
      expect(LocationService.isWithinJabodetabek(-6.4025, 106.7942), isTrue);
      // Kota Bekasi
      expect(LocationService.isWithinJabodetabek(-6.2383, 106.9756), isTrue);
    });

    test('returns false for coordinates clearly outside Jabodetabek', () {
      // Bandung
      expect(LocationService.isWithinJabodetabek(-6.9175, 107.6191), isFalse);
      // Surabaya
      expect(LocationService.isWithinJabodetabek(-7.2575, 112.7521), isFalse);
    });
  });
}
