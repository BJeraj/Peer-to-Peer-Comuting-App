# Plan 2 — Driver Flow: Publishing a Commute

> Read `CLAUDE.md` first. Plan 1 must be complete (auth + home tabs working).

## Goal

A driver can pick an origin and destination with address autocomplete, see the driving route
on a map with its distance and duration, set time/seats/rate, and publish the commute to Supabase.
The driver can also see and cancel their own published commutes.

## Tasks

### 1. Database migration
Create `supabase/migrations/002_base_route.sql`:
```sql
-- The original driver-only route. route_polyline/total_distance_m get replaced when
-- passengers are accepted (Plan 4); the base route is kept for ordering stops.
alter table public.commutes add column if not exists base_route_polyline text;
alter table public.commutes add column if not exists base_distance_m int;
```
Update `CLAUDE.md`'s schema section to mention these two columns.

### 2. Location service
`services/location_service.dart`:
- `Future<LatLng?> getCurrentPosition()` — checks service enabled, requests permission via
  `geolocator`, returns `null` (not throw) if denied so the UI can fall back.
- Fallback map centre: Ljubljana (46.0569, 14.5058) when location is unavailable.

### 3. Google API helper + Places service
- `services/google_headers.dart`: one function building the headers from `CLAUDE.md`
  (API key, field mask, Android/iOS app headers chosen with `Platform.isAndroid/isIOS`).
- `models/place_suggestion.dart` (`placeId`, `text`) and `models/place_result.dart`
  (`address`, `lat`, `lng`).
- `services/places_service.dart`:
  - `autocomplete(String input, {String sessionToken, LatLng? bias})` → `List<PlaceSuggestion>`
  - `details(String placeId, {String sessionToken})` → `PlaceResult`
  - Generate a new session token (UUID v4 — implement a tiny generator with `Random.secure()`
    rather than adding a package) per address-entry session.
  - Non-200 responses: throw an exception that includes Google's `error.message`
    (this makes key-restriction problems obvious).

### 4. Routes service
- `models/route_result.dart`: `encodedPolyline`, `distanceMeters`, `durationSeconds`,
  and a `List<LatLng> points` getter (decode with `flutter_polyline_points`).
- `services/routes_service.dart`:
  `computeRoute({required LatLng origin, required LatLng destination, List<LatLng> stops = const []})`.
  Duration comes back as a string like `"1234s"` — parse it.

### 5. Reusable widgets
- `widgets/address_search_field.dart`: text field + debounced (400 ms) suggestion list;
  on selection fetches details and returns a `PlaceResult` via callback. Shows a small spinner
  while loading and an inline error if the API fails.
- `widgets/route_map.dart`: `GoogleMap` that takes optional origin/destination/stops markers
  and a polyline; automatically fits the camera to the route bounds; shows "my location" when
  permission is granted.

### 6. Publish commute screen
`screens/driver/publish_commute_screen.dart` (opened from the **Offer a ride** tab):
- Origin field (with a "Use my current location" option that reverse-labels it as
  "Current location" — reverse geocoding is NOT required) and destination field.
- When both are set → call `computeRoute`, draw it on `RouteMap`, show distance (km, 1 decimal)
  and duration (minutes).
- Departure date + time pickers (must be in the future).
- Seats stepper (1–6, default 3); rate per km field (default 0.10 €, 0.00–1.00).
- **Publish** button disabled until valid. Saves: all address/lat/lng fields, departure_time
  (UTC ISO string), seats, rate, `route_polyline` = `base_route_polyline` = encoded polyline,
  `total_distance_m` = `base_distance_m` = distance, `driver_id` = current user.
- On success: SnackBar "Commute published", pop back.

### 7. Commute model & service
- `models/commute.dart` with `fromMap`, `toInsertMap`, and convenience getters
  (`origin`, `destination` as `LatLng`, `routePoints`).
- `services/commute_service.dart`: `publish(Commute)`, `myCommutes()` (ordered by
  departure_time desc), `cancel(id)` (sets `status = 'cancelled'`), `getById(id)`.

### 8. Offer a ride tab
`screens/driver/my_commutes_screen.dart` replaces the placeholder:
- FAB **New commute** → publish screen.
- List of my commutes: route (origin → destination), date/time (formatted with `intl`),
  seats left, status chip. Pull-to-refresh.
- Tapping an active commute opens a simple detail screen with the map and a **Cancel commute**
  button (confirmation dialog). Requests UI comes in Plan 4 — leave a placeholder section.

## Acceptance criteria

- [ ] Typing an address shows suggestions; selecting one places a marker.
- [ ] With both addresses set, the route line, distance and duration appear.
- [ ] Publishing creates a row in `commutes` with both polyline columns and distance filled.
- [ ] The commute appears in **Offer a ride**; cancelling it changes its status.
- [ ] A Google API key/restriction error is shown as a readable message, not a silent failure.
- [ ] Location permission denied → app still works with the fallback map centre.
- [ ] `flutter analyze` clean.

## Human steps to report at the end

- Run `002_base_route.sql` in the Supabase SQL Editor.
- Make sure Places API (New) and Routes API are enabled for `GOOGLE_API_KEY`, and the
  Android package + SHA-1 in `env.json` match the key restriction.

## Out of scope

Passenger browsing and requests (Plan 3), accepting requests (Plan 4).
