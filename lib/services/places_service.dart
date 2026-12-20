import 'dart:convert';
import 'dart:math';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../models/place_result.dart';
import '../models/place_suggestion.dart';
import 'google_headers.dart';

/// Address search via Google Places API (New).
///
/// Google bills autocomplete per *session*: all keystrokes plus the final
/// details call share one session token, so typing an address costs one
/// session instead of one charge per keystroke.
class PlacesService {
  PlacesService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _autocompleteUrl =
      'https://places.googleapis.com/v1/places:autocomplete';

  Future<List<PlaceSuggestion>> autocomplete(
    String input, {
    required String sessionToken,
    LatLng? bias,
  }) async {
    if (input.trim().isEmpty) return const [];

    final body = <String, dynamic>{
      'input': input,
      'sessionToken': sessionToken,
      if (bias != null)
        'locationBias': {
          'circle': {
            'center': {'latitude': bias.latitude, 'longitude': bias.longitude},
            'radius': 50000.0,
          },
        },
    };

    final response = await _send(
      () => _client.post(
        Uri.parse(_autocompleteUrl),
        headers: googleHeaders(
          fieldMask:
              'suggestions.placePrediction.placeId,'
              'suggestions.placePrediction.text.text',
        ),
        body: jsonEncode(body),
      ),
      action: 'Address search',
    );

    final suggestions = (response['suggestions'] as List?) ?? const [];
    return suggestions
        .map(
          (s) => PlaceSuggestion.fromSuggestionMap(s as Map<String, dynamic>),
        )
        .whereType<PlaceSuggestion>()
        .toList();
  }

  Future<PlaceResult> details(
    String placeId, {
    required String sessionToken,
  }) async {
    // Passing the same token here closes the billing session.
    final uri = Uri.https('places.googleapis.com', '/v1/places/$placeId', {
      'sessionToken': sessionToken,
    });
    final response = await _send(
      () => _client.get(
        uri,
        headers: googleHeaders(fieldMask: 'id,formattedAddress,location'),
      ),
      action: 'Place details',
    );
    return PlaceResult.fromDetailsMap(response);
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request, {
    required String action,
  }) async {
    final http.Response response;
    try {
      response = await request();
    } on GoogleApiException {
      rethrow;
    } catch (_) {
      throw GoogleApiException(
        '$action failed: check your internet connection.',
      );
    }
    if (response.statusCode != 200) {
      throw GoogleApiException(
        '$action failed: ${googleErrorMessage(response)}',
      );
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// A random UUID v4. Implemented here (a few lines) instead of adding
  /// a dependency just for session tokens.
  static String newSessionToken([Random? random]) {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // RFC 4122 variant
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
