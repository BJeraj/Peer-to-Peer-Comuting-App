# Plan 4 — Accepting Requests & Waypoint Routing

> Read `CLAUDE.md` first. Plans 1–3 must be complete. This is the hardest milestone —
> keep the logic small, pure and tested.

## Goal

A driver sees incoming requests for their commute in real time and can accept or decline them.
Accepting is atomic (status + seat count together), then the driver's route is recalculated to
pass through every accepted passenger's pickup and drop-off in a valid order. Passengers see
their request status change live.

## Tasks

### 1. Database migration — atomic accept/decline
Create `supabase/migrations/003_accept_decline.sql`:
```sql
-- Accepting changes two tables; doing it in one function keeps them consistent
-- (no accepted request without a seat being taken, no negative seats).
create or replace function public.accept_ride_request(p_request_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_commute_id uuid;
begin
  select r.commute_id into v_commute_id
  from public.ride_requests r
  join public.commutes c on c.id = r.commute_id
  where r.id = p_request_id
    and r.status = 'pending'
    and c.driver_id = (select auth.uid())
    and c.status = 'active'
  for update;

  if v_commute_id is null then
    raise exception 'Request not found, not pending, or not yours to accept';
  end if;

  update public.commutes
     set seats_available = seats_available - 1
   where id = v_commute_id and seats_available > 0;

  if not found then
    raise exception 'No seats left on this commute';
  end if;

  update public.ride_requests set status = 'accepted' where id = p_request_id;
end;
$$;

create or replace function public.decline_ride_request(p_request_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  update public.ride_requests r
     set status = 'rejected'
    from public.commutes c
   where r.id = p_request_id
     and c.id = r.commute_id
     and c.driver_id = (select auth.uid())
     and r.status = 'pending';

  if not found then
    raise exception 'Request not found, not pending, or not yours to decline';
  end if;
end;
$$;

grant execute on function public.accept_ride_request(uuid) to authenticated;
grant execute on function public.decline_ride_request(uuid) to authenticated;
```
`security invoker` means RLS still applies — the function can only do what the driver could
do anyway, it just does it in one transaction.

### 2. Stop ordering (pure logic + tests)
`services/stop_ordering.dart`:
```dart
class Stop { final LatLng point; final String requestId; final bool isPickup; ... }

/// Orders stops along the driver's BASE route so the vehicle visits them in travel order,
/// guaranteeing each passenger's pickup comes before their drop-off.
List<Stop> orderStops(List<LatLng> baseRoutePoints, List<Stop> stops);
```
Algorithm:
1. For each stop, find the index of the nearest point on `baseRoutePoints`
   (`Geolocator.distanceBetween`). That index = progress along the route.
2. Sort stops by index (ties: pickups before drop-offs).
3. For each request, if its drop-off ended up before its pickup, move the drop-off to directly
   after the pickup.

`test/stop_ordering_test.dart`: simple straight-line route of ~10 points; cases for one
passenger, two non-overlapping passengers, two overlapping passengers, and a "reversed"
passenger (drop-off nearer the start than pickup) — pickup must still come first.

Note: Routes API allows max 25 intermediates; with ≤ 6 seats we use at most 12. Assert it.

### 3. Route recalculation
In `commute_service.dart` add `recalculateRoute(commuteId)`:
1. Load the commute (with `base_route_polyline`) and all its `accepted` requests.
2. Build stops, `orderStops(...)`.
3. `RoutesService.computeRoute(origin, destination, stops: ordered points)`.
4. Update `route_polyline` and `total_distance_m` on the commute.
   If there are no accepted requests, restore the base polyline and distance.

Call it after every successful accept. If the Routes call fails, the accept still stands —
show "Request accepted, but the route could not be updated. Pull to refresh to retry." and
offer a **Recalculate route** button on the commute screen.

### 4. Ride request service additions
- `accept(requestId)` → `supabase.rpc('accept_ride_request', params: {'p_request_id': id})`,
  then `recalculateRoute`.
- `decline(requestId)` → `rpc('decline_ride_request', ...)`.
- `streamForCommute(commuteId)` → `supabase.from('ride_requests').stream(primaryKey: ['id'])
  .eq('commute_id', commuteId)`; join passenger names with a separate `profiles` query by ids
  (streams don't support joins), cached in the screen.
- `streamMine()` → stream of the current user's requests (for live status on the passenger side).
- Map `PostgrestException` messages from the functions to friendly SnackBar text.

### 5. Driver commute detail screen (replace the Plan 2 placeholder section)
`screens/driver/commute_requests_screen.dart` or a section of the driver detail screen:
- Map with the current `route_polyline` and numbered stop markers in visiting order
  (green = pickup, red = drop-off, labels like "1 · Pickup · Ana").
- Live list (StreamBuilder) grouped as **Pending**, **Accepted**, **Declined**.
  Each pending item: passenger name, pickup → drop-off addresses, leg distance, fare,
  **Accept** / **Decline** buttons (disable both while a call is running).
- Header: seats left, total distance, total expected cash (sum of accepted fares).
- Badge on the **Offer a ride** tab / commute card showing the number of pending requests
  (simple count query on screen load is fine).

### 6. Passenger side live status
Update the passenger's My requests and commute details screens to use `streamMine()` so status
changes appear without refresh. When accepted, the passenger's commute details map shows the
driver's updated route.

## Acceptance criteria

- [ ] `flutter test` passes, including stop ordering.
- [ ] Passenger sends a request → it appears on the driver's screen within a few seconds without
      refreshing.
- [ ] Accept → request becomes `accepted`, `seats_available` drops by 1, map shows the new
      route through pickup and drop-off with numbered markers in the right order.
- [ ] Two passengers accepted → both sets of stops included, each pickup before its drop-off.
- [ ] Decline → status `rejected`, seats and route unchanged.
- [ ] Accepting when no seats are left shows "No seats left on this commute".
- [ ] Passenger sees the status change live.
- [ ] `flutter analyze` clean.

## Human steps to report at the end

- Run `003_accept_decline.sql` in the Supabase SQL Editor.
- Confirm Realtime is enabled for `ride_requests` (Database → Publications → supabase_realtime).

## Out of scope

Contact buttons, completing trips, history (Plan 5).
