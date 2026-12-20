import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:my_project/models/route_result.dart';

void main() {
  group('parseDurationSeconds', () {
    test('parses the Routes API "1234s" format', () {
      expect(parseDurationSeconds('1234s'), 1234);
    });
    test('rounds fractional seconds', () {
      expect(parseDurationSeconds('12.6s'), 13);
    });
    test('returns 0 for missing or malformed values', () {
      expect(parseDurationSeconds(null), 0);
      expect(parseDurationSeconds(''), 0);
      expect(parseDurationSeconds('abc'), 0);
    });
  });

  test('RouteResult.fromRouteMap reads a computeRoutes route', () {
    final route = RouteResult.fromRouteMap({
      'distanceMeters': 12345,
      'duration': '900s',
      // Google's documented example polyline: 3 points.
      'polyline': {'encodedPolyline': '_p~iF~ps|U_ulLnnqC_mqNvxq`@'},
    });
    expect(route.distanceMeters, 12345);
    expect(route.distanceKm, closeTo(12.345, 1e-9));
    expect(route.durationSeconds, 900);
    expect(route.durationMinutes, 15);
    expect(route.points, hasLength(3));
    expect(route.points.first.latitude, closeTo(38.5, 1e-5));
    expect(route.points.first.longitude, closeTo(-120.2, 1e-5));
  });

  test('missing distance (origin == destination) becomes 0', () {
    final route = RouteResult.fromRouteMap({'duration': '0s'});
    expect(route.distanceMeters, 0);
    expect(route.points, isEmpty);
  });

  test('decodePolyline handles an empty string', () {
    expect(decodePolyline(''), const <LatLng>[]);
  });
}
