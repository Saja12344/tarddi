import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../l10n/strings_ar.dart';
import '../../shared/eta_calculator.dart';
import '../../shared/models.dart';

class PassengerMapScreen extends StatefulWidget {
  const PassengerMapScreen({super.key});

  @override
  State<PassengerMapScreen> createState() => _PassengerMapScreenState();
}

class _PassengerMapScreenState extends State<PassengerMapScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _etaCalculator = const EtaCalculator();
  final _selectedLineIds = <String>{};

  static const _initialCamera = CameraPosition(
    target: LatLng(24.7136, 46.6753),
    zoom: 12,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StringsAr.passengerMap)),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore
            .collection('lines')
            .where('isActive', isEqualTo: true)
            .snapshots(),
        builder: (context, linesSnapshot) {
          final lines = (linesSnapshot.data?.docs ?? [])
              .map(ShuttleLine.fromDocument)
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestore.collection('busLocations').snapshots(),
            builder: (context, busesSnapshot) {
              final buses = (busesSnapshot.data?.docs ?? [])
                  .map(BusLocation.fromDocument)
                  .where(_isVisibleBus)
                  .toList();

              return Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: _initialCamera,
                    myLocationButtonEnabled: true,
                    myLocationEnabled: true,
                    markers: _buildMarkers(context, buses, lines),
                  ),
                  _LineFilterBar(
                    lines: lines,
                    selectedLineIds: _selectedLineIds,
                    onToggle: _toggleLine,
                  ),
                  if (busesSnapshot.connectionState == ConnectionState.waiting)
                    const LinearProgressIndicator(),
                ],
              );
            },
          );
        },
      ),
    );
  }

  bool _isVisibleBus(BusLocation bus) {
    if (bus.status != BusStatus.active || !bus.isFresh) {
      return false;
    }

    return _selectedLineIds.isEmpty || _selectedLineIds.contains(bus.lineId);
  }

  Set<Marker> _buildMarkers(
    BuildContext context,
    List<BusLocation> buses,
    List<ShuttleLine> lines,
  ) {
    final linesById = {for (final line in lines) line.id: line};

    return buses.map((bus) {
      final line = linesById[bus.lineId];

      return Marker(
        markerId: MarkerId(bus.busId),
        position: bus.position,
        rotation: bus.heading ?? 0,
        icon: BitmapDescriptor.defaultMarkerWithHue(_markerHueForLine(bus.lineId)),
        infoWindow: InfoWindow(
          title: 'باص ${bus.busId}',
          snippet: line?.name ?? bus.lineId,
        ),
        onTap: () => _showBusDetails(context, bus, line),
      );
    }).toSet();
  }

  double _markerHueForLine(String lineId) {
    const hues = [
      BitmapDescriptor.hueAzure,
      BitmapDescriptor.hueBlue,
      BitmapDescriptor.hueCyan,
      BitmapDescriptor.hueGreen,
      BitmapDescriptor.hueMagenta,
      BitmapDescriptor.hueOrange,
      BitmapDescriptor.hueRose,
      BitmapDescriptor.hueViolet,
      BitmapDescriptor.hueYellow,
    ];

    return hues[lineId.hashCode.abs() % hues.length];
  }

  void _toggleLine(String lineId) {
    setState(() {
      if (_selectedLineIds.contains(lineId)) {
        _selectedLineIds.remove(lineId);
      } else {
        _selectedLineIds.add(lineId);
      }
    });
  }

  Future<void> _showBusDetails(
    BuildContext context,
    BusLocation bus,
    ShuttleLine? line,
  ) async {
    final stops = await _firestore
        .collection('lines')
        .doc(bus.lineId)
        .collection('stops')
        .orderBy('order')
        .limit(3)
        .get();

    if (!context.mounted) {
      return;
    }

    final upcomingStops = stops.docs.map(ShuttleStop.fromDocument).toList();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'باص ${bus.busId}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text('الخط: ${line?.name ?? bus.lineId}'),
                Text('آخر تحديث: ${_formatUpdatedAt(bus.updatedAt)}'),
                const Divider(height: 24),
                Text(
                  'المحطات القادمة',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (upcomingStops.isEmpty)
                  const Text('لا توجد محطات مضافة لهذا الخط بعد.')
                else
                  ...upcomingStops.map((stop) {
                    final eta = _etaCalculator.estimate(
                      busPosition: bus.position,
                      stopPosition: stop.position,
                      currentSpeedKmh: bus.speedKmh,
                      customStopRadiusMeters: stop.geofenceRadiusMeters,
                    );

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(stop.name),
                      subtitle: Text(
                        eta.isInsideStopGeofence
                            ? 'وصل إلى نطاق المحطة'
                            : 'الوصول التقريبي خلال ${eta.minutes} دقيقة',
                      ),
                      trailing: const Icon(Icons.directions_bus),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatUpdatedAt(DateTime updatedAt) {
    final delta = DateTime.now().difference(updatedAt);

    if (delta.inSeconds < 60) {
      return 'قبل ${delta.inSeconds} ثانية';
    }
    if (delta.inMinutes < 60) {
      return 'قبل ${delta.inMinutes} دقيقة';
    }

    return 'قبل ${delta.inHours} ساعة';
  }
}

class _LineFilterBar extends StatelessWidget {
  const _LineFilterBar({
    required this.lines,
    required this.selectedLineIds,
    required this.onToggle,
  });

  final List<ShuttleLine> lines;
  final Set<String> selectedLineIds;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Card(
          margin: const EdgeInsets.all(12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text(StringsAr.allLines),
                  selected: selectedLineIds.isEmpty,
                  onSelected: (_) {
                    for (final line in lines) {
                      if (selectedLineIds.contains(line.id)) {
                        onToggle(line.id);
                      }
                    }
                  },
                ),
                const SizedBox(width: 8),
                ...lines.map((line) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      label: Text(line.name),
                      avatar: CircleAvatar(backgroundColor: line.color),
                      selected: selectedLineIds.contains(line.id),
                      onSelected: (_) => onToggle(line.id),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
