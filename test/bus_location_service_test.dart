import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/data/bus_routes_catalog.dart';
import 'package:where_is_my_bus/src/models/bus_models.dart';
import 'package:where_is_my_bus/src/services/bus_location_service.dart';

void main() {
  group('BusLocationService', () {
    test('finds nearest stop index based on coordinates', () {
      final service = BusLocationService();
      final route = BusRoutesCatalog.routes.first; // 45B
      final sealdah = route.stops[2]; // Sealdah

      final idx = service.nearestStopIndex(
        route,
        BusLiveLocation(
          busId: route.busId,
          driverName: 'Driver',
          latitude: sealdah.latitude,
          longitude: sealdah.longitude,
          speedKmh: 30,
          isLive: true,
          updatedAt: DateTime.now(),
        ),
      );

      expect(idx, 2);
      service.dispose();
    });
  });
}
