import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/bus_models.dart';

/// Plots the bus route stops and live bus GPS position on a scaled coordinate canvas.
class LiveRouteMap extends StatelessWidget {
  const LiveRouteMap({
    super.key,
    required this.route,
    required this.liveLocation,
  });

  final BusRoute route;
  final BusLiveLocation? liveLocation;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          CustomPaint(
            size: Size.infinite,
            painter: _RouteMapPainter(
              route: route,
              liveLocation: liveLocation,
            ),
          ),
          if (liveLocation != null)
            Positioned(
              left: 12,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'GPS: ${liveLocation!.latitude.toStringAsFixed(4)}, '
                  '${liveLocation!.longitude.toStringAsFixed(4)}  •  '
                  '${liveLocation!.speedKmh.toStringAsFixed(0)} km/h',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RouteMapPainter extends CustomPainter {
  _RouteMapPainter({required this.route, required this.liveLocation});

  final BusRoute route;
  final BusLiveLocation? liveLocation;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle map grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (var x = 24.0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 24.0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final stops = route.stops;
    if (stops.isEmpty) return;

    var minLat = stops.first.latitude;
    var maxLat = stops.first.latitude;
    var minLng = stops.first.longitude;
    var maxLng = stops.first.longitude;

    for (final s in stops) {
      minLat = math.min(minLat, s.latitude);
      maxLat = math.max(maxLat, s.latitude);
      minLng = math.min(minLng, s.longitude);
      maxLng = math.max(maxLng, s.longitude);
    }
    if (liveLocation != null) {
      minLat = math.min(minLat, liveLocation!.latitude);
      maxLat = math.max(maxLat, liveLocation!.latitude);
      minLng = math.min(minLng, liveLocation!.longitude);
      maxLng = math.max(maxLng, liveLocation!.longitude);
    }

    final latSpan = math.max(0.01, maxLat - minLat);
    final lngSpan = math.max(0.01, maxLng - minLng);
    const pad = 34.0;

    Offset project(double lat, double lng) {
      final nx = (lng - minLng) / lngSpan;
      final ny = 1.0 - (lat - minLat) / latSpan;
      return Offset(
        pad + nx * (size.width - pad * 2),
        pad + ny * (size.height - pad * 2 - 14),
      );
    }

    // Route polyline
    final path = Path();
    for (var i = 0; i < stops.length; i++) {
      final pt = project(stops[i].latitude, stops[i].longitude);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Stop markers + labels
    for (var i = 0; i < stops.length; i++) {
      final pt = project(stops[i].latitude, stops[i].longitude);
      canvas.drawCircle(pt, 5, Paint()..color = Colors.white);
      canvas.drawCircle(
        pt,
        3,
        Paint()..color = const Color(0xFF1565C0),
      );

      if (i == 0 || i == stops.length - 1 || i % 2 == 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: stops[i].name,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 90);
        tp.paint(
          canvas,
          Offset(
            (pt.dx - tp.width / 2).clamp(4.0, size.width - tp.width - 4),
            pt.dy + 7,
          ),
        );
      }
    }

    // Live Bus Marker
    if (liveLocation != null) {
      final busPt = project(liveLocation!.latitude, liveLocation!.longitude);
      canvas.drawCircle(
        busPt,
        16,
        Paint()
          ..color = (liveLocation!.isLive ? Colors.greenAccent : Colors.orange)
              .withValues(alpha: 0.28),
      );
      canvas.drawCircle(
        busPt,
        8,
        Paint()
          ..color = liveLocation!.isLive
              ? const Color(0xFF22C55E)
              : Colors.orangeAccent,
      );
      canvas.drawCircle(
        busPt,
        8,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RouteMapPainter oldDelegate) => true;
}
