import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../data/bus_routes_catalog.dart';
import '../models/bus_models.dart';
import '../services/bus_location_service.dart';

/// Manages bus routes dynamically, synced with Firebase RTDB `routes/` node.
class RoutesController extends ChangeNotifier {
  RoutesController({
    http.Client? httpClient,
    String firebaseUrl = BusLocationService.defaultFirebaseUrl,
  })  : _client = httpClient ?? http.Client(),
        _firebaseUrl = firebaseUrl.trim().replaceAll(RegExp(r'/$'), ''),
        _routes = List<BusRoute>.from(BusRoutesCatalog.routes);

  final http.Client _client;
  final String _firebaseUrl;
  final List<BusRoute> _routes;
  bool _isSyncing = false;

  List<BusRoute> get routes => List.unmodifiable(_routes);
  bool get isSyncing => _isSyncing;

  BusRoute byId(String busId) {
    return _routes.firstWhere(
      (r) => r.busId == busId,
      orElse: () => _routes.first,
    );
  }

  /// Fetches custom routes from Firebase RTDB `routes/` and merges with defaults.
  Future<void> syncFromFirebase() async {
    if (_firebaseUrl.isEmpty) return;
    _isSyncing = true;
    notifyListeners();

    try {
      final uri = Uri.parse('$_firebaseUrl/routes.json');
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 && res.body != 'null') {
        final map = jsonDecode(res.body) as Map<String, dynamic>;
        final remoteRoutes = <BusRoute>[];
        for (final entry in map.values) {
          if (entry is Map<String, dynamic>) {
            final route = BusRoute.fromJson(entry);
            if (route.busId.isNotEmpty && route.stops.isNotEmpty) {
              remoteRoutes.add(route);
            }
          }
        }
        if (remoteRoutes.isNotEmpty) {
          for (final remote in remoteRoutes) {
            final idx = _routes.indexWhere((r) => r.busId == remote.busId);
            if (idx >= 0) {
              _routes[idx] = remote;
            } else {
              _routes.add(remote);
            }
          }
        }
      }
    } catch (_) {
      // Keep local routes when offline.
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Adds a new bus route locally and persists it to Firebase RTDB `routes/`.
  Future<void> addRoute(BusRoute route) async {
    final idx = _routes.indexWhere((r) => r.busId == route.busId);
    if (idx >= 0) {
      _routes[idx] = route;
    } else {
      _routes.insert(0, route);
    }
    notifyListeners();

    if (_firebaseUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('$_firebaseUrl/routes/${route.busId}.json');
        await _client
            .put(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(route.toJson()),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Retained locally if offline.
      }
    }
  }
}
