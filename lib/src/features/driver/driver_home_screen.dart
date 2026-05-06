import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../l10n/strings_ar.dart';
import '../../shared/models.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _driverCodeController = TextEditingController();
  final _busIdController = TextEditingController();
  final _lineIdController = TextEditingController();

  StreamSubscription<Position>? _positionSubscription;
  String? _activeTripId;
  String? _driverUid;
  bool _isStarting = false;
  String? _errorMessage;

  bool get _isTracking => _positionSubscription != null;

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _driverCodeController.dispose();
    _busIdController.dispose();
    _lineIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StringsAr.driverTracking)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'أدخل بيانات الرحلة ثم اضغط بدء الرحلة لإرسال موقع الباص.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _driverCodeController,
              enabled: !_isTracking,
              decoration: const InputDecoration(
                labelText: 'كود السائق',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _busIdController,
              enabled: !_isTracking,
              decoration: const InputDecoration(
                labelText: 'رقم الباص',
                prefixIcon: Icon(Icons.directions_bus_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _lineIdController,
              enabled: !_isTracking,
              decoration: const InputDecoration(
                labelText: 'معرّف الخط',
                prefixIcon: Icon(Icons.route_outlined),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isStarting
                  ? null
                  : _isTracking
                      ? _stopTrip
                      : _startTrip,
              icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
              label: Text(_isTracking ? 'إيقاف الرحلة' : 'بدء الرحلة'),
            ),
            if (_isStarting) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            _DriverStatusCard(
              isTracking: _isTracking,
              tripId: _activeTripId,
              busId: _busIdController.text.trim(),
              lineId: _lineIdController.text.trim(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startTrip() async {
    final driverCode = _driverCodeController.text.trim();
    final busId = _busIdController.text.trim();
    final lineId = _lineIdController.text.trim();

    if (driverCode.isEmpty || busId.isEmpty || lineId.isEmpty) {
      setState(() {
        _errorMessage = 'يرجى تعبئة كود السائق ورقم الباص ومعرّف الخط.';
      });
      return;
    }

    setState(() {
      _isStarting = true;
      _errorMessage = null;
    });

    try {
      await _ensureLocationPermission();
      final driverUid = await _ensureSignedIn();
      _driverUid = driverUid;
      final tripRef = await _firestore.collection('trips').add({
        'driverId': driverUid,
        'driverCode': driverCode,
        'busId': busId,
        'lineId': lineId,
        'status': BusStatus.active.firestoreValue,
        'startedAt': FieldValue.serverTimestamp(),
        'endedAt': null,
      });

      _activeTripId = tripRef.id;
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 20,
        ),
      ).listen(
        (position) => _writeBusLocation(position, tripRef.id),
        onError: (Object error) {
          setState(() => _errorMessage = 'تعذر إرسال الموقع: $error');
        },
      );

      final currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      await _writeBusLocation(currentPosition, tripRef.id);
    } catch (error) {
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      _activeTripId = null;
      setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isStarting = false);
      }
    }
  }

  Future<void> _stopTrip() async {
    final busId = _busIdController.text.trim();
    final tripId = _activeTripId;

    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _activeTripId = null;

    final batch = _firestore.batch();

    if (tripId != null) {
      batch.update(_firestore.collection('trips').doc(tripId), {
        'status': BusStatus.stopped.firestoreValue,
        'endedAt': FieldValue.serverTimestamp(),
      });
    }

    if (busId.isNotEmpty) {
      batch.set(
        _firestore.collection('busLocations').doc(busId),
        {
          'status': BusStatus.stopped.firestoreValue,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _writeBusLocation(Position position, String tripId) {
    final driverCode = _driverCodeController.text.trim();
    final busId = _busIdController.text.trim();
    final lineId = _lineIdController.text.trim();
    final driverUid = _driverUid ?? _auth.currentUser?.uid;

    if (driverUid == null) {
      return Future<void>.error('تعذر تحديد جلسة السائق.');
    }

    return _firestore.collection('busLocations').doc(busId).set({
      'busId': busId,
      'driverId': driverUid,
      'driverCode': driverCode,
      'lineId': lineId,
      'tripId': tripId,
      'status': BusStatus.active.firestoreValue,
      'position': GeoPoint(position.latitude, position.longitude),
      'heading': position.heading.isNaN ? null : position.heading,
      'speedKmh': position.speed.isNaN ? null : position.speed * 3.6,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('خدمات الموقع غير مفعلة على الجهاز.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('يجب السماح للتطبيق باستخدام الموقع.');
    }
  }

  Future<String> _ensureSignedIn() async {
    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      return currentUser.uid;
    }

    final credential = await _auth.signInAnonymously();
    return credential.user!.uid;
  }
}

class _DriverStatusCard extends StatelessWidget {
  const _DriverStatusCard({
    required this.isTracking,
    required this.tripId,
    required this.busId,
    required this.lineId,
  });

  final bool isTracking;
  final String? tripId;
  final String busId;
  final String lineId;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'حالة التتبع',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(isTracking ? StringsAr.busActive : StringsAr.busStopped),
            if (busId.isNotEmpty) Text('الباص: $busId'),
            if (lineId.isNotEmpty) Text('الخط: $lineId'),
            if (tripId != null) Text('الرحلة: $tripId'),
          ],
        ),
      ),
    );
  }
}
