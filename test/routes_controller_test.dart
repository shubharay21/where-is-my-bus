import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/models/bus_models.dart';
import 'package:where_is_my_bus/src/state/routes_controller.dart';

void main() {
  group('RoutesController', () {
    test('adds a new dynamic bus route with stops', () async {
      final controller = RoutesController(firebaseUrl: '');
      final initialCount = controller.routes.length;

      const newRoute = BusRoute(
        busId: 'bus_215a',
        busNumber: '215A',
        routeName: 'Howrah → Salt Lake',
        origin: 'Howrah',
        destination: 'Salt Lake',
        stops: [
          BusStop(
            id: 's1',
            name: 'Howrah',
            latitude: 22.5839,
            longitude: 88.3426,
            scheduledTime: '08:00 AM',
            distanceKm: 0,
          ),
          BusStop(
            id: 's2',
            name: 'Salt Lake',
            latitude: 22.5735,
            longitude: 88.4331,
            scheduledTime: '08:50 AM',
            distanceKm: 15,
          ),
        ],
      );

      await controller.addRoute(newRoute);
      expect(controller.routes.length, initialCount + 1);
      expect(controller.byId('bus_215a').busNumber, '215A');
    });
  });
}
