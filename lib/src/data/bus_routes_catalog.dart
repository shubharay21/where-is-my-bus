import '../models/bus_models.dart';

/// Pre-configured bus routes with real stop coordinates.
abstract final class BusRoutesCatalog {
  static const List<BusRoute> routes = [
    BusRoute(
      busId: 'bus_45b',
      busNumber: '45B',
      routeName: 'Howrah Station → Salt Lake Sec V',
      origin: 'Howrah Station',
      destination: 'Salt Lake Sec V',
      stops: [
        BusStop(
          id: 's1',
          name: 'Howrah Station',
          latitude: 22.5839,
          longitude: 88.3426,
          scheduledTime: '08:00 AM',
          distanceKm: 0.0,
        ),
        BusStop(
          id: 's2',
          name: 'Esplanade',
          latitude: 22.5646,
          longitude: 88.3522,
          scheduledTime: '08:15 AM',
          distanceKm: 3.2,
        ),
        BusStop(
          id: 's3',
          name: 'Sealdah',
          latitude: 22.5677,
          longitude: 88.3709,
          scheduledTime: '08:28 AM',
          distanceKm: 5.8,
        ),
        BusStop(
          id: 's4',
          name: 'Ultadanga',
          latitude: 22.5937,
          longitude: 88.3935,
          scheduledTime: '08:42 AM',
          distanceKm: 9.4,
        ),
        BusStop(
          id: 's5',
          name: 'Karunamoyee',
          latitude: 22.5855,
          longitude: 88.4239,
          scheduledTime: '08:55 AM',
          distanceKm: 13.1,
        ),
        BusStop(
          id: 's6',
          name: 'Salt Lake Sec V',
          latitude: 22.5735,
          longitude: 88.4331,
          scheduledTime: '09:05 AM',
          distanceKm: 15.6,
        ),
      ],
    ),
    BusRoute(
      busId: 'bus_ac12',
      busNumber: 'AC-12',
      routeName: 'Esplanade → Airport Gate 1',
      origin: 'Esplanade',
      destination: 'Airport Gate 1',
      stops: [
        BusStop(
          id: 'a1',
          name: 'Esplanade',
          latitude: 22.5646,
          longitude: 88.3522,
          scheduledTime: '09:00 AM',
          distanceKm: 0.0,
        ),
        BusStop(
          id: 'a2',
          name: 'Park Circus',
          latitude: 22.5432,
          longitude: 88.3665,
          scheduledTime: '09:16 AM',
          distanceKm: 3.5,
        ),
        BusStop(
          id: 'a3',
          name: 'Chingrighata',
          latitude: 22.5627,
          longitude: 88.4099,
          scheduledTime: '09:32 AM',
          distanceKm: 8.4,
        ),
        BusStop(
          id: 'a4',
          name: 'New Town Bus Stand',
          latitude: 22.5806,
          longitude: 88.4586,
          scheduledTime: '09:48 AM',
          distanceKm: 14.2,
        ),
        BusStop(
          id: 'a5',
          name: 'Airport Gate 1',
          latitude: 22.6487,
          longitude: 88.4397,
          scheduledTime: '10:05 AM',
          distanceKm: 21.0,
        ),
      ],
    ),
    BusRoute(
      busId: 'bus_s9',
      busNumber: 'S-9',
      routeName: 'Jadavpur → Howrah Station',
      origin: 'Jadavpur',
      destination: 'Howrah Station',
      stops: [
        BusStop(
          id: 'j1',
          name: 'Jadavpur 8B',
          latitude: 22.4955,
          longitude: 88.3709,
          scheduledTime: '07:30 AM',
          distanceKm: 0.0,
        ),
        BusStop(
          id: 'j2',
          name: 'Gariahat',
          latitude: 22.5175,
          longitude: 88.3658,
          scheduledTime: '07:45 AM',
          distanceKm: 3.0,
        ),
        BusStop(
          id: 'j3',
          name: 'Ballygunge Phari',
          latitude: 22.5282,
          longitude: 88.3639,
          scheduledTime: '07:55 AM',
          distanceKm: 4.8,
        ),
        BusStop(
          id: 'j4',
          name: 'Rabindra Sadan',
          latitude: 22.5416,
          longitude: 88.3477,
          scheduledTime: '08:10 AM',
          distanceKm: 7.5,
        ),
        BusStop(
          id: 'j5',
          name: 'Howrah Station',
          latitude: 22.5839,
          longitude: 88.3426,
          scheduledTime: '08:35 AM',
          distanceKm: 13.4,
        ),
      ],
    ),
  ];

  static BusRoute byId(String busId) {
    return routes.firstWhere(
      (r) => r.busId == busId,
      orElse: () => routes.first,
    );
  }
}
