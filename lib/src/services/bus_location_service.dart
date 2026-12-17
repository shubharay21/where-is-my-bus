import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../data/bus_routes_catalog.dart';
import '../models/bus_models.dart';

/// Manages real-time bus GPS broadcasting (Driver) and tracking (Passenger).
class BusLocationService extends ChangeNotifier {
  BusLocationService({
    http.Client? httpClient,
    String firebaseUrl = defaultFirebaseUrl,
  })  : _client = httpClient ?? http.Client(),
        _firebaseUrl = firebaseUrl.trim().replaceAll(RegExp(r'/$'), '') {
    _seedInitialDemoLocations();
  }

  static const String defaultFirebaseUrl =
      'https://where-is-my-bus-e544b-default-rtdb.firebaseio.com';

  final http.Client _client;
  final Map<String, BusLiveLocation> _locations = {};

  StreamSubscription<Position>? _gpsSub;
  Timer? _simTimer;
  Timer? _pollTimer;

  String _firebaseUrl;
  bool _isBroadcasting = false;
  bool _isSimulated = false;
  String? _broadcastBusId;
  String? _gpsError;

  String get firebaseUrl => _firebaseUrl;
  bool get isBroadcasting => _isBroadcasting;
  bool get isSimulated => _isSimulated;
  String? get broadcastBusId => _broadcastBusId;
  String? get gpsError => _gpsError;

  void _seedInitialDemoLocations() {
    for (final route in BusRoutesCatalog.routes) {
      final stop = route.stops[1];
      _locations[route.busId] = BusLiveLocation(
        busId: route.busId,
        driverName: 'Demo Driver',
        latitude: stop.latitude,
        longitude: stop.longitude,
        speedKmh: 28.0,
        isLive: true,
        updatedAt: DateTime.now(),
      );
    }
  }

  BusLiveLocation? locationFor(String busId) => _locations[busId];

  void setFirebaseUrl(String url) {
    _firebaseUrl = url.trim().replaceAll(RegExp(r'/$'), '');
    notifyListeners();
  }

  /// Starts real GPS broadcasting from the Driver's phone using Geolocator.
  Future<bool> startDriverGpsBroadcast({
    required String busId,
    required String driverName,
  }) async {
    await stopBroadcast();
    _gpsError = null;

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _gpsError = 'Location services are disabled on this device.';
        notifyListeners();
        return false;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _gpsError = 'Location permission denied. Enable it in Settings.';
        notifyListeners();
        return false;
      }

      _isBroadcasting = true;
      _isSimulated = false;
      _broadcastBusId = busId;
      notifyListeners();

      final initial = await Geolocator.getCurrentPosition();
      _publishLocation(
        BusLiveLocation(
          busId: busId,
          driverName: driverName,
          latitude: initial.latitude,
          longitude: initial.longitude,
          speedKmh: math.max(0, initial.speed * 3.6),
          isLive: true,
          updatedAt: DateTime.now(),
        ),
      );

      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((pos) {
        _publishLocation(
          BusLiveLocation(
            busId: busId,
            driverName: driverName,
            latitude: pos.latitude,
            longitude: pos.longitude,
            speedKmh: math.max(0, pos.speed * 3.6),
            isLive: true,
            updatedAt: DateTime.now(),
          ),
        );
      });

      return true;
    } catch (e) {
      _gpsError = 'GPS error: $e';
      _isBroadcasting = false;
      notifyListeners();
      return false;
    }
  }

  /// Simulates live driver movement along the route for instant demo/testing.
  void startSimulatedBroadcast({
    required String busId,
    required String driverName,
  }) {
    _gpsSub?.cancel();
    _simTimer?.cancel();

    final route = BusRoutesCatalog.byId(busId);
    var stopIndex = 0;
    var progress = 0.0;

    _isBroadcasting = true;
    _isSimulated = true;
    _broadcastBusId = busId;
    _gpsError = null;

    _simTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      final currentStop = route.stops[stopIndex];
      final nextStop = route.stops[(stopIndex + 1) % route.stops.length];

      final lat = currentStop.latitude +
          (nextStop.latitude - currentStop.latitude) * progress;
      final lng = currentStop.longitude +
          (nextStop.longitude - currentStop.longitude) * progress;

      _publishLocation(
        BusLiveLocation(
          busId: busId,
          driverName: driverName,
          latitude: lat,
          longitude: lng,
          speedKmh: 32.0,
          isLive: true,
          updatedAt: DateTime.now(),
        ),
      );

      progress += 0.35;
      if (progress >= 1.0) {
        progress = 0.0;
        stopIndex = (stopIndex + 1) % route.stops.length;
      }
    });

    notifyListeners();
  }

  Future<void> stopBroadcast() async {
    await _gpsSub?.cancel();
    _gpsSub = null;
    _simTimer?.cancel();
    _simTimer = null;

    if (_broadcastBusId != null && _locations.containsKey(_broadcastBusId)) {
      final prev = _locations[_broadcastBusId]!;
      await _publishLocation(
        BusLiveLocation(
          busId: prev.busId,
          driverName: prev.driverName,
          latitude: prev.latitude,
          longitude: prev.longitude,
          speedKmh: 0.0,
          isLive: false,
          updatedAt: DateTime.now(),
        ),
      );
    }

    _isBroadcasting = false;
    _isSimulated = false;
    _broadcastBusId = null;
    notifyListeners();
  }

  /// Starts polling Firebase RTDB (if configured) for a specific bus.
  void startPassengerTracking(String busId) {
    _pollTimer?.cancel();
    if (_firebaseUrl.isEmpty) return;

    _fetchRemoteLocation(busId);
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _fetchRemoteLocation(busId);
    });
  }

  void stopPassengerTracking() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _publishLocation(BusLiveLocation loc) async {
    _locations[loc.busId] = loc;
    notifyListeners();

    if (_firebaseUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('$_firebaseUrl/buses/${loc.busId}.json');
        await _client.put(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(loc.toJson()),
        );
      } catch (_) {
        // Keep local state updated even if offline.
      }
    }
  }

  Future<void> _fetchRemoteLocation(String busId) async {
    if (_firebaseUrl.isEmpty) return;
    try {
      final uri = Uri.parse('$_firebaseUrl/buses/$busId.json');
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && res.body != 'null') {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        _locations[busId] = BusLiveLocation.fromJson(json);
        notifyListeners();
      }
    } catch (_) {
      // Ignore transient network errors during polling.
    }
  }

  /// Haversine distance in kilometers between two coordinates.
  static double distanceKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Finds the closest stop index to [loc] along [route].
  int nearestStopIndex(BusRoute route, BusLiveLocation loc) {
    var bestIndex = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < route.stops.length; i++) {
      final stop = route.stops[i];
      final dist = distanceKm(
        loc.latitude,
        loc.longitude,
        stop.latitude,
        stop.longitude,
      );
      if (dist < bestDist) {
        bestDist = dist;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _simTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }
}
