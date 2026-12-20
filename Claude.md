# CLAUDE.md — Commute-Sharing App (university prototype)

This file is the shared context for every milestone. Each milestone has its own
plan file (`Plan1.md` … `Plan6.md`). Work on ONE plan at a time, in order.

## What the app is

A peer-to-peer daily commute-sharing mobile app (Flutter, Android first, iOS later).

- A **driver** publishes a commute: origin → destination, departure time, seats, rate per km.
- A **passenger** browses active commutes, picks a pickup and drop-off point along the way,
  sees a distance-based **cash** fare, and sends a ride request.
- The driver accepts or declines. On accept, the driver's route is recalculated with the
  pickup/drop-off as intermediate stops.
- After acceptance, both sides contact each other via phone/SMS/WhatsApp deep links.
- After the trip, the driver marks it completed; both see it in trip history.
- **No in-app payments.** Fare is an estimate paid in cash.
- **Roles are per trip, not per account.** Any user can drive one day and ride the next.
  There is no `role` column.

Scope: working university prototype, ~30–50 hours total. Prefer simple, readable code over
clever abstractions. This will be demoed and explained in a report.

## Tech stack

| Layer | Choice |
|---|---|
| Mobile | Flutter (Dart), single codebase, Android first |
| Backend | Supabase (Postgres, Auth, Row Level Security, Realtime) via `supabase_flutter` |
| Maps | `google_maps_flutter` (Maps SDK for Android / iOS) |
| Address search | Google **Places API (New)** over HTTP (`http` package) |
| Routing / distance | Google **Routes API** `computeRoutes` over HTTP |
| Location | `geolocator` |
| Polyline decoding | `flutter_polyline_points` |
| Contact | `url_launcher` (`tel:`, `sms:`, `https://wa.me/`) |
| Dates | `intl` (add it if missing) |

Do not add state-management frameworks (no Riverpod/Bloc/GetX). Use `StatefulWidget`,
`FutureBuilder`, `StreamBuilder`, and plain service classes. Plain `Navigator` routing is fine.
Ask before adding any package not listed here.

## Commands

```bash
flutter pub get
flutter analyze                      # must be clean before finishing a milestone
flutter test
flutter run --dart-define-from-file=env.json
```

## Secrets and configuration — never commit these

- `env.json` (gitignored) — read in Dart with `String.fromEnvironment(...)`:
  ```json
  {
    "SUPABASE_URL": "https://xxxx.supabase.co",
    "SUPABASE_ANON_KEY": "sb_publishable_...",
    "GOOGLE_API_KEY": "key used for Places + Routes HTTP calls",
    "ANDROID_PACKAGE": "com.example.commute_app",
    "ANDROID_CERT_SHA1": "SHA1 fingerprint WITHOUT colons",
    "IOS_BUNDLE_ID": "com.example.commuteApp"
  }
  ```
  Commit an `env.example.json` with placeholder values.
- **Android Maps SDK key**: `MAPS_API_KEY=...` in `android/local.properties` (already gitignored),
  injected into `AndroidManifest.xml` through `manifestPlaceholders`.
- **iOS Maps SDK key**: `ios/Flutter/Secrets.xcconfig` (gitignored) defining `MAPS_API_KEY`,
  included from `Debug.xcconfig` / `Release.xcconfig`, exposed in `Info.plist` as `GMSApiKey`,
  read in `AppDelegate.swift` with `Bundle.main.object(forInfoDictionaryKey: "GMSApiKey")`.
- Never use or ask for the Supabase `service_role` / secret key in the app.
- Never print keys in logs.

## Folder structure (target)

```
lib/
  main.dart                 # Supabase.initialize, MaterialApp, auth gate
  config.dart               # all String.fromEnvironment values in one place
  models/                   # Profile, Commute, RideRequest, LatLngPoint, PlaceSuggestion…
  services/
    auth_service.dart
    profile_service.dart
    commute_service.dart
    ride_request_service.dart
    places_service.dart     # Places API (New)
    routes_service.dart     # Routes API
    location_service.dart   # geolocator permission + current position
    fare.dart               # pure fare calculation
    stop_ordering.dart      # pure waypoint-ordering logic
  screens/
    auth/                   # login, sign-up
    home/                   # home shell with tabs
    driver/                 # publish commute, my commutes, commute requests
    passenger/              # find a ride, commute details, request ride, my requests
    history/
    profile/
  widgets/                  # shared widgets (address field, route map, status chip…)
supabase/
  schema.sql                # initial schema (already applied by the human)
  migrations/               # 001_…sql, 002_…sql — the human runs these in the SQL Editor
test/                       # unit tests for pure logic
```

## Database (Supabase, schema `public`)

Already created by `supabase/schema.sql`. RLS is ON for every table.

**profiles** — `id uuid PK → auth.users`, `full_name`, `phone`, `created_at`.
Auto-created by trigger `on_auth_user_created` from sign-up metadata
(`data: {'full_name': ..., 'phone': ...}`).

