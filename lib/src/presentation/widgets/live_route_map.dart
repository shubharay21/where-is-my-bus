import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/bus_models.dart';

/// Interactive OpenStreetMap widget showing route stops and live Driver GPS.
class LiveRouteMap extends StatefulWidget {
  const LiveRouteMap({
    super.key,
    required this.route,
    required this.liveLocation,
  });

  final BusRoute route;
  final BusLiveLocation? liveLocation;

  @override
  State<LiveRouteMap> createState() => _LiveRouteMapState();
}

class _LiveRouteMapState extends State<LiveRouteMap> {
  final MapController _mapController = MapController();

  LatLng get _busLatLng {
    if (widget.liveLocation != null) {
      return LatLng(
        widget.liveLocation!.latitude,
        widget.liveLocation!.longitude,
      );
    }
    final first = widget.route.stops.first;
    return LatLng(first.latitude, first.longitude);
  }

  void _centerOnBus() {
    _mapController.move(_busLatLng, 13.5);
  }

  @override
  Widget build(BuildContext context) {
    final stopPoints = widget.route.stops
        .map((s) => LatLng(s.latitude, s.longitude))
        .toList();
    final busPos = _busLatLng;
    final isLive = widget.liveLocation?.isLive ?? false;

    return Container(
      height: 270,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: busPos,
              initialZoom: 12.6,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.where_is_my_bus',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: stopPoints,
                    strokeWidth: 4.5,
                    color: const Color(0xFF1565C0),
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  // Stop markers
                  ...widget.route.stops.map((stop) {
                    return Marker(
                      point: LatLng(stop.latitude, stop.longitude),
                      width: 24,
                      height: 24,
                      child: Tooltip(
                        message: '${stop.name} (${stop.scheduledTime})',
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF1565C0),
                              width: 2.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.circle,
                            size: 8,
                            color: Color(0xFF1565C0),
                          ),
                        ),
                      ),
                    );
                  }),
                  // Live Bus Driver Marker
                  if (widget.liveLocation != null)
                    Marker(
                      point: busPos,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: (isLive ? Colors.green : Colors.orange)
                              .withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: isLive
                                ? const Color(0xFF16A34A)
                                : Colors.orange.shade700,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.directions_bus,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          // Center-on-Bus button
          Positioned(
            top: 10,
            right: 10,
            child: FloatingActionButton.small(
              heroTag: 'center_bus_${widget.route.busId}',
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1565C0),
              tooltip: 'Center on Bus',
              onPressed: _centerOnBus,
              child: const Icon(Icons.my_location),
            ),
          ),
          // Live GPS telemetry pill
          if (widget.liveLocation != null)
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${isLive ? "LIVE" : "LAST"} • '
                  '${widget.liveLocation!.latitude.toStringAsFixed(4)}, '
                  '${widget.liveLocation!.longitude.toStringAsFixed(4)} • '
                  '${widget.liveLocation!.speedKmh.toStringAsFixed(0)} km/h',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
