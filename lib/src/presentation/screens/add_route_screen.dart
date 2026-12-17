import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/bus_models.dart';
import '../../state/routes_controller.dart';

const Color _driverDarkBlue = Color(0xFF0D47A1);

/// Screen for Drivers/Admins to create and publish new bus routes to Firebase.
class AddRouteScreen extends StatefulWidget {
  const AddRouteScreen({super.key, required this.routesController});

  final RoutesController routesController;

  @override
  State<AddRouteScreen> createState() => _AddRouteScreenState();
}

class _StopDraft {
  _StopDraft({
    String name = '',
    String time = '08:00 AM',
    String distance = '0',
    String lat = '22.5726',
    String lng = '88.3639',
  })  : nameCtrl = TextEditingController(text: name),
        timeCtrl = TextEditingController(text: time),
        distCtrl = TextEditingController(text: distance),
        latCtrl = TextEditingController(text: lat),
        lngCtrl = TextEditingController(text: lng);

  final TextEditingController nameCtrl;
  final TextEditingController timeCtrl;
  final TextEditingController distCtrl;
  final TextEditingController latCtrl;
  final TextEditingController lngCtrl;

  void dispose() {
    nameCtrl.dispose();
    timeCtrl.dispose();
    distCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
  }
}

class _AddRouteScreenState extends State<AddRouteScreen> {
  final _busNumberCtrl = TextEditingController();
  final List<_StopDraft> _stops = [
    _StopDraft(name: 'Start Stop', time: '08:00 AM', distance: '0'),
    _StopDraft(
      name: 'End Stop',
      time: '08:45 AM',
      distance: '10',
      lat: '22.5937',
      lng: '88.3935',
    ),
  ];

  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _busNumberCtrl.dispose();
    for (final s in _stops) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _fillCurrentGps(_StopDraft draft) async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() => _error = 'Location permission denied');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        draft.latCtrl.text = pos.latitude.toStringAsFixed(5);
        draft.lngCtrl.text = pos.longitude.toStringAsFixed(5);
      });
    } catch (e) {
      setState(() => _error = 'Could not read GPS: $e');
    }
  }

  Future<void> _saveRoute() async {
    final busNumber = _busNumberCtrl.text.trim().toUpperCase();
    if (busNumber.isEmpty) {
      setState(() => _error = 'Enter Bus Number (e.g. 215A)');
      return;
    }

    final parsedStops = <BusStop>[];
    for (var i = 0; i < _stops.length; i++) {
      final s = _stops[i];
      final name = s.nameCtrl.text.trim();
      if (name.isEmpty) {
        setState(() => _error = 'Stop ${i + 1} name cannot be empty');
        return;
      }
      final lat = double.tryParse(s.latCtrl.text.trim()) ?? 22.5726;
      final lng = double.tryParse(s.lngCtrl.text.trim()) ?? 88.3639;
      final dist = double.tryParse(s.distCtrl.text.trim()) ?? (i * 3.0);

      parsedStops.add(
        BusStop(
          id: 'stop_${DateTime.now().millisecondsSinceEpoch}_$i',
          name: name,
          latitude: lat,
          longitude: lng,
          scheduledTime:
              s.timeCtrl.text.trim().isEmpty ? '--:--' : s.timeCtrl.text.trim(),
          distanceKm: dist,
        ),
      );
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final origin = parsedStops.first.name;
    final destination = parsedStops.last.name;
    final busId =
        'bus_${busNumber.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}';

    final route = BusRoute(
      busId: busId,
      busNumber: busNumber,
      routeName: '$origin → $destination',
      origin: origin,
      destination: destination,
      stops: parsedStops,
    );

    await widget.routesController.addRoute(route);
    if (!mounted) return;
    Navigator.of(context).pop(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _driverDarkBlue,
        foregroundColor: Colors.white,
        title: const Text('Add New Bus Route'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.white,
            elevation: 0.5,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                controller: _busNumberCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Bus Number (e.g. 215A, KB-16)',
                  prefixIcon: Icon(Icons.directions_bus),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Route Stops (${_stops.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _stops.add(
                      _StopDraft(
                        name: 'Stop ${_stops.length + 1}',
                        distance: '${_stops.length * 3}',
                      ),
                    );
                  });
                },
                icon: const Icon(Icons.add_location_alt),
                label: const Text('Add Stop'),
              ),
            ],
          ),
          ...List.generate(_stops.length, (index) {
            final draft = _stops[index];
            return Card(
              color: Colors.white,
              elevation: 0.5,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          'Stop ${index + 1}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () => _fillCurrentGps(draft),
                          icon: const Icon(Icons.my_location, size: 16),
                          label: const Text(
                            'Use GPS',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        if (_stops.length > 2)
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.redAccent),
                            onPressed: () {
                              setState(() {
                                _stops.removeAt(index).dispose();
                              });
                            },
                          ),
                      ],
                    ),
                    TextField(
                      controller: draft.nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Stop Name',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: draft.timeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Time',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: draft.distCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Distance (km)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: draft.latCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Latitude',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: draft.lngCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Longitude',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveRoute,
            style: FilledButton.styleFrom(
              backgroundColor: _driverDarkBlue,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: const Icon(Icons.cloud_upload),
            label: Text(
              _isSaving ? 'PUBLISHING ROUTE...' : 'PUBLISH ROUTE TO LIVE APP',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
