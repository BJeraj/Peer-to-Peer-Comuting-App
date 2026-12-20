import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/commute.dart';
import '../../models/place_result.dart';
import '../../models/route_result.dart';
import '../../services/auth_service.dart';
import '../../services/commute_service.dart';
import '../../services/location_service.dart';
import '../../services/routes_service.dart';
import '../../services/validators.dart';
import '../../widgets/address_search_field.dart';
import '../../widgets/route_map.dart';
import '../../widgets/snackbars.dart';

/// Form for a driver to publish a new commute. Pops with `true` on success
/// so the list behind it knows to refresh.
class PublishCommuteScreen extends StatefulWidget {
  const PublishCommuteScreen({super.key});

  @override
  State<PublishCommuteScreen> createState() => _PublishCommuteScreenState();
}

class _PublishCommuteScreenState extends State<PublishCommuteScreen> {
  static const _minSeats = 1;
  static const _maxSeats = 6;

  final _locationService = LocationService();
  final _routesService = RoutesService();
  final _commuteService = CommuteService();
  final _authService = AuthService();

  final _originController = TextEditingController();
  final _rateController = TextEditingController(text: '0.10');

  LatLng? _myLocation;
  bool _locating = false;

  PlaceResult? _origin;
  PlaceResult? _destination;

  RouteResult? _route;
  bool _routeLoading = false;
  String? _routeError;
  // Guards against an older route response arriving after a newer one.
  int _routeRequestId = 0;

