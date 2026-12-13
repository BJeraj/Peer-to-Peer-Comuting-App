# Plan 6 — Polish, Testing, Demo Data & Report Material

> Read `CLAUDE.md` first. Plans 1–5 must be complete. No new features — this plan makes the
> existing app solid, presentable and well documented.

## Goal

The app feels finished for a demo: consistent design, no crashes on bad input or network
errors, realistic demo data, a README, and the material needed for the written report.

## Tasks

### 1. Robustness pass
Go through every screen and check:
- Loading, error (with **Retry**) and empty states exist.
- Buttons that trigger network calls are disabled while running (no double submits).
- Network loss: Supabase and Google calls fail with a friendly message, not a red screen.
  Wrap service calls with a timeout (15 s).
- Input validation: departure time in the future, seats 1–6, rate 0.00–1.00, phone format,
  pickup ≠ drop-off, origin ≠ destination.
- Expired session: if Supabase returns an auth error, sign out and return to login.
- `dispose()` cancels controllers, debouncers and stream subscriptions.
- No `print` left; use `debugPrint` only where useful.

### 2. UI consistency
- One `ThemeData` in `lib/theme.dart` (Material 3, single seed colour, readable text sizes).
- Consistent date/time format (`EEE d MMM, HH:mm`) and money format (`€1.20`) via helpers in
  `lib/utils/format.dart`.
- App name and launcher icon: set a proper display name; a simple icon via
  `flutter_launcher_icons` is optional — ask the human first.
- Check layouts on a small phone screen and with large system font size.

### 3. Tests
- Keep existing unit tests (fare, distance-to-route, stop ordering) green.
- Add unit tests for `format.dart` and for model `fromMap` parsing (including null polyline
  and numeric fields arriving as `int` or `String`).
- Add one widget test: login screen validation messages.

### 4. Demo seed data
Create `supabase/seed/demo_seed.sql` and a short `supabase/seed/README.md`:
- The human first creates 4 demo users in the app (or Authentication → Add user):
  e.g. Ana (driver), Marko (driver), Eva and Luka (passengers).
- The seed script looks users up by email (`select id from auth.users where email = ...`) and
  inserts: 3–4 active commutes on real routes around Ljubljana with future departure times,
  pending/accepted/rejected requests, and 2 completed historical trips so History isn't empty.
- Polylines in seed data may be NULL; the app must handle that (draw a straight line or no
  line, and offer **Recalculate route** for the driver).
- Script must be re-runnable: delete the demo users' commutes first.

### 5. README.md
Replace the default README with:
- Project description (from `CLAUDE.md`), feature list, screenshots placeholder section.
- Architecture overview + a Mermaid diagram:
  Flutter app ↔ Supabase (Auth, Postgres + RLS, Realtime) and ↔ Google (Maps SDK, Places, Routes).
- Setup: Flutter version, `env.json`, `local.properties`, iOS `Secrets.xcconfig`, running the
  SQL files in order (`schema.sql`, then migrations 001–004, then optional seed).
- How to run on Android and iOS.
- Security notes: RLS policies summary, why the anon key is safe to ship, key restrictions,
  security-invoker database functions for atomic operations.
- Known limitations & future work: corridor matching on the server, server-side proxy for
  Google APIs (Supabase Edge Function), phone privacy, ratings, push notifications,
  recurring weekly commutes, in-app payments.

### 6. Report material
Create `docs/` with:
- `docs/architecture.md` — the Mermaid architecture diagram and a sequence diagram of the full
  cycle (publish → request → realtime notify → accept RPC → route recalculation → complete).
- `docs/database.md` — ER diagram in Mermaid (`erDiagram`) for profiles, commutes,
  ride_requests; table/column descriptions; RLS policy table; the database functions and why
  they exist.
- `docs/demo-script.md` — a step-by-step 3–4 minute demo walkthrough with two devices,
  including what to say at each step.
- `docs/test-checklist.md` — manual test cases (all acceptance criteria from Plans 1–5) with
  a checkbox column for the human to tick on a real device.

### 7. Final checks
- `flutter analyze` clean, `flutter test` green.
- Build a release APK: `flutter build apk --release --dart-define-from-file=env.json`
  (note in the README that the release SHA-1 must be added to the Google key restriction).
- `git grep` for keys/URLs to confirm no secrets are committed.

## Acceptance criteria

- [ ] No unhandled exceptions when tested offline, with invalid input, or with rapid taps.
- [ ] Demo seed creates a convincing dataset; History and Find a ride are populated.
- [ ] README lets someone else set up and run the project from scratch.
- [ ] `docs/` contains architecture, database and demo-script documents with diagrams.
- [ ] Release APK builds.

## Human steps to report at the end

- Create the 4 demo users, then run `demo_seed.sql`.
- Add the release SHA-1 to the Google API key restrictions if testing the release APK.
- Install Xcode and test on the iOS simulator if iOS is part of the demo.
- Record the demo video following `docs/demo-script.md`; take screenshots for the README.
