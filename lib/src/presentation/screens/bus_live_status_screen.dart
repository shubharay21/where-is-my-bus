import 'package:material_ui/material_ui.dart';

import '../../services/bus_location_service.dart';
import '../widgets/live_route_map.dart';

const Color _transitBlue = Color(0xFF1565C0);

/// Shows a single bus's real-time current location on OpenStreetMap.
class BusLiveStatusScreen extends StatelessWidget {
  const BusLiveStatusScreen({
    super.key,
    required this.busId,
    required this.busNumber,
    required this.locationService,
  });

  final String busId;
  final String busNumber;
  final BusLocationService locationService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _transitBlue,
        foregroundColor: Colors.white,
        title: Text(
          'Bus $busNumber • Live Location',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: ListenableBuilder(
        listenable: locationService,
        builder: (context, _) {
          final loc = locationService.locationFor(busId);
          final isLive = loc?.isLive ?? false;

          return Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Card(
                  color: Colors.white,
                  elevation: 0.5,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: (isLive ? Colors.green : Colors.orange)
                          .withValues(alpha: 0.14),
                      child: Icon(
                        Icons.directions_bus,
                        color: isLive ? Colors.green : Colors.orange,
                      ),
                    ),
                    title: Text(
                      isLive
                          ? 'LIVE • Bus $busNumber'
                          : 'OFFLINE • Bus $busNumber',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      loc != null
                          ? 'Driver: ${loc.driverName} • ${loc.speedKmh.toStringAsFixed(0)} km/h'
                          : 'Waiting for driver GPS...',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: LiveBusMap(
                    busNumber: busNumber,
                    liveLocation: loc,
                    height: double.infinity,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
