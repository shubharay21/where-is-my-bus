import 'package:material_ui/material_ui.dart';

import '../../services/bus_location_service.dart';
import '../../services/famous_locations_service.dart';
import '../widgets/live_route_map.dart';

const Color _transitBlue = Color(0xFF1565C0);

/// Shows a bus's real-time current location and highlighted nearby famous places.
class BusLiveStatusScreen extends StatefulWidget {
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
  State<BusLiveStatusScreen> createState() => _BusLiveStatusScreenState();
}

class _BusLiveStatusScreenState extends State<BusLiveStatusScreen> {
  FamousLocation? _focusedLandmark;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _transitBlue,
        foregroundColor: Colors.white,
        title: Text(
          '${widget.busNumber} • Live Location',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.locationService,
        builder: (context, _) {
          final loc = widget.locationService.locationFor(widget.busId);
          final isLive = loc?.isLive ?? false;
          final nearby = loc != null
              ? FamousLocationsService.findNearby(
                  latitude: loc.latitude,
                  longitude: loc.longitude,
                  radiusKm: 10.0,
                  limit: 6,
                )
              : const <NearbyFamousLocation>[];

          final nearestText = nearby.isNotEmpty
              ? 'Near ${nearby.first.location.name} (${nearby.first.distanceKm.toStringAsFixed(1)} km)'
              : null;

          return Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                          ? 'LIVE • ${widget.busNumber}'
                          : 'OFFLINE • ${widget.busNumber}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      [
                        if (loc != null)
                          'Driver: ${loc.driverName} • ${loc.speedKmh.toStringAsFixed(0)} km/h',
                        ?nearestText,
                      ].join('\n'),
                    ),
                  ),
                ),
                if (nearby.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Nearby Famous Places (Tap to highlight on map)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: nearby.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final item = nearby[index];
                        final selected = _focusedLandmark == item.location;
                        return ActionChip(
                          avatar: Icon(
                            Icons.star,
                            size: 16,
                            color: Colors.amber.shade700,
                          ),
                          backgroundColor: selected
                              ? Colors.amber.withValues(alpha: 0.25)
                              : Colors.white,
                          side: BorderSide(
                            color: selected
                                ? Colors.amber.shade700
                                : Colors.amber.shade300,
                          ),
                          label: Text(
                            '${item.location.name} (${item.distanceKm.toStringAsFixed(1)} km)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () {
                            setState(() => _focusedLandmark = item.location);
                          },
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Expanded(
                  child: LiveBusMap(
                    busNumber: widget.busNumber,
                    liveLocation: loc,
                    nearbyLandmarks: nearby,
                    focusLandmark: _focusedLandmark,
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
