import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/bus_models.dart';
import '../../services/famous_locations_service.dart';

/// Interactive OpenStreetMap showing the Bus Driver's GPS and nearby famous places.
class LiveBusMap extends StatefulWidget {
  const LiveBusMap({
    super.key,
    required this.busNumber,
    required this.liveLocation,
    this.nearbyLandmarks = const [],
    this.focusLandmark,
    this.height = 300,
  });

  final String busNumber;
  final BusLiveLocation? liveLocation;
  final List<NearbyFamousLocation> nearbyLandmarks;
  final FamousLocation? focusLandmark;
  final double height;

  @override
  State<LiveBusMap> createState() => _LiveBusMapState();
}

class _LiveBusMapState extends State<LiveBusMap> {
  final MapController _mapController = MapController();

  LatLng get _busLatLng {
    if (widget.liveLocation != null) {
      return LatLng(
        widget.liveLocation!.latitude,
        widget.liveLocation!.longitude,
      );
    }
    return const LatLng(22.5726, 88.3639);
  }

  @override
  void didUpdateWidget(covariant LiveBusMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusLandmark != null &&
        widget.focusLandmark != oldWidget.focusLandmark) {
      _mapController.move(
        LatLng(
          widget.focusLandmark!.latitude,
          widget.focusLandmark!.longitude,
        ),
        15.0,
      );
      return;
    }

    if (widget.liveLocation != null &&
        (oldWidget.liveLocation?.latitude != widget.liveLocation!.latitude ||
            oldWidget.liveLocation?.longitude !=
                widget.liveLocation!.longitude)) {
      _mapController.move(_busLatLng, _mapController.camera.zoom);
    }
  }

  void _centerOnBus() {
    _mapController.move(_busLatLng, 15.0);
  }

  @override
  Widget build(BuildContext context) {
    final busPos = _busLatLng;
    final isLive = widget.liveLocation?.isLive ?? false;

    return Container(
      height: widget.height,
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
              initialZoom: 13.8,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.where_is_my_bus',
              ),
              MarkerLayer(
                markers: [
                  // Highlighted nearby famous location markers
                  ...widget.nearbyLandmarks.map((item) {
                    final place = item.location;
                    return Marker(
                      point: LatLng(place.latitude, place.longitude),
                      width: 140,
                      height: 48,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade700,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Text(
                              '★ ${place.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: Colors.amber.shade600,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.star,
                              size: 10,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  // Live Bus Driver marker
                  if (widget.liveLocation != null)
                    Marker(
                      point: busPos,
                      width: 96,
                      height: 64,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isLive
                                  ? const Color(0xFF16A34A)
                                  : Colors.orange.shade800,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              widget.busNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isLive
                                  ? const Color(0xFF16A34A)
                                  : Colors.orange.shade700,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2.5),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black38,
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.directions_bus,
                              size: 17,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 10,
            right: 10,
            child: FloatingActionButton.small(
              heroTag: 'center_bus_${widget.busNumber}',
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1565C0),
              tooltip: 'Center on Bus',
              onPressed: _centerOnBus,
              child: const Icon(Icons.my_location),
            ),
          ),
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
                  color: Colors.black.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${isLive ? "LIVE" : "OFFLINE"} • '
                  '${widget.liveLocation!.latitude.toStringAsFixed(5)}, '
                  '${widget.liveLocation!.longitude.toStringAsFixed(5)} • '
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
