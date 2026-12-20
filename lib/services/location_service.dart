import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Wraps `geolocator` so screens never deal with permission states directly.
///
/// Location is a convenience (map centre, search bias, "use my location"),
/// never a requirement, so every failure is reported as `null` rather than
/// an exception and the UI falls back to [fallbackCenter].
class LocationService {
  /// Ljubljana city centre, used when the device location is unavailable.
  static const fallbackCenter = LatLng(46.0569, 14.5058);

  /// Asks for permission if needed and returns the current position,
  /// or `null` if location services are off or permission was denied.
  Future<LatLng?> getCurrentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!_isGranted(permission)) return null;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          // A stuck GPS fix must not leave the screen waiting forever.
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      // Timeouts and platform errors are treated the same as "denied".
      return null;
    }
  }

  /// Checks (without prompting) whether location permission is granted,
  /// e.g. to decide whether the map can show the blue "my location" dot.
  Future<bool> hasPermission() async {
    try {
      return _isGranted(await Geolocator.checkPermission());
    } catch (_) {
      return false;
    }
  }

  bool _isGranted(LocationPermission p) =>
      p == LocationPermission.always || p == LocationPermission.whileInUse;
}
