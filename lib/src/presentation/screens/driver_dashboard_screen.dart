import 'package:material_ui/material_ui.dart';

import '../../data/bus_routes_catalog.dart';
import '../../services/bus_location_service.dart';
import '../../state/auth_controller.dart';
import '../widgets/live_route_map.dart';

const Color _driverDarkBlue = Color(0xFF0D47A1);

/// Driver console for broadcasting real-time GPS location to passengers.
class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({
    super.key,
    required this.auth,
    required this.locationService,
  });

  final AuthController auth;
  final BusLocationService locationService;

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  late String _selectedBusId;

  @override
  void initState() {
    super.initState();
    _selectedBusId = widget.auth.currentUser?.assignedBusId ?? 'bus_45b';
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.auth.currentUser;
    final route = BusRoutesCatalog.byId(_selectedBusId);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _driverDarkBlue,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Driver Console',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              user?.name ?? 'Bus Driver',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await widget.locationService.stopBroadcast();
              widget.auth.logout();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.locationService,
        builder: (context, _) {
          final isLive = widget.locationService.isBroadcasting;
          final liveLoc = widget.locationService.locationFor(_selectedBusId);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: Colors.white,
                elevation: 0.5,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Assigned Bus Route',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedBusId,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: BusRoutesCatalog.routes.map((r) {
                          return DropdownMenuItem(
                            value: r.busId,
                            child: Text('${r.busNumber} • ${r.routeName}'),
                          );
                        }).toList(),
                        onChanged: isLive
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedBusId = val);
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Broadcast Status Card
              Card(
                color: isLive ? const Color(0xFFECFDF5) : Colors.white,
                elevation: 0.5,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isLive ? Icons.sensors : Icons.sensors_off,
                            color: isLive ? Colors.green : Colors.grey,
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isLive
                                      ? (widget.locationService.isSimulated
                                          ? 'BROADCASTING (DEMO ROUTE)'
                                          : 'BROADCASTING LIVE GPS')
                                      : 'BROADCAST STOPPED',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isLive
                                        ? Colors.green.shade800
                                        : Colors.black87,
                                  ),
                                ),
                                Text(
                                  isLive
                                      ? 'Passengers on Bus ${route.busNumber} can see your location'
                                      : 'Start GPS or Demo Simulation to share location',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (widget.locationService.gpsError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          widget.locationService.gpsError!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (!isLive) ...[
                        FilledButton.icon(
                          onPressed: () {
                            widget.locationService.startDriverGpsBroadcast(
                              busId: _selectedBusId,
                              driverName: user?.name ?? 'Driver',
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.my_location),
                          label: const Text('START LIVE GPS BROADCAST'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () {
                            widget.locationService.startSimulatedBroadcast(
                              busId: _selectedBusId,
                              driverName: user?.name ?? 'Driver',
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.play_circle_outline),
                          label: const Text('START DEMO ROUTE SIMULATION'),
                        ),
                      ] else
                        FilledButton.icon(
                          onPressed: widget.locationService.stopBroadcast,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.stop_circle_outlined),
                          label: const Text('STOP BROADCAST'),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LiveRouteMap(route: route, liveLocation: liveLoc),
            ],
          );
        },
      ),
    );
  }
}
