import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';

/// Builds the headers every Places / Routes request needs.
///
/// The API key is restricted to our app, and plain HTTP calls (unlike the
/// Maps SDK) don't identify the app automatically, so we must send the
/// package/bundle id ourselves or Google rejects the request.
Map<String, String> googleHeaders({required String fieldMask}) {
  if (Config.googleApiKey.isEmpty) {
    throw const GoogleApiException('GOOGLE_API_KEY is missing from env.json.');
  }
  return {
    'Content-Type': 'application/json',
    'X-Goog-Api-Key': Config.googleApiKey,
    'X-Goog-FieldMask': fieldMask,
    if (Platform.isAndroid) ...{
      'X-Android-Package': Config.androidPackage,
      'X-Android-Cert': Config.androidCertSha1,
    },
    if (Platform.isIOS) 'X-Ios-Bundle-Identifier': Config.iosBundleId,
  };
}

/// Extracts Google's own `error.message` from a failed response.
///
/// Key-restriction problems ("Requests from this Android client application
/// are blocked") only become obvious when this text reaches the screen.
String googleErrorMessage(http.Response response) {
  try {
    final body = jsonDecode(response.body);
    final error = body is Map ? body['error'] : null;
    final message = error is Map ? error['message'] : null;
    if (message is String && message.isNotEmpty) return message;
  } catch (_) {
    // Body was not JSON; fall through to the generic message.
  }
  return 'HTTP ${response.statusCode}';
}

class GoogleApiException implements Exception {
  const GoogleApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
