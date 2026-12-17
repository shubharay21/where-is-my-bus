import 'package:material_ui/material_ui.dart';

import '../../services/bus_location_service.dart';
import '../../state/auth_controller.dart';
import '../widgets/live_route_map.dart';

const Color _driverDarkBlue = Color(0xFF0D47A1);

/// Driver console locked to the driver's single assigned bus number.
class DriverDashboardScreen extends StatelessWidget {
  const DriverDashboardScreen({
    super.key,
    required this.auth,
    required this.locationService,
  });

  final AuthController auth;
  final BusLocationService locationService;

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;
    final busId = user?.assignedBusId ?? 'bus_kb_16';
    final busNumber = user?.assignedBusNumber ?? 'KB-16';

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
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text(
                    'Stop GPS broadcast and log out of Driver Console?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Logout'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await locationService.stopBroadcast();
                await auth.logout();
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: locationService,
        builder: (context, _) {
          final isLive = locationService.isBroadcasting;
          final liveLoc = locationService.locationFor(busId);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: Colors.white,
                elevation: 0.5,
                child: ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _driverDarkBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.directions_bus,
                      color: _driverDarkBlue,
                      size: 26,
                    ),
                  ),
                  title: const Text(
                    'Assigned Route (Locked)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    busNumber,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.lock_outline,
                    color: _driverDarkBlue,
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
                                      ? 'BROADCASTING LIVE GPS'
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
                                      ? 'Passengers can see Bus $busNumber live on the map'
                                      : 'Tap below to share your current GPS location',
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
                      if (locationService.gpsError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          locationService.gpsError!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (!isLive)
                        FilledButton.icon(
                          onPressed: () {
                            locationService.startDriverGpsBroadcast(
                              busId: busId,
                              busNumber: busNumber,
                              driverName: user?.name ?? 'Driver',
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.my_location),
                          label: const Text('START LIVE GPS BROADCAST'),
                        )
                      else
                        FilledButton.icon(
                          onPressed: locationService.stopBroadcast,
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
              LiveBusMap(
                busNumber: busNumber,
                liveLocation: liveLoc,
                height: 320,
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Developed by Shubhadeep Ray',
                  style: TextStyle(
                    color: Colors.black45,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
