# Plan 1 — Setup, Configuration & Authentication

> Read `CLAUDE.md` first. It holds the stack, schema, secrets setup and conventions.

## Goal

The app starts, connects to Supabase, and users can sign up, log in, log out, and land on a
home screen with two tabs: **Offer a ride** and **Find a ride**.

## Current state (done by the human)

- Flutter project exists; packages added: `supabase_flutter`, `google_maps_flutter`,
  `geolocator`, `http`, `url_launcher`, `flutter_polyline_points`.
- Supabase project exists; `supabase/schema.sql` has been run (tables, trigger, RLS, realtime).
- Google Cloud keys exist (Maps SDK Android key, Places+Routes key).

## Tasks

### 1. Project hygiene
- Add `intl` if missing.
- Update `.gitignore`: `env.json`, `ios/Flutter/Secrets.xcconfig`.
- Create `env.example.json` with the keys listed in `CLAUDE.md` (placeholder values).
- Create `lib/config.dart` exposing every value via `String.fromEnvironment`, plus an
  `assertConfigured()` that throws a clear message if `SUPABASE_URL` or `SUPABASE_ANON_KEY`
  is empty (hint: "run with --dart-define-from-file=env.json").
- If `supabase/schema.sql` is missing from the repo, tell the human to copy it in.

### 2. Platform configuration
**Android**
- Read `MAPS_API_KEY` from `android/local.properties` in `android/app/build.gradle(.kts)` and
  pass it via `manifestPlaceholders["mapsApiKey"]`.
- `AndroidManifest.xml`: permissions `INTERNET`, `ACCESS_FINE_LOCATION`,
  `ACCESS_COARSE_LOCATION`; `<meta-data android:name="com.google.android.geo.API_KEY"
  android:value="${mapsApiKey}"/>` inside `<application>`; a `<queries>` block for
  `tel`, `sms` and `https` intents (needed by `url_launcher` in Plan 5).
- Ensure `minSdk` is at least what the packages need (≥ 21; raise if a build error says so).

**iOS** (prepare now, even if Xcode isn't installed yet — don't try to build iOS)
- `ios/Flutter/Secrets.xcconfig` pattern from `CLAUDE.md` (create `Secrets.example.xcconfig`
  committed, real one gitignored); include it from `Debug.xcconfig` and `Release.xcconfig`
  with `#include? "Secrets.xcconfig"`.
- `Info.plist`: `GMSApiKey = $(MAPS_API_KEY)`, `NSLocationWhenInUseUsageDescription`,
  `LSApplicationQueriesSchemes` = `tel`, `sms`, `whatsapp`.
- `AppDelegate.swift`: `import GoogleMaps`; read `GMSApiKey` from the bundle and call
  `GMSServices.provideAPIKey(...)` before `GeneratedPluginRegistrant.register`.

### 3. Supabase init & auth gate
- `main.dart`: `WidgetsFlutterBinding.ensureInitialized()`, `assertConfigured()`,
  `Supabase.initialize(url:, anonKey:)`, then `runApp`.
- `AuthGate` widget: listens to `supabase.auth.onAuthStateChange`; no session → `LoginScreen`,
  session → `HomeScreen`.

### 4. Auth service & screens
- `services/auth_service.dart`: `signUp(email, password, fullName, phone)` passing
  `data: {'full_name': ..., 'phone': ...}`; `signIn`; `signOut`; `currentUserId`.
- `screens/auth/login_screen.dart` and `sign_up_screen.dart`:
  - Form validation: valid email, password ≥ 6 chars, full name required, phone required
    (allow `+` and digits, store as entered without spaces).
  - Loading indicator on submit; Supabase `AuthException` messages shown in a `SnackBar`.
  - If sign-up returns no session (email confirmation enabled), show
    "Check your email to confirm your account" and return to login.

### 5. Profile
- `models/profile.dart`, `services/profile_service.dart` (`getMyProfile()`, `updateMyProfile`).
- `screens/profile/profile_screen.dart`: shows and edits full name and phone; log-out button.

### 6. Home shell
- `screens/home/home_screen.dart`: `Scaffold` with `NavigationBar` — tabs
  **Offer a ride**, **Find a ride**, **History**, **Profile**.
- First three tabs are placeholder screens with a title and "Coming in Plan N" text.

### 7. Database migration
Create `supabase/migrations/001_block_self_requests.sql` (re-runnable):
```sql
drop policy if exists "Passengers can create their own requests" on public.ride_requests;

create policy "Passengers can create their own requests"
  on public.ride_requests for insert to authenticated
  with check (
    (select auth.uid()) = passenger_id
    and not exists (
      select 1 from public.commutes c
      where c.id = commute_id and c.driver_id = (select auth.uid())
    )
  );
```

## Acceptance criteria

- [ ] `flutter analyze` is clean; app runs on an Android emulator with
      `flutter run --dart-define-from-file=env.json`.
- [ ] Running without `env.json` shows a clear configuration error, not a crash deep in Supabase.
- [ ] Sign up with name + phone → a matching row appears in `profiles` with name and phone filled.
- [ ] Log out → login screen; log in → home screen; restarting the app keeps the session.
- [ ] Profile tab shows and saves name/phone changes.
- [ ] No secrets in tracked files (`git status` / `git diff` checked).

## Human steps to report at the end

- Create `env.json` from `env.example.json` and fill in real values.
- Add `MAPS_API_KEY=...` to `android/local.properties`.
- Get the debug SHA-1: `cd android && ./gradlew signingReport`.
- Run `001_block_self_requests.sql` in the Supabase SQL Editor.
- In Supabase **Authentication → Sign In / Providers → Email**, consider turning off
  "Confirm email" for easier testing.

## Out of scope

Maps, commutes, requests — later plans.
