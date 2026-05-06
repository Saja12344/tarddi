import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';

class EtaResult {
  const EtaResult({
    required this.distanceMeters,
    required this.duration,
    required this.isInsideStopGeofence,
  });

  final double distanceMeters;
  final Duration duration;
  final bool isInsideStopGeofence;

  int get minutes => (duration.inSeconds / 60).ceil();
}

class EtaCalculator {
  const EtaCalculator({
    this.defaultSpeedKmh = 22,
    this.minSpeedKmh = 5,
    this.stopGeofenceRadiusMeters = 80,
  });

  final double defaultSpeedKmh;
  final double minSpeedKmh;
  final double stopGeofenceRadiusMeters;

  EtaResult estimate({
    required LatLng busPosition,
    required LatLng stopPosition,
    double? currentSpeedKmh,
    double? customStopRadiusMeters,
  }) {
    final distanceMeters = haversineMeters(busPosition, stopPosition);
    final speedKmh = math.max(currentSpeedKmh ?? defaultSpeedKmh, minSpeedKmh);
    final metersPerSecond = speedKmh * 1000 / 3600;
    final seconds = (distanceMeters / metersPerSecond).round();
    final radius = customStopRadiusMeters ?? stopGeofenceRadiusMeters;

    return EtaResult(
      distanceMeters: distanceMeters,
      duration: Duration(seconds: seconds),
      isInsideStopGeofence: distanceMeters <= radius,
    );
  }

  static double haversineMeters(LatLng a, LatLng b) {
    const earthRadiusMeters = 6371000.0;
    final lat1 = _degreesToRadians(a.latitude);
    final lat2 = _degreesToRadians(b.latitude);
    final deltaLat = _degreesToRadians(b.latitude - a.latitude);
    final deltaLng = _degreesToRadians(b.longitude - a.longitude);

    final sinLat = math.sin(deltaLat / 2);
    final sinLng = math.sin(deltaLng / 2);
    final h = sinLat * sinLat +
        math.cos(lat1) * math.cos(lat2) * sinLng * sinLng;

    return earthRadiusMeters * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
  }

  static double _degreesToRadians(double degrees) {
    return degrees * math.pi / 180;
  }
}
