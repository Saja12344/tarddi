import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

enum BusStatus {
  active,
  stopped,
  offline;

  static BusStatus fromString(String? value) {
    return switch (value) {
      'active' => BusStatus.active,
      'stopped' => BusStatus.stopped,
      _ => BusStatus.offline,
    };
  }

  String get firestoreValue {
    return switch (this) {
      BusStatus.active => 'active',
      BusStatus.stopped => 'stopped',
      BusStatus.offline => 'offline',
    };
  }
}

class BusLocation {
  const BusLocation({
    required this.id,
    required this.busId,
    required this.lineId,
    required this.status,
    required this.position,
    required this.updatedAt,
    this.driverId,
    this.tripId,
    this.heading,
    this.speedKmh,
  });

  final String id;
  final String busId;
  final String lineId;
  final BusStatus status;
  final LatLng position;
  final DateTime updatedAt;
  final String? driverId;
  final String? tripId;
  final double? heading;
  final double? speedKmh;

  bool get isFresh {
    return DateTime.now().difference(updatedAt) < const Duration(seconds: 45);
  }

  static BusLocation fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final geoPoint = data['position'] as GeoPoint? ?? const GeoPoint(0, 0);
    final timestamp = data['updatedAt'] as Timestamp?;

    return BusLocation(
      id: doc.id,
      busId: (data['busId'] as String?) ?? doc.id,
      lineId: (data['lineId'] as String?) ?? '',
      status: BusStatus.fromString(data['status'] as String?),
      position: LatLng(geoPoint.latitude, geoPoint.longitude),
      updatedAt: timestamp?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0),
      driverId: data['driverId'] as String?,
      tripId: data['tripId'] as String?,
      heading: (data['heading'] as num?)?.toDouble(),
      speedKmh: (data['speedKmh'] as num?)?.toDouble(),
    );
  }
}

class ShuttleLine {
  const ShuttleLine({
    required this.id,
    required this.name,
    required this.color,
    this.isActive = true,
  });

  final String id;
  final String name;
  final Color color;
  final bool isActive;

  static ShuttleLine fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawColor = (data['colorHex'] as String?) ?? '#0B7A75';

    return ShuttleLine(
      id: doc.id,
      name: (data['nameAr'] as String?) ?? doc.id,
      color: Color(_parseHexColor(rawColor)),
      isActive: (data['isActive'] as bool?) ?? true,
    );
  }
}

class ShuttleStop {
  const ShuttleStop({
    required this.id,
    required this.name,
    required this.position,
    required this.order,
    this.geofenceRadiusMeters = 80,
  });

  final String id;
  final String name;
  final LatLng position;
  final int order;
  final double geofenceRadiusMeters;

  static ShuttleStop fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final geoPoint = data['position'] as GeoPoint? ?? const GeoPoint(0, 0);

    return ShuttleStop(
      id: doc.id,
      name: (data['nameAr'] as String?) ?? doc.id,
      position: LatLng(geoPoint.latitude, geoPoint.longitude),
      order: (data['order'] as num?)?.toInt() ?? 0,
      geofenceRadiusMeters:
          (data['geofenceRadiusMeters'] as num?)?.toDouble() ?? 80,
    );
  }
}

int _parseHexColor(String colorHex) {
  final normalized = colorHex.replaceAll('#', '').padLeft(8, 'F');
  return int.parse(normalized, radix: 16);
}
