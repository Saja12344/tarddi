import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tarddi/src/shared/eta_calculator.dart';

void main() {
  group('EtaCalculator', () {
    test('marks bus as inside stop geofence', () {
      const calculator = EtaCalculator(stopGeofenceRadiusMeters: 100);

      final result = calculator.estimate(
        busPosition: const LatLng(24.7136, 46.6753),
        stopPosition: const LatLng(24.7140, 46.6756),
        currentSpeedKmh: 20,
      );

      expect(result.isInsideStopGeofence, isTrue);
      expect(result.minutes, greaterThanOrEqualTo(1));
    });

    test('uses fallback speed when current speed is unavailable', () {
      const calculator = EtaCalculator(defaultSpeedKmh: 30);

      final result = calculator.estimate(
        busPosition: const LatLng(24.7136, 46.6753),
        stopPosition: const LatLng(24.7236, 46.6753),
      );

      expect(result.distanceMeters, greaterThan(1000));
      expect(result.minutes, greaterThan(1));
    });
  });
}
