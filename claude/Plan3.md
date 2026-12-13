# Plan 3 — Passenger Flow: Finding & Requesting a Ride

> Read `CLAUDE.md` first. Plans 1–2 must be complete. Test with TWO accounts
> (e.g. emulator + phone, or log out/in): one driver, one passenger.

## Goal

A passenger can browse active commutes from other users, view a commute's route, choose a
pickup and drop-off point, see the calculated cash fare, and send a ride request. They can see
and cancel their own requests.

## Tasks

### 1. Fare calculation (pure logic + tests)
`services/fare.dart`:
```dart
/// Cash contribution for a passenger's leg.
/// km × rate, rounded to nearest 0.10 €, minimum 0.50 €.
double calculateFare({required int legDistanceMeters, required double ratePerKm});
```
`test/fare_test.dart`: zero distance → 0.50; 12 km × 0.10 → 1.20; 12.34 km × 0.10 → 1.20;
12.36 km × 0.10 → 1.20 (1.236 → 1.2); 30 km × 0.15 → 4.50; 4 km × 0.10 → 0.50 (minimum);
negative or NaN inputs are rejected with an `ArgumentError`. Round via integer cents
(`(km * rate * 10).round() / 10`) to avoid floating-point surprises, and compare with a
small tolerance in tests.

### 2. Models & services
- `models/ride_request.dart` with `fromMap`, `toInsertMap`, getters `pickup`, `dropoff`.
- `services/commute_service.dart` — add `availableCommutes()`:
  `status = 'active'`, `seats_available > 0`, `departure_time > now`,
  `driver_id != currentUser`, ordered by departure_time asc. Include the driver's name:
  `.select('*, driver:profiles!commutes_driver_id_fkey(full_name)')`
  (if the FK name differs, inspect the error and adjust).
- `services/ride_request_service.dart`:
  - `create(RideRequest)` — map Postgres unique-violation (code `23505`) to the message
    "You already requested this ride".
  - `myRequests()` with the related commute and driver name, newest first.
  - `myRequestForCommute(commuteId)` → `RideRequest?`
  - `cancel(id)` — deletes the row, only allowed while `pending`.

### 3. Find a ride tab
`screens/passenger/find_ride_screen.dart` replaces the placeholder:
- List cards: origin → destination, departure date/time, driver name, seats left,
  rate per km. Pull-to-refresh. Empty state: "No rides available right now".
- Optional simple filter: a text field that filters cards by origin/destination substring
  (client-side). Do NOT build geographic corridor matching here.

### 4. Commute details screen (passenger view)
`screens/passenger/commute_details_screen.dart`:
- `RouteMap` with the commute's current `route_polyline`, origin/destination markers.
- Driver name, departure, seats left, rate.
- If the user already has a request for this commute → show its status chip instead of the
  request button (and a **Cancel request** button if `pending`).
- Otherwise → **Request a ride** button.

### 5. Request ride screen
`screens/passenger/request_ride_screen.dart`:
- Pickup and drop-off via `AddressSearchField` (reuse from Plan 2). Additionally allow setting
  each point by long-pressing on the map (label it "Pinned location (lat, lng)" — no reverse
  geocoding needed).
- Show the commute route plus pickup (green) and drop-off (red) markers.
- When both are set → `RoutesService.computeRoute(pickup → dropoff)` to get the leg distance;
  show leg distance and **Estimated cash fare: €X.XX** using `calculateFare`.
- Soft warning (not a block) if pickup or drop-off is more than 3 km from the nearest point of
  the commute route: "This point is far from the driver's route; the driver may decline."
  Implement the distance check with `Geolocator.distanceBetween` against decoded route points
  in a small pure function, `minDistanceToRouteMeters`, with a unit test.
- **Send request** → insert with `status = 'pending'`, `leg_distance_m`, `fare`.
  On success: SnackBar and pop back to details, which now shows "Pending".

### 6. My requests
Add a **My requests** screen reachable from the Find a ride tab (app-bar action):
list of my requests with route, date, fare, status chip (pending = amber, accepted = green,
rejected = grey, completed = blue). Tapping opens the commute details.

### 7. Shared widget
`widgets/status_chip.dart` used for both commute and request statuses.

## Acceptance criteria

- [ ] `flutter test` passes (fare + distance-to-route tests).
- [ ] Passenger account sees the driver's commute; the driver does NOT see their own commute
      in Find a ride.
- [ ] Choosing pickup/drop-off shows the leg distance and a fare matching `calculateFare`.
- [ ] Sending a request creates a `pending` row in `ride_requests` with fare and leg distance.
- [ ] Requesting the same commute twice shows "You already requested this ride".
- [ ] The driver trying to request their own commute is impossible from the UI (and blocked
      by RLS migration 001).
- [ ] Pending requests can be cancelled by the passenger.
- [ ] `flutter analyze` clean.

## Out of scope

Driver accepting/declining and route recalculation (Plan 4). Contact buttons (Plan 5).