**commutes** — `id`, `driver_id → profiles`, `origin_address`, `origin_lat`, `origin_lng`,
`dest_address`, `dest_lat`, `dest_lng`, `departure_time timestamptz`, `seats_available int`,
`rate_per_km numeric(5,2)` (default 0.10), `route_polyline text`, `total_distance_m int`,
`base_route_polyline text`, `base_distance_m int` (migration 002 — the driver-only route;
`route_polyline`/`total_distance_m` change when passengers are accepted, the base stays),
`status` ∈ `active | completed | cancelled`, `created_at`.

**ride_requests** — `id`, `commute_id → commutes`, `passenger_id → profiles`,
`pickup_address/lat/lng`, `dropoff_address/lat/lng`, `leg_distance_m int`, `fare numeric(6,2)`,
`status` ∈ `pending | accepted | rejected | completed`, `created_at`.
`unique (commute_id, passenger_id)`. Realtime is enabled on this table.

RLS summary:
- profiles: any authenticated user can read; users update only their own.
- commutes: any authenticated user can read; only the driver inserts/updates/deletes their own.
- ride_requests: visible to its passenger and to the commute's driver; passengers insert their
  own (not on their own commute); passenger or driver can update; passenger can delete own.

**Schema changes:** never assume you can run SQL. Write a new numbered file in
`supabase/migrations/`, make it safe to re-run where practical (`if not exists`,
`drop policy if exists`, `create or replace`), and tell the human to run it in the
Supabase SQL Editor. Keep `supabase/schema.sql` unchanged.

When RLS blocks something, Supabase usually returns empty results or updates 0 rows rather than
an error. If data "disappears", check policies before debugging Dart code.

## Google APIs — HTTP details

Send on every Places/Routes request:
- `X-Goog-Api-Key: <GOOGLE_API_KEY>`
- `X-Goog-FieldMask: <fields>` (required by both APIs)
- On Android: `X-Android-Package: <ANDROID_PACKAGE>` and `X-Android-Cert: <ANDROID_CERT_SHA1>`
- On iOS: `X-Ios-Bundle-Identifier: <IOS_BUNDLE_ID>`

(The key is restricted by app; these headers are how plain HTTP calls prove which app they come
from. Put header building in ONE helper.)

**Places autocomplete**: `POST https://places.googleapis.com/v1/places:autocomplete`
body `{"input": "...", "sessionToken": "<uuid>", "locationBias": {"circle": {"center": {"latitude": ..., "longitude": ...}, "radius": 50000}}}`
→ `suggestions[].placePrediction.placeId`, `.text.text`.

**Place details**: `GET https://places.googleapis.com/v1/places/{placeId}`
with `X-Goog-FieldMask: id,formattedAddress,location` (pass the same `sessionToken` as a query
param to close the session) → `location.latitude`, `location.longitude`, `formattedAddress`.

**Routes**: `POST https://routes.googleapis.com/directions/v2:computeRoutes`
with `X-Goog-FieldMask: routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline`
body:
```json
{
  "origin":      {"location": {"latLng": {"latitude": 0, "longitude": 0}}},
  "destination": {"location": {"latLng": {"latitude": 0, "longitude": 0}}},
  "intermediates": [{"location": {"latLng": {"latitude": 0, "longitude": 0}}}],
  "travelMode": "DRIVE"
}
```
Do NOT use `optimizeWaypointOrder` — it doesn't guarantee pickup before drop-off.

Debounce autocomplete (~400 ms) and don't call any Google API in `build()`.

## Domain rules

- **Fare** = `leg_distance_km × rate_per_km`, rounded to the nearest €0.10, minimum €0.50.
  Implemented once in `services/fare.dart` and unit-tested.
- A passenger cannot request their own commute (enforced in UI and RLS).
- A commute is shown in "Find a ride" only if `status = 'active'`, `seats_available > 0`,
  `departure_time > now()`, and the driver is not the current user.
- Accepting a request lowers `seats_available` by 1. Declining changes nothing else.
- Only `completed` requests count as "rode together" in history.

## Coding conventions

- Null-safe Dart, `const` constructors where possible, `flutter analyze` clean.
- Models have `fromMap(Map<String, dynamic>)` and, where needed, `toInsertMap()`.
- Services throw readable exceptions; screens catch them and show a `SnackBar`.
- Every async screen shows a loading state, an error state, and an empty state.
- Keep widgets small; extract to `widgets/` when reused.
- Comments explain *why*, not *what*. This code will be read by a professor.

## How to work on a plan

1. Read the plan fully before writing code. Check prerequisites.
2. Implement tasks in order. Run `flutter analyze` and fix issues as you go.
3. Write unit tests for any pure logic the plan mentions.
4. At the end, list clearly: what was done, files created/changed, any **human steps**
   (SQL to run, keys to add, console settings), and how to manually test the acceptance criteria.
5. Do not start the next plan unless asked.