  DateTime? _departure;
  int _seats = 3;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _loadMyLocation();
  }

  @override
  void dispose() {
    _originController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  /// Used only to centre the map and bias search results; if it fails the
  /// screen keeps working with the fallback centre.
  Future<void> _loadMyLocation() async {
    final position = await _locationService.getCurrentPosition();
    if (mounted && position != null) setState(() => _myLocation = position);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final position = await _locationService.getCurrentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (position == null) {
      showErrorSnackBar(
        context,
        'Location unavailable. Check that location is on and permission is granted.',
      );
      return;
    }
    _originController.text = 'Current location';
    setState(() => _myLocation = position);
    // No reverse geocoding: the plan only needs a readable label.
    _setOrigin(
      PlaceResult(
        address: 'Current location',
        lat: position.latitude,
        lng: position.longitude,
      ),
    );
  }

  void _setOrigin(PlaceResult? place) {
    setState(() => _origin = place);
    _updateRoute();
  }

  void _setDestination(PlaceResult? place) {
    setState(() => _destination = place);
    _updateRoute();
  }

  Future<void> _updateRoute() async {
    final origin = _origin;
    final destination = _destination;
    final requestId = ++_routeRequestId;

    if (origin == null || destination == null) {
      setState(() {
        _route = null;
        _routeError = null;
        _routeLoading = false;
      });
      return;
    }

    setState(() {
      _routeLoading = true;
      _routeError = null;
    });
    try {
      final route = await _routesService.computeRoute(
        origin: origin.latLng,
        destination: destination.latLng,
      );
      if (!mounted || requestId != _routeRequestId) return;
      setState(() => _route = route);
    } catch (e) {
      if (!mounted || requestId != _routeRequestId) return;
      setState(() {
        _route = null;
        _routeError = readableError(e);
      });
    } finally {
      if (mounted && requestId == _routeRequestId) {
        setState(() => _routeLoading = false);
      }
    }
  }

  Future<void> _pickDeparture() async {
    final now = DateTime.now();
    final initial = _departure ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    setState(() {
      _departure = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  bool get _canPublish =>
      !_publishing &&
      _origin != null &&
      _destination != null &&
      _route != null &&
      Validators.departure(_departure, DateTime.now()) == null &&
      Validators.ratePerKm(_rateController.text) == null;

  Future<void> _publish() async {
    // Re-check the time: the form may have been open long enough for the
    // chosen departure to slip into the past.
    final departureError = Validators.departure(_departure, DateTime.now());
    if (departureError != null) {
      showErrorSnackBar(context, departureError);
      setState(() {});
      return;
    }
    final driverId = _authService.currentUserId;
    if (driverId == null) {
      showErrorSnackBar(context, 'You are not logged in.');
      return;
    }

    final origin = _origin!;
    final destination = _destination!;
    final route = _route!;
    final commute = Commute(
      driverId: driverId,
      originAddress: origin.address,
      originLat: origin.lat,
      originLng: origin.lng,
      destAddress: destination.address,
      destLat: destination.lat,
      destLng: destination.lng,
      departureTime: _departure!,
      seatsAvailable: _seats,
      ratePerKm: Validators.parseRate(_rateController.text),
      // Both start identical; only route_polyline changes once passengers
      // are accepted.
      routePolyline: route.encodedPolyline,
      totalDistanceM: route.distanceMeters,
      baseRoutePolyline: route.encodedPolyline,
      baseDistanceM: route.distanceMeters,
    );

    setState(() => _publishing = true);
    try {
      await _commuteService.publish(commute);
      if (!mounted) return;
      showInfoSnackBar(context, 'Commute published');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New commute')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AddressSearchField(
              label: 'From',
              icon: Icons.trip_origin,
              controller: _originController,
              bias: _myLocation,
              onSelected: _setOrigin,
              onCleared: () => _setOrigin(null),
              trailing: IconButton(
                tooltip: 'Use my current location',
                icon: _locating
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                onPressed: _locating ? null : _useCurrentLocation,
              ),
            ),
            const SizedBox(height: 12),
            AddressSearchField(
              label: 'To',
              icon: Icons.flag_outlined,
              bias: _myLocation,
              onSelected: _setDestination,
              onCleared: () => _setDestination(null),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 240,
                child: RouteMap(
                  origin: _origin?.latLng,
                  destination: _destination?.latLng,
                  routePoints: _route?.points ?? const [],
                  center: _myLocation ?? LocationService.fallbackCenter,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _RouteSummary(
              route: _route,
              loading: _routeLoading,
              error: _routeError,
            ),
            const Divider(height: 32),
            _buildDepartureTile(),
            _buildSeatsTile(),
            const SizedBox(height: 8),
            TextField(
              controller: _rateController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Rate per km',
                prefixText: '€ ',
                helperText: 'Passengers pay this per km of their ride, in cash',
                errorText: Validators.ratePerKm(_rateController.text),
              ),
              // Rebuild so the error text and Publish button stay in sync.
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _canPublish ? _publish : null,
              icon: _publishing
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.publish),
              label: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDepartureTile() {
    final error = _departure == null
        ? null
        : Validators.departure(_departure, DateTime.now());
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.schedule),
      title: Text(
        _departure == null
            ? 'Choose departure time'
            : DateFormat('EEE d MMM yyyy, HH:mm').format(_departure!),
      ),
      subtitle: error == null
          ? const Text('Departure')
          : Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
      trailing: const Icon(Icons.edit_calendar),
      onTap: _pickDeparture,
    );
  }

  Widget _buildSeatsTile() {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.event_seat_outlined),
      title: const Text('Seats offered'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Fewer seats',
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: _seats > _minSeats
                ? () => setState(() => _seats--)
                : null,
          ),
          Text('$_seats', style: Theme.of(context).textTheme.titleMedium),
          IconButton(
            tooltip: 'More seats',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: _seats < _maxSeats
                ? () => setState(() => _seats++)
                : null,
          ),
        ],
      ),
    );
  }
}

class _RouteSummary extends StatelessWidget {
  const _RouteSummary({
    required this.route,
    required this.loading,
    required this.error,
  });

  final RouteResult? route;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (loading) {
      return const Row(
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 8),
          Text('Calculating route…'),
        ],
      );
    }
    if (error != null) {
      return Text(error!, style: TextStyle(color: theme.colorScheme.error));
    }
    final r = route;
    if (r == null) {
      return Text(
        'Choose both addresses to see the route.',
        style: theme.textTheme.bodySmall,
      );
    }
    return Row(
      children: [
        const Icon(Icons.route, size: 20),
        const SizedBox(width: 6),
        Text('${r.distanceKm.toStringAsFixed(1)} km'),
        const SizedBox(width: 16),
        const Icon(Icons.timer_outlined, size: 20),
        const SizedBox(width: 6),
        Text('${r.durationMinutes} min'),
      ],
    );
  }
}
