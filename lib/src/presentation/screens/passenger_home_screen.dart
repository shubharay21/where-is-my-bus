import 'package:material_ui/material_ui.dart';

import '../../data/bus_routes_catalog.dart';
import '../../models/bus_models.dart';
import '../../services/bus_location_service.dart';
import '../../state/auth_controller.dart';
import 'bus_live_status_screen.dart';

const Color _transitBlue = Color(0xFF1565C0);

/// Passenger home screen to search and track buses in real time.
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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BusRoute> get _filteredRoutes {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return BusRoutesCatalog.routes;
    return BusRoutesCatalog.routes.where((route) {
      final matchesHeader = route.busNumber.toLowerCase().contains(q) ||
          route.routeName.toLowerCase().contains(q);
      final matchesStop =
          route.stops.any((s) => s.name.toLowerCase().contains(q));
      return matchesHeader || matchesStop;
    }).toList();
  }

  void _openFirebaseSettings() {
    final ctrl =
        TextEditingController(text: widget.locationService.firebaseUrl);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cloud Sync (Firebase RTDB)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Optional: Paste your Firebase Realtime Database URL to sync real driver GPS across phones.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                hintText: 'https://your-app.firebaseio.com',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              widget.locationService.setFirebaseUrl(ctrl.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routes = _filteredRoutes;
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
            tooltip: 'Cloud Sync Settings',
            onPressed: _openFirebaseSettings,
            icon: const Icon(Icons.cloud_sync_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: widget.auth.logout,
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
                hintText: 'Search bus number (45B) or stop (Sealdah)...',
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
                if (routes.isEmpty) {
                  return const Center(
                    child: Text('No matching bus routes found.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: routes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final route = routes[index];
                    final loc = widget.locationService.locationFor(route.busId);
                    final nearestIdx = loc != null
                        ? widget.locationService.nearestStopIndex(route, loc)
                        : 0;
                    final currentStop = route.stops[nearestIdx].name;

                    return Card(
                      color: Colors.white,
                      elevation: 0.5,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BusLiveStatusScreen(
                                route: route,
                                locationService: widget.locationService,
                              ),
                            ),
                          );
                        },
                        leading: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: _transitBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            route.busNumber,
                            style: const TextStyle(
                              color: _transitBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        title: Text(
                          route.routeName,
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
                                  color: (loc?.isLive ?? false)
                                      ? Colors.green.withValues(alpha: 0.14)
                                      : Colors.orange.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  (loc?.isLive ?? false) ? 'LIVE' : 'OFFLINE',
                                  style: TextStyle(
                                    color: (loc?.isLive ?? false)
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
                                  'Near $currentStop',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
