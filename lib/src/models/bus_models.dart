/// Real-time GPS telemetry published by a Bus Driver.
class BusLiveLocation {
  const BusLiveLocation({
    required this.busId,
    required this.busNumber,
    required this.driverName,
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.isLive,
    required this.updatedAt,
  });

  final String busId;
  final String busNumber;
  final String driverName;
  final double latitude;
  final double longitude;
  final double speedKmh;
  final bool isLive;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'busId': busId,
        'busNumber': busNumber,
        'driverName': driverName,
        'latitude': latitude,
        'longitude': longitude,
        'speedKmh': speedKmh,
        'isLive': isLive,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BusLiveLocation.fromJson(Map<String, dynamic> json) {
    final busId = json['busId'] as String? ?? '';
    return BusLiveLocation(
      busId: busId,
      busNumber: json['busNumber'] as String? ??
          busId.replaceFirst('bus_', '').toUpperCase(),
      driverName: json['driverName'] as String? ?? 'Driver',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 22.5726,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 88.3639,
      speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 0.0,
      isLive: json['isLive'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
