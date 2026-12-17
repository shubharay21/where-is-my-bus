import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/bus_models.dart';

/// Manages real-time bus GPS broadcasting (Driver) and live tracking (Passenger).
class BusLocationService extends ChangeNotifier {
  BusLocationService({
    http.Client? httpClient,
    String firebaseUrl = defaultFirebaseUrl,
  })  : _client = httpClient ?? http.Client(),
        _firebaseUrl = firebaseUrl.trim().replaceAll(RegExp(r'/$'), '');

  static const String defaultFirebaseUrl =
      'https://where-is-my-bus-e544b-default-rtdb.firebaseio.com';

  final http.Client _client;
  final Map<String, BusLiveLocation> _locations = {};

  StreamSubscription<Position>? _gpsSub;
  Timer? _pollTimer;

  String _firebaseUrl;
  bool _isBroadcasting = false;
  String? _broadcastBusId;
  String? _gpsError;

  String get firebaseUrl => _firebaseUrl;
  bool get isBroadcasting => _isBroadcasting;
  String? get broadcastBusId => _broadcastBusId;
  String? get gpsError => _gpsError;

  List<BusLiveLocation> get allBuses {
    final list = _locations.values.toList();
    list.sort((a, b) {
      if (a.isLive != b.isLive) return a.isLive ? -1 : 1;
      return a.busNumber.compareTo(b.busNumber);
    });
    return list;
  }

  BusLiveLocation? locationFor(String busId) => _locations[busId];

  void setFirebaseUrl(String url) {
    _firebaseUrl = url.trim().replaceAll(RegExp(r'/$'), '');
    notifyListeners();
  }

  /// Starts real GPS broadcasting from the Driver's phone using Geolocator.
  Future<bool> startDriverGpsBroadcast({
    required String busId,
    required String busNumber,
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
      _broadcastBusId = busId;
      notifyListeners();

      final initial = await Geolocator.getCurrentPosition();
      await _publishLocation(
        BusLiveLocation(
          busId: busId,
          busNumber: busNumber,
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
          distanceFilter: 5,
        ),
      ).listen((pos) {
        _publishLocation(
          BusLiveLocation(
            busId: busId,
            busNumber: busNumber,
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

  Future<void> stopBroadcast() async {
    await _gpsSub?.cancel();
    _gpsSub = null;

    if (_broadcastBusId != null && _locations.containsKey(_broadcastBusId)) {
      final prev = _locations[_broadcastBusId]!;
      await _publishLocation(
        BusLiveLocation(
          busId: prev.busId,
          busNumber: prev.busNumber,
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
    _broadcastBusId = null;
    notifyListeners();
  }

  /// Polls all buses from Firebase RTDB `buses.json` every 3 seconds.
  void startPassengerPolling() {
    _pollTimer?.cancel();
    if (_firebaseUrl.isEmpty) return;

    fetchAllRemoteBuses();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      fetchAllRemoteBuses();
    });
  }

  void stopPassengerPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> fetchAllRemoteBuses() async {
    if (_firebaseUrl.isEmpty) return;
    try {
      final uri = Uri.parse('$_firebaseUrl/buses.json');
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && res.body != 'null') {
        final map = jsonDecode(res.body) as Map<String, dynamic>;
        for (final entry in map.values) {
          if (entry is Map<String, dynamic>) {
            final loc = BusLiveLocation.fromJson(entry);
            if (loc.busId.isNotEmpty) {
              _locations[loc.busId] = loc;
            }
          }
        }
        notifyListeners();
      }
    } catch (_) {
      // Ignore transient network errors during polling.
    }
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

  @override
  void dispose() {
    _gpsSub?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }
}
