import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:my_project/models/place_result.dart';
import 'package:my_project/models/place_suggestion.dart';
import 'package:my_project/services/google_headers.dart';
import 'package:my_project/services/places_service.dart';

void main() {
  group('newSessionToken', () {
    final uuidV4 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );

    test('produces a valid UUID v4', () {
      for (var i = 0; i < 100; i++) {
        expect(PlacesService.newSessionToken(), matches(uuidV4));
      }
    });

    test('is random', () {
      expect(
        PlacesService.newSessionToken(),
        isNot(PlacesService.newSessionToken()),
      );
    });

    test('is deterministic for a seeded generator', () {
      expect(
        PlacesService.newSessionToken(Random(1)),
        PlacesService.newSessionToken(Random(1)),
      );
    });
  });

  test('PlaceSuggestion parses a place prediction', () {
    final s = PlaceSuggestion.fromSuggestionMap({
      'placePrediction': {
        'placeId': 'abc',
        'text': {'text': 'Prešernov trg, Ljubljana'},
      },
    });
    expect(s?.placeId, 'abc');
    expect(s?.text, 'Prešernov trg, Ljubljana');
  });

  test('PlaceSuggestion skips query predictions', () {
    expect(PlaceSuggestion.fromSuggestionMap({'queryPrediction': {}}), isNull);
  });

  test('PlaceResult parses place details', () {
    final p = PlaceResult.fromDetailsMap({
      'formattedAddress': 'Kongresni trg 12, 1000 Ljubljana',
      'location': {'latitude': 46.05, 'longitude': 14.5},
    });
    expect(p.address, 'Kongresni trg 12, 1000 Ljubljana');
    expect(p.lat, 46.05);
    expect(p.lng, 14.5);
  });

  group('googleErrorMessage', () {
    test("surfaces Google's error.message", () {
      final r = http.Response(
        '{"error":{"code":403,"message":"Requests from this Android client '
        'application <empty> are blocked."}}',
        403,
      );
      expect(googleErrorMessage(r), contains('are blocked'));
    });

    test('falls back to the status code for non-JSON bodies', () {
      expect(googleErrorMessage(http.Response('oops', 500)), 'HTTP 500');
    });
  });
}
