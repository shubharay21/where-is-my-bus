import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

/// A famous landmark or transit hub with coordinates.
class FamousLocation {
  const FamousLocation({
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final String category;
  final double latitude;
  final double longitude;
}

/// Famous location paired with its distance from a reference coordinate.
class NearbyFamousLocation {
  const NearbyFamousLocation({
    required this.location,
    required this.distanceKm,
  });

  final FamousLocation location;
  final double distanceKm;
}

/// Finds and highlights nearby famous locations around a bus or user GPS position.
class FamousLocationsService {
  FamousLocationsService({http.Client? httpClient})
      : _client = httpClient ?? http.Client();

  final http.Client _client;

  static const List<FamousLocation> landmarks = [
    FamousLocation(
      name: 'Howrah Station',
      category: 'Transit Hub',
      latitude: 22.5839,
      longitude: 88.3426,
    ),
    FamousLocation(
      name: 'Sealdah Station',
      category: 'Transit Hub',
      latitude: 22.5677,
      longitude: 88.3709,
    ),
    FamousLocation(
      name: 'Kolkata Station (Chitpur)',
      category: 'Transit Hub',
      latitude: 22.6015,
      longitude: 88.3834,
    ),
    FamousLocation(
      name: 'Esplanade / Dharmatala',
      category: 'City Center',
      latitude: 22.5646,
      longitude: 88.3522,
    ),
    FamousLocation(
      name: 'Victoria Memorial',
      category: 'Landmark',
      latitude: 22.5448,
      longitude: 88.3426,
    ),
    FamousLocation(
      name: 'Park Street',
      category: 'Hub',
      latitude: 22.5529,
      longitude: 88.3532,
    ),
    FamousLocation(
      name: 'Science City',
      category: 'Landmark',
      latitude: 22.5396,
      longitude: 88.3958,
    ),
    FamousLocation(
      name: 'Ultadanga More',
      category: 'Junction',
      latitude: 22.5937,
      longitude: 88.3935,
    ),
    FamousLocation(
      name: 'Salt Lake Sector V',
      category: 'IT Hub',
      latitude: 22.5735,
      longitude: 88.4331,
    ),
    FamousLocation(
      name: 'Karunamoyee',
      category: 'Transit Hub',
      latitude: 22.5855,
      longitude: 88.4239,
    ),
    FamousLocation(
      name: 'Biswa Bangla Gate (Newtown)',
      category: 'Landmark',
      latitude: 22.5806,
      longitude: 88.4586,
    ),
    FamousLocation(
      name: 'Eco Park (Newtown)',
      category: 'Landmark',
      latitude: 22.6042,
      longitude: 88.4665,
    ),
    FamousLocation(
      name: 'Axis Mall (Newtown)',
      category: 'Shopping',
      latitude: 22.5797,
      longitude: 88.4599,
    ),
    FamousLocation(
      name: 'Netaji Subhas Airport',
      category: 'Airport',
      latitude: 22.6487,
      longitude: 88.4397,
    ),
    FamousLocation(
      name: 'Gariahat Crossing',
      category: 'Market Hub',
      latitude: 22.5175,
      longitude: 88.3658,
    ),
    FamousLocation(
      name: 'Ruby Hospital Crossing',
      category: 'Junction',
      latitude: 22.5133,
      longitude: 88.4017,
    ),
    FamousLocation(
      name: 'Jadavpur 8B',
      category: 'Transit Hub',
      latitude: 22.4955,
      longitude: 88.3709,
    ),
    FamousLocation(
      name: 'Dakshineswar Temple',
      category: 'Landmark',
      latitude: 22.6548,
      longitude: 88.3578,
    ),
  ];

  /// Returns nearby famous landmarks within [radiusKm], sorted closest first.
  static List<NearbyFamousLocation> findNearby({
    required double latitude,
    required double longitude,
    double radiusKm = 8.0,
    int limit = 5,
  }) {
    final matches = <NearbyFamousLocation>[];
    for (final landmark in landmarks) {
      final d = distanceKm(
        latitude,
        longitude,
        landmark.latitude,
        landmark.longitude,
      );
      if (d <= radiusKm) {
        matches.add(NearbyFamousLocation(location: landmark, distanceKm: d));
      }
    }
    matches.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    if (matches.length > limit) {
      return matches.sublist(0, limit);
    }
    return matches;
  }

  /// Optional OpenStreetMap Nominatim lookup for any area/landmark name.
  Future<String?> reverseLookupAreaName(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=16',
      );
      final res = await _client.get(
        uri,
        headers: {'User-Agent': 'WhereIsMyBusApp/1.0'},
      ).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final address = json['address'] as Map<String, dynamic>?;
        if (address != null) {
          return (address['attraction'] ??
                  address['suburb'] ??
                  address['neighbourhood'] ??
                  address['city_district'] ??
                  address['city'])
              ?.toString();
        }
      }
    } catch (_) {
      // Ignore offline/rate-limit errors.
    }
    return null;
  }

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
}
