import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../l10n/strings_ar.dart';
import '../../shared/models.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  static const _adminPassword = String.fromEnvironment('ADMIN_PASSWORD');
  static const _initialCamera = CameraPosition(
    target: LatLng(24.7136, 46.6753),
    zoom: 11,
  );

  final _passwordController = TextEditingController();
  final _firestore = FirebaseFirestore.instance;
  bool _isUnlocked = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isUnlocked) {
      return _buildLogin(context);
    }

    return Scaffold(
      appBar: AppBar(title: const Text(StringsAr.adminPanel)),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore.collection('busLocations').snapshots(),
        builder: (context, snapshot) {
          final buses = (snapshot.data?.docs ?? [])
              .map(BusLocation.fromDocument)
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: _AdminMap(buses: buses)),
                    SizedBox(width: 420, child: _BusStatusList(buses: buses)),
                  ],
                );
              }

              return Column(
                children: [
                  SizedBox(height: 320, child: _AdminMap(buses: buses)),
                  Expanded(child: _BusStatusList(buses: buses)),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => setState(() => _isUnlocked = false),
        icon: const Icon(Icons.lock_outline),
        label: const Text('قفل اللوحة'),
      ),
    );
  }

  Widget _buildLogin(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(StringsAr.adminPanel)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'كلمة مرور الإدارة',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور',
                      prefixIcon: Icon(Icons.password_outlined),
                    ),
                    onSubmitted: (_) => _unlock(),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _unlock,
                    child: const Text('دخول'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _unlock() {
    final password = _passwordController.text;

    if (_adminPassword.isEmpty) {
      setState(() {
        _errorMessage =
            'عرّف ADMIN_PASSWORD عند تشغيل لوحة الإدارة لحماية الوصول.';
      });
      return;
    }

    setState(() {
      _isUnlocked = password == _adminPassword;
      _errorMessage = _isUnlocked ? null : 'كلمة المرور غير صحيحة.';
    });
  }
}

class _AdminMap extends StatelessWidget {
  const _AdminMap({required this.buses});

  final List<BusLocation> buses;

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: _AdminPanelScreenState._initialCamera,
      markers: buses.map((bus) {
        return Marker(
          markerId: MarkerId(bus.busId),
          position: bus.position,
          infoWindow: InfoWindow(
            title: 'باص ${bus.busId}',
            snippet: '${bus.lineId} - ${_statusLabel(bus.status)}',
          ),
        );
      }).toSet(),
    );
  }

  String _statusLabel(BusStatus status) {
    return switch (status) {
      BusStatus.active => StringsAr.busActive,
      BusStatus.stopped || BusStatus.offline => StringsAr.busStopped,
    };
  }
}

class _BusStatusList extends StatelessWidget {
  const _BusStatusList({required this.buses});

  final List<BusLocation> buses;

  @override
  Widget build(BuildContext context) {
    if (buses.isEmpty) {
      return const Center(child: Text('لا توجد مواقع باصات بعد.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: buses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final bus = buses[index];

        return Card(
          child: ListTile(
            leading: Icon(
              Icons.directions_bus,
              color: bus.status == BusStatus.active && bus.isFresh
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
            ),
            title: Text('باص ${bus.busId}'),
            subtitle: Text(
              'الخط: ${bus.lineId}\n'
              'آخر تحديث: ${_formatUpdatedAt(bus.updatedAt)}',
            ),
            trailing: Chip(label: Text(_statusLabel(bus))),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  String _statusLabel(BusLocation bus) {
    if (bus.status == BusStatus.active && bus.isFresh) {
      return StringsAr.busActive;
    }
    if (bus.status == BusStatus.stopped) {
      return StringsAr.busStopped;
    }
    return 'غير متصل';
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
