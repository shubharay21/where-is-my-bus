import 'package:material_ui/material_ui.dart';

import '../../models/bus_models.dart';
import '../../services/bus_location_service.dart';
import '../../services/famous_locations_service.dart';
import '../../state/auth_controller.dart';
import 'bus_live_status_screen.dart';

const Color _transitBlue = Color(0xFF1565C0);

/// Passenger home screen listing active/registered buses to view on the map.
class PassengerHomeScreen extends StatefulWidget {
  const PassengerHomeScreen({
    super.key,
    required this.auth,
    required this.locationService,
  });

  final AuthController auth;
  final BusLocationService locationService;

  @override
  State<PassengerHomeScreen> createState() => _PassengerHomeScreenState();
}

class _PassengerHomeScreenState extends State<PassengerHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    widget.locationService.startPassengerPolling();
  }

  @override
  void dispose() {
    widget.locationService.stopPassengerPolling();
    _searchController.dispose();
    super.dispose();
  }

  List<BusLiveLocation> _filterBuses(List<BusLiveLocation> buses) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return buses;
    return buses.where((b) {
      return b.busNumber.toLowerCase().contains(q) ||
          b.driverName.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.auth.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _transitBlue,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Where Is My Bus',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            Text(
              'Signed in as ${user?.name ?? 'Passenger'}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: widget.locationService.fetchAllRemoteBuses,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to log out?'),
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
                await widget.auth.logout();
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: _transitBlue,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Search bus number (e.g. KB-16, 45B)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.locationService,
              builder: (context, _) {
                final buses = _filterBuses(widget.locationService.allBuses);
                if (buses.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.directions_bus_outlined,
                            size: 56,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'No live buses found right now',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'When a Bus Driver starts GPS broadcast, the bus will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed:
                                widget.locationService.fetchAllRemoteBuses,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Check Again'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: widget.locationService.fetchAllRemoteBuses,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: buses.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final bus = buses[index];
                      final nearby = FamousLocationsService.findNearby(
                        latitude: bus.latitude,
                        longitude: bus.longitude,
                        radiusKm: 8.0,
                        limit: 1,
                      );
                      final subtitleText = nearby.isNotEmpty
                          ? 'Near ${nearby.first.location.name} (${nearby.first.distanceKm.toStringAsFixed(1)} km)'
                          : '${bus.latitude.toStringAsFixed(4)}, ${bus.longitude.toStringAsFixed(4)}';
                      return Card(
                        color: Colors.white,
                        elevation: 0.5,
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => BusLiveStatusScreen(
                                  busId: bus.busId,
                                  busNumber: bus.busNumber,
                                  locationService: widget.locationService,
                                ),
                              ),
                            );
                          },
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: _transitBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.directions_bus,
                              color: _transitBlue,
                              size: 28,
                            ),
                          ),
                          title: Text(
                            '${bus.busNumber} • ${bus.driverName}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: bus.isLive
                                        ? Colors.green.withValues(alpha: 0.14)
                                        : Colors.orange.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    bus.isLive ? 'LIVE' : 'OFFLINE',
                                    style: TextStyle(
                                      color: bus.isLive
                                          ? Colors.green.shade700
                                          : Colors.orange.shade800,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '$subtitleText • ${bus.speedKmh.toStringAsFixed(0)} km/h',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          trailing: const Icon(Icons.map_outlined),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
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
      ),
    );
  }
}
