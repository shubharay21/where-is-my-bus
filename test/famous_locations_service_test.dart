import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/services/famous_locations_service.dart';

void main() {
  group('FamousLocationsService', () {
    test('finds closest famous locations sorted by distance', () {
      // Coordinates right near Biswa Bangla Gate (Newtown)
      final nearby = FamousLocationsService.findNearby(
        latitude: 22.5806,
        longitude: 88.4586,
        radiusKm: 5.0,
        limit: 3,
      );

      expect(nearby, isNotEmpty);
      expect(nearby.first.location.name, 'Biswa Bangla Gate (Newtown)');
      expect(nearby.first.distanceKm, lessThan(0.1));
    });
  });
}
