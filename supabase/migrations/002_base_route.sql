-- Plan 2: the original driver-only route. route_polyline/total_distance_m get
-- replaced when passengers are accepted (Plan 4); the base route is kept for
-- ordering stops. Safe to re-run thanks to "if not exists".
alter table public.commutes add column if not exists base_route_polyline text;
alter table public.commutes add column if not exists base_distance_m int;
