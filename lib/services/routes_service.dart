import 'dart:convert';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../models/route_result.dart';
import 'google_headers.dart';

/// Driving routes via Google Routes API `computeRoutes`.
class RoutesService {
  RoutesService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _url =
      'https://routes.googleapis.com/directions/v2:computeRoutes';

  /// Computes a route visiting [stops] in the given order.
  ///
  /// We deliberately don't use `optimizeWaypointOrder`: Google could then
  /// put a passenger's drop-off before their pickup.
  Future<RouteResult> computeRoute({
    required LatLng origin,
    required LatLng destination,
    List<LatLng> stops = const [],
  }) async {
    final body = {
      'origin': _waypoint(origin),
      'destination': _waypoint(destination),
      if (stops.isNotEmpty) 'intermediates': stops.map(_waypoint).toList(),
      'travelMode': 'DRIVE',
    };

    final http.Response response;
    try {
      response = await _client.post(
        Uri.parse(_url),
        headers: googleHeaders(
          fieldMask:
              'routes.distanceMeters,routes.duration,'
              'routes.polyline.encodedPolyline',
        ),
        body: jsonEncode(body),
      );
    } on GoogleApiException {
      rethrow;
    } catch (_) {
      throw const GoogleApiException(
        'Route calculation failed: check your internet connection.',
      );
    }

    if (response.statusCode != 200) {
      throw GoogleApiException(
        'Route calculation failed: ${googleErrorMessage(response)}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final routes = (json['routes'] as List?) ?? const [];
    // An empty list (not an error) is what Google returns for e.g. an
    // island destination with no road connection.
    if (routes.isEmpty) {
      throw const GoogleApiException(
        'No driving route found between these places.',
      );
    }
    return RouteResult.fromRouteMap(routes.first as Map<String, dynamic>);
  }

  Map<String, dynamic> _waypoint(LatLng p) => {
    'location': {
      'latLng': {'latitude': p.latitude, 'longitude': p.longitude},
    },
  };
}
