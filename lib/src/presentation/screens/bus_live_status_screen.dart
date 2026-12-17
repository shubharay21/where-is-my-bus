import 'package:material_ui/material_ui.dart';

import '../../models/bus_models.dart';
import '../../services/bus_location_service.dart';
import '../widgets/live_route_map.dart';

const Color _transitBlue = Color(0xFF1565C0);

/// "Where Is My Train"-style live bus timeline and coordinate map screen.
class BusLiveStatusScreen extends StatefulWidget {
  const BusLiveStatusScreen({
    super.key,
    required this.route,
    required this.locationService,
  });

  final BusRoute route;
  final BusLocationService locationService;

  @override
  State<BusLiveStatusScreen> createState() => _BusLiveStatusScreenState();
}

class _BusLiveStatusScreenState extends State<BusLiveStatusScreen> {
  @override
  void initState() {
    super.initState();
    widget.locationService.startPassengerTracking(widget.route.busId);
  }

  @override
  void dispose() {
    widget.locationService.stopPassengerTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _transitBlue,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bus ${widget.route.busNumber}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              widget.route.routeName,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.locationService,
        builder: (context, _) {
          final loc = widget.locationService.locationFor(widget.route.busId);
          final nearestIdx = loc != null
              ? widget.locationService.nearestStopIndex(widget.route, loc)
              : 0;
          final currentStop = widget.route.stops[nearestIdx];

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Live Map
              LiveRouteMap(route: widget.route, liveLocation: loc),
              const SizedBox(height: 12),

              // Live status banner
              Card(
                color: Colors.white,
                elevation: 0.5,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (loc?.isLive ?? false)
                              ? Colors.green.withValues(alpha: 0.14)
                              : Colors.orange.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.directions_bus,
                          color: (loc?.isLive ?? false)
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (loc?.isLive ?? false)
                                  ? 'LIVE • Near ${currentStop.name}'
                                  : 'Last seen near ${currentStop.name}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              loc != null
                                  ? 'Driver: ${loc.driverName} • Speed: ${loc.speedKmh.toStringAsFixed(0)} km/h'
                                  : 'Waiting for driver GPS signal...',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Stop-by-stop timeline
              Card(
                color: Colors.white,
                elevation: 0.5,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'LIVE ROUTE TIMELINE',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...List.generate(widget.route.stops.length, (index) {
                        final stop = widget.route.stops[index];
                        final isPassed = index < nearestIdx;
                        final isCurrent = index == nearestIdx;
                        final isLast = index == widget.route.stops.length - 1;

                        final distKm = loc != null
                            ? BusLocationService.distanceKm(
                                loc.latitude,
                                loc.longitude,
                                stop.latitude,
                                stop.longitude,
                              )
                            : 0.0;
                        final etaMin = loc != null && loc.speedKmh > 3
                            ? ((distKm / loc.speedKmh) * 60).round()
                            : (index - nearestIdx) * 8;

                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Timeline rail
                              SizedBox(
                                width: 32,
                                child: Column(
                                  children: [
                                    Container(
                                      width: isCurrent ? 22 : 14,
                                      height: isCurrent ? 22 : 14,
                                      decoration: BoxDecoration(
                                        color: isCurrent
                                            ? Colors.green
                                            : isPassed
                                                ? _transitBlue
                                                : Colors.white,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isCurrent
                                              ? Colors.green
                                              : _transitBlue,
                                          width: 2.5,
                                        ),
                                      ),
                                      child: isCurrent
                                          ? const Icon(
                                              Icons.directions_bus,
                                              size: 13,
                                              color: Colors.white,
                                            )
                                          : isPassed
                                              ? const Icon(
                                                  Icons.check,
                                                  size: 9,
                                                  color: Colors.white,
                                                )
                                              : null,
                                    ),
                                    if (!isLast)
                                      Expanded(
                                        child: Container(
                                          width: 3,
                                          color: isPassed
                                              ? _transitBlue
                                              : Colors.grey.shade300,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 18),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              stop.name,
                                              style: TextStyle(
                                                fontWeight: isCurrent
                                                    ? FontWeight.bold
                                                    : FontWeight.w600,
                                                fontSize: isCurrent ? 15 : 14,
                                                color: isCurrent
                                                    ? Colors.green.shade800
                                                    : Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${stop.distanceKm.toStringAsFixed(1)} km • Sched: ${stop.scheduledTime}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isCurrent)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            'HERE',
                                            style: TextStyle(
                                              color: Colors.green,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                            ),
                                          ),
                                        )
                                      else if (!isPassed && etaMin > 0)
                                        Text(
                                          '~$etaMin min',
                                          style: const TextStyle(
                                            color: _transitBlue,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        )
                                      else
                                        const Text(
                                          'Departed',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 11,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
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
