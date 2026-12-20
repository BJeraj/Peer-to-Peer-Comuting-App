import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'route_result.dart';

/// A row of the `commutes` table.
class Commute {
  const Commute({
    this.id = '',
    required this.driverId,
    required this.originAddress,
    required this.originLat,
    required this.originLng,
    required this.destAddress,
    required this.destLat,
    required this.destLng,
    required this.departureTime,
    required this.seatsAvailable,
    required this.ratePerKm,
    this.routePolyline,
    this.totalDistanceM,
    this.baseRoutePolyline,
    this.baseDistanceM,
    this.status = 'active',
    this.createdAt,
  });

  /// Empty for a commute that hasn't been saved yet; Postgres generates it.
  final String id;
  final String driverId;
  final String originAddress;
  final double originLat;
  final double originLng;
  final String destAddress;
  final double destLat;
  final double destLng;

  /// Always held in local time for display; converted to UTC when saved.
  final DateTime departureTime;
  final int seatsAvailable;
  final double ratePerKm;

  /// Current route, including accepted passengers' stops (from Plan 4).
  final String? routePolyline;
  final int? totalDistanceM;

  /// Driver-only route, kept so stops can be re-ordered against it later.
  final String? baseRoutePolyline;
  final int? baseDistanceM;

  final String status;
  final DateTime? createdAt;

  bool get isActive => status == 'active';

  LatLng get origin => LatLng(originLat, originLng);

  LatLng get destination => LatLng(destLat, destLng);

  List<LatLng> get routePoints =>
      decodePolyline(routePolyline ?? baseRoutePolyline ?? '');

  factory Commute.fromMap(Map<String, dynamic> map) {
    return Commute(
      id: map['id'] as String,
      driverId: map['driver_id'] as String,
      originAddress: map['origin_address'] as String,
      originLat: _toDouble(map['origin_lat']),
      originLng: _toDouble(map['origin_lng']),
      destAddress: map['dest_address'] as String,
      destLat: _toDouble(map['dest_lat']),
      destLng: _toDouble(map['dest_lng']),
      departureTime: DateTime.parse(map['departure_time'] as String).toLocal(),
      seatsAvailable: (map['seats_available'] as num).toInt(),
      ratePerKm: _toDouble(map['rate_per_km']),
      routePolyline: map['route_polyline'] as String?,
      totalDistanceM: (map['total_distance_m'] as num?)?.toInt(),
      baseRoutePolyline: map['base_route_polyline'] as String?,
      baseDistanceM: (map['base_distance_m'] as num?)?.toInt(),
      status: map['status'] as String,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  /// Columns sent on insert. `id`, `status` and `created_at` are left to
  /// their database defaults.
  Map<String, dynamic> toInsertMap() {
    return {
      'driver_id': driverId,
      'origin_address': originAddress,
      'origin_lat': originLat,
      'origin_lng': originLng,
      'dest_address': destAddress,
      'dest_lat': destLat,
      'dest_lng': destLng,
      // UTC ISO string so the timestamptz is unambiguous whatever the
      // phone's time zone.
      'departure_time': departureTime.toUtc().toIso8601String(),
      'seats_available': seatsAvailable,
      'rate_per_km': ratePerKm,
      'route_polyline': routePolyline,
      'total_distance_m': totalDistanceM,
      'base_route_polyline': baseRoutePolyline,
      'base_distance_m': baseDistanceM,
    };
  }

  // Postgres `numeric` can arrive as a JSON number or, depending on the
  // client, a string; double precision columns may come back as ints (46).
  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.parse(value as String);
  }
}
