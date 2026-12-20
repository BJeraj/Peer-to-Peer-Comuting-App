import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// One route returned by the Routes API.
class RouteResult {
  const RouteResult({
    required this.encodedPolyline,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  /// Kept encoded because that is the compact form we store in Postgres.
  final String encodedPolyline;
  final int distanceMeters;
  final int durationSeconds;

  List<LatLng> get points => decodePolyline(encodedPolyline);

  double get distanceKm => distanceMeters / 1000;

  int get durationMinutes => (durationSeconds / 60).round();

  /// Parses one entry of `routes[]`.
  factory RouteResult.fromRouteMap(Map<String, dynamic> map) {
    return RouteResult(
      encodedPolyline: (map['polyline']?['encodedPolyline'] as String?) ?? '',
      // Google omits distanceMeters when it is 0 (origin == destination).
      distanceMeters: (map['distanceMeters'] as num?)?.toInt() ?? 0,
      durationSeconds: parseDurationSeconds(map['duration'] as String?),
    );
  }
}

/// The Routes API sends durations as protobuf strings like `"1234s"`
/// (sometimes with fractions, e.g. `"12.5s"`).
int parseDurationSeconds(String? value) {
  if (value == null || value.isEmpty) return 0;
  final number = value.endsWith('s')
      ? value.substring(0, value.length - 1)
      : value;
  return double.tryParse(number)?.round() ?? 0;
}

List<LatLng> decodePolyline(String encoded) {
  if (encoded.isEmpty) return const [];
  return PolylinePoints.decodePolyline(encoded)
      .map((p) => LatLng(p.latitude, p.longitude))
      .toList();
}
