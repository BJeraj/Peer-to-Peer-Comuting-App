import 'package:google_maps_flutter/google_maps_flutter.dart';

/// A resolved address with coordinates, ready to be stored on a commute.
class PlaceResult {
  const PlaceResult({
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String address;
  final double lat;
  final double lng;

  LatLng get latLng => LatLng(lat, lng);

  /// Parses a Place Details response (`formattedAddress`, `location`).
  factory PlaceResult.fromDetailsMap(Map<String, dynamic> map) {
    final location = map['location'] as Map<String, dynamic>;
    return PlaceResult(
      address: (map['formattedAddress'] as String?) ?? '',
      lat: (location['latitude'] as num).toDouble(),
      lng: (location['longitude'] as num).toDouble(),
    );
  }
}
