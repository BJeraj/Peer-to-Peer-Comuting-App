import 'package:flutter_test/flutter_test.dart';
import 'package:my_project/models/commute.dart';

void main() {
  final row = <String, dynamic>{
    'id': 'c1',
    'driver_id': 'd1',
    'origin_address': 'A',
    'origin_lat': 46,
    'origin_lng': 14.5,
    'dest_address': 'B',
    'dest_lat': 46.2,
    'dest_lng': 14.6,
    'departure_time': '2030-01-01T07:30:00+00:00',
    'seats_available': 3,
    'rate_per_km': 0.1,
    'route_polyline': '_p~iF~ps|U_ulLnnqC_mqNvxq`@',
    'total_distance_m': 1000,
    'base_route_polyline': '_p~iF~ps|U_ulLnnqC_mqNvxq`@',
    'base_distance_m': 1000,
    'status': 'active',
    'created_at': '2029-12-31T10:00:00+00:00',
  };

  test('fromMap parses a commutes row', () {
    final c = Commute.fromMap(row);
    expect(c.id, 'c1');
    expect(c.originLat, 46.0); // int from JSON becomes double
    expect(c.ratePerKm, 0.1);
    expect(c.isActive, isTrue);
    expect(c.departureTime.toUtc(), DateTime.utc(2030, 1, 1, 7, 30));
    expect(c.routePoints, hasLength(3));
    expect(c.destination.latitude, 46.2);
  });

  test('fromMap accepts numeric values sent as strings', () {
    final c = Commute.fromMap({...row, 'rate_per_km': '0.25'});
    expect(c.ratePerKm, 0.25);
  });

  test('toInsertMap sends UTC time and omits server-generated columns', () {
    final c = Commute.fromMap(row);
    final map = c.toInsertMap();
    expect(map['departure_time'], '2030-01-01T07:30:00.000Z');
    expect(map.containsKey('id'), isFalse);
    expect(map.containsKey('status'), isFalse);
    expect(map['base_route_polyline'], row['base_route_polyline']);
    expect(map['base_distance_m'], 1000);
  });

  test('routePoints falls back to the base route', () {
    final c = Commute.fromMap({...row, 'route_polyline': null});
    expect(c.routePoints, hasLength(3));
  });
}
