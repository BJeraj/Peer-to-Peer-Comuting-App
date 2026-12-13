# Plan 5 — Contact, Completing Trips & History

> Read `CLAUDE.md` first. Plans 1–4 must be complete.

## Goal

After a request is accepted, driver and passenger can call, text or WhatsApp each other.
The driver can mark a commute as completed, which completes all accepted requests. Both users
see a trip history: rides they drove and rides they took.

## Tasks

### 1. Database migration — complete a commute atomically
Create `supabase/migrations/004_complete_commute.sql`:
```sql
create or replace function public.complete_commute(p_commute_id uuid)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  update public.commutes
     set status = 'completed'
   where id = p_commute_id
     and driver_id = (select auth.uid())
     and status = 'active';

  if not found then
    raise exception 'Commute not found, not active, or not yours';
  end if;

  update public.ride_requests
     set status = 'completed'
   where commute_id = p_commute_id and status = 'accepted';

  -- Pending requests can no longer happen once the trip is over.
  update public.ride_requests
     set status = 'rejected'
   where commute_id = p_commute_id and status = 'pending';
end;
$$;

grant execute on function public.complete_commute(uuid) to authenticated;
```

### 2. Contact service
`services/contact_service.dart`:
- `call(phone)` → `tel:<phone>`
- `sms(phone, {String? body})` → `sms:<phone>?body=...` (URL-encode the body)
- `whatsapp(phone, {String? text})` → `https://wa.me/<digits only, no +>?text=...`
  opened with `LaunchMode.externalApplication`.
- Normalise phone numbers (strip spaces, dashes, brackets). If launching fails, show
  "Could not open <app>" and offer to copy the number to the clipboard.
- Pre-filled message example: "Hi, it's Ana from the commute app about the ride on
  Mon 14 Dec 07:30 (Ljubljana → Kranj)."

### 3. Contact UI
`widgets/contact_buttons.dart`: a row of three icon buttons (Call, SMS, WhatsApp).
- **Passenger**: on commute details, when their request is `accepted`, show the driver's
  name, phone, and contact buttons. Load the phone from `profiles` only at that point.
- **Driver**: on each accepted request in the commute screen, show the passenger's phone and
  contact buttons.
- Never show contact buttons for `pending` or `rejected` requests.

### 4. Completing a commute
- Driver commute screen: **Mark as completed** button, visible when status is `active`
  (and ideally after departure time; before it, show a confirmation warning
  "Departure time hasn't passed yet — complete anyway?").
- Calls `rpc('complete_commute', ...)`; on success the screen becomes read-only with a
  "Completed" status chip and a summary: passengers carried, total distance, total cash.
- Driver can still **Cancel commute** (from Plan 2) while active; cancelling should also set
  pending/accepted requests to `rejected` — add a `cancel_commute` function to the same
  migration file following the pattern above, and switch `CommuteService.cancel` to use it.

### 5. History
`services/history_service.dart`:
- `ridesIDrove()` → my commutes with `status = 'completed'`, each with its completed requests
  and passenger names:
  `.select('*, ride_requests(fare, leg_distance_m, status, passenger:profiles(full_name))')`
  then filter requests to `completed` client-side.
- `ridesITook()` → my `ride_requests` with `status = 'completed'`, joined with commute and
  driver name.

`screens/history/history_screen.dart` replaces the placeholder:
- Two tabs: **Rides I drove** / **Rides I took**.
- Drove card: date, route, passengers (names), total cash received.
- Took card: date, route, driver name, fare paid.
- Summary row at the top of each tab: number of trips, total km, total € (received or paid).
- Tapping a card opens a read-only detail with the final route map.
- Empty states for both tabs.

### 6. Small cleanups
- Find a ride must not show commutes once completed/cancelled (already filtered — verify).
- My requests: completed requests show a blue "Completed" chip and are tappable to history detail.

## Acceptance criteria

- [ ] After acceptance, the passenger sees the driver's phone + contact buttons, and vice versa.
- [ ] Call opens the dialer, SMS opens messages with pre-filled text, WhatsApp opens
      (or a clear fallback appears if not installed).
- [ ] No phone numbers are shown before a request is accepted.
- [ ] Mark as completed → commute and accepted requests become `completed`, pending ones
      `rejected`, all in one step.
- [ ] One full cycle (publish → request → accept → complete) appears in **Rides I drove**
      for the driver and **Rides I took** for the passenger, with matching fares.
- [ ] `flutter analyze` clean.

## Human steps to report at the end

- Run `004_complete_commute.sql` in the Supabase SQL Editor.

## Out of scope

Visual polish, seed data, demo — Plan 6.
