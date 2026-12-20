import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../services/location_service.dart';

/// Map showing a route with origin, destination and optional stop markers.
///
/// Whenever the markers or route change, the camera re-fits so everything is
/// visible; with nothing to show it centres on [center].
class RouteMap extends StatefulWidget {
  const RouteMap({
    super.key,
    this.origin,
    this.destination,
    this.stops = const [],
    this.routePoints = const [],
    this.center = LocationService.fallbackCenter,
  });

  final LatLng? origin;
  final LatLng? destination;
  final List<LatLng> stops;
  final List<LatLng> routePoints;
  final LatLng center;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  GoogleMapController? _controller;
  bool _showMyLocation = false;

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  @override
  void didUpdateWidget(RouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.origin != widget.origin ||
        oldWidget.destination != widget.destination ||
        !listEquals(oldWidget.stops, widget.stops) ||
        !listEquals(oldWidget.routePoints, widget.routePoints) ||
        oldWidget.center != widget.center;
    if (changed) {
      _fitCamera();
      // The parent may have just been granted location permission.
      if (oldWidget.center != widget.center) _checkLocationPermission();
    }
  }

  Future<void> _checkLocationPermission() async {
    final granted = await LocationService().hasPermission();
    if (mounted && granted != _showMyLocation) {
      setState(() => _showMyLocation = granted);
    }
  }

  List<LatLng> get _allPoints => [
    ?widget.origin,
    ?widget.destination,
    ...widget.stops,
    ...widget.routePoints,
  ];

  Future<void> _fitCamera() async {
    final controller = _controller;
    if (controller == null) return;
    final points = _allPoints;

    final CameraUpdate update;
    if (points.isEmpty) {
      update = CameraUpdate.newLatLngZoom(widget.center, 12);
    } else if (points.length == 1 || _bounds(points) == null) {
      update = CameraUpdate.newLatLngZoom(points.first, 14);
    } else {
      update = CameraUpdate.newLatLngBounds(_bounds(points)!, 48);
    }
    try {
      await controller.animateCamera(update);
    } catch (_) {
      // Can fail if the map hasn't been laid out yet; the next update
      // will fit it again, so this is harmless.
    }
  }

  /// Returns null when all points coincide, since a zero-size bounds
  /// makes the map SDK throw.
  LatLngBounds? _bounds(List<LatLng> points) {
    var south = points.first.latitude, north = south;
    var west = points.first.longitude, east = west;
    for (final p in points) {
      if (p.latitude < south) south = p.latitude;
      if (p.latitude > north) north = p.latitude;
      if (p.longitude < west) west = p.longitude;
      if (p.longitude > east) east = p.longitude;
    }
    if (south == north && west == east) return null;
    return LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
  }

  Set<Marker> get _markers => {
    if (widget.origin != null)
      Marker(
        markerId: const MarkerId('origin'),
        position: widget.origin!,
        infoWindow: const InfoWindow(title: 'Start'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ),
    if (widget.destination != null)
      Marker(
        markerId: const MarkerId('destination'),
        position: widget.destination!,
        infoWindow: const InfoWindow(title: 'Destination'),
      ),
    for (var i = 0; i < widget.stops.length; i++)
      Marker(
        markerId: MarkerId('stop_$i'),
        position: widget.stops[i],
        infoWindow: InfoWindow(title: 'Stop ${i + 1}'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
  };

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: widget.center, zoom: 12),
      onMapCreated: (controller) {
        _controller = controller;
        _fitCamera();
      },
      markers: _markers,
      polylines: {
        if (widget.routePoints.isNotEmpty)
          Polyline(
            polylineId: const PolylineId('route'),
            points: widget.routePoints,
            width: 5,
            color: Theme.of(context).colorScheme.primary,
          ),
      },
      myLocationEnabled: _showMyLocation,
      myLocationButtonEnabled: _showMyLocation,
      zoomControlsEnabled: false,
      // Lets the map be panned when it sits inside a scrolling form,
      // instead of the scroll view stealing every drag.
      gestureRecognizers: {
        Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
      },
    );
  }
}
