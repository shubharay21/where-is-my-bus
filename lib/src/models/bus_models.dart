/// Immutable stop along a bus route with real coordinates and schedule.
class BusStop {
  const BusStop({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.scheduledTime,
    required this.distanceKm,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String scheduledTime;
  final double distanceKm;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'scheduledTime': scheduledTime,
        'distanceKm': distanceKm,
      };

  factory BusStop.fromJson(Map<String, dynamic> json) {
    return BusStop(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Stop',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      scheduledTime: json['scheduledTime'] as String? ?? '--:--',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Definition of a bus route and its ordered stops.
class BusRoute {
  const BusRoute({
    required this.busId,
    required this.busNumber,
    required this.routeName,
    required this.origin,
    required this.destination,
    required this.stops,
  });

  final String busId;
  final String busNumber;
  final String routeName;
  final String origin;
  final String destination;
  final List<BusStop> stops;

  Map<String, dynamic> toJson() => {
        'busId': busId,
        'busNumber': busNumber,
        'routeName': routeName,
        'origin': origin,
        'destination': destination,
        'stops': stops.map((s) => s.toJson()).toList(),
      };

  factory BusRoute.fromJson(Map<String, dynamic> json) {
    final rawStops = json['stops'] as List<dynamic>? ?? const [];
    return BusRoute(
      busId: json['busId'] as String? ?? '',
      busNumber: json['busNumber'] as String? ?? '',
      routeName: json['routeName'] as String? ?? '',
      origin: json['origin'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      stops: rawStops
          .map((e) => BusStop.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Real-time GPS telemetry published by a Bus Driver.
class BusLiveLocation {
  const BusLiveLocation({
    required this.busId,
    required this.driverName,
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.isLive,
    required this.updatedAt,
  });

  final String busId;
  final String driverName;
  final double latitude;
  final double longitude;
  final double speedKmh;
  final bool isLive;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'busId': busId,
        'driverName': driverName,
        'latitude': latitude,
        'longitude': longitude,
        'speedKmh': speedKmh,
        'isLive': isLive,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BusLiveLocation.fromJson(Map<String, dynamic> json) {
    return BusLiveLocation(
      busId: json['busId'] as String? ?? '',
      driverName: json['driverName'] as String? ?? 'Driver',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 0.0,
      isLive: json['isLive'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
