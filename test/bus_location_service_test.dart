import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:where_is_my_bus/src/services/bus_location_service.dart';

void main() {
  group('BusLocationService', () {
    test('fetches live bus locations from Firebase buses.json', () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'bus_kb_16': {
              'busId': 'bus_kb_16',
              'busNumber': 'KB-16',
              'driverName': 'Ramesh',
              'latitude': 22.5839,
              'longitude': 88.3426,
              'speedKmh': 34.0,
              'isLive': true,
              'updatedAt': DateTime.now().toIso8601String(),
            },
          }),
          200,
        );
      });

      final service = BusLocationService(
        httpClient: mockClient,
        firebaseUrl: 'https://example.firebaseio.com',
      );

      await service.fetchAllRemoteBuses();
      expect(service.allBuses, hasLength(1));
      expect(service.allBuses.first.busNumber, 'KB-16');
      expect(service.allBuses.first.isLive, isTrue);
      service.dispose();
    });
  });
}
