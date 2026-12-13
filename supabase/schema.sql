-- =====================================================
-- Commute-sharing app: database schema
-- Run once in Supabase: SQL Editor -> New query -> Run
-- =====================================================

-- ---------- 1. TABLES ----------

-- One profile per registered user (linked to Supabase Auth)
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  full_name   text,
  phone       text,
  created_at  timestamptz not null default now()
);

-- A commute published by a driver
create table public.commutes (
  id                uuid primary key default gen_random_uuid(),
  driver_id         uuid not null references public.profiles (id) on delete cascade,
  origin_address    text not null,
  origin_lat        double precision not null,
  origin_lng        double precision not null,
  dest_address      text not null,
  dest_lat          double precision not null,
  dest_lng          double precision not null,
  departure_time    timestamptz not null,
  seats_available   int not null default 3 check (seats_available >= 0),
  rate_per_km       numeric(5,2) not null default 0.10 check (rate_per_km >= 0),
  route_polyline    text,           -- encoded polyline from the Routes API
  total_distance_m  int,
  status            text not null default 'active'
                    check (status in ('active', 'completed', 'cancelled')),
  created_at        timestamptz not null default now()
);

-- A passenger's request to join a commute
create table public.ride_requests (
  id               uuid primary key default gen_random_uuid(),
  commute_id       uuid not null references public.commutes (id) on delete cascade,
  passenger_id     uuid not null references public.profiles (id) on delete cascade,
  pickup_address   text not null,
  pickup_lat       double precision not null,
  pickup_lng       double precision not null,
  dropoff_address  text not null,
  dropoff_lat      double precision not null,
  dropoff_lng      double precision not null,
  leg_distance_m   int,
  fare             numeric(6,2),
  status           text not null default 'pending'
                   check (status in ('pending', 'accepted', 'rejected', 'completed')),
  created_at       timestamptz not null default now(),
  unique (commute_id, passenger_id)   -- one request per passenger per commute
);

create index on public.commutes (driver_id);
create index on public.commutes (status, departure_time);
create index on public.ride_requests (commute_id);
create index on public.ride_requests (passenger_id);


-- ---------- 2. AUTO-CREATE A PROFILE ON SIGN-UP ----------

create function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (
    new.id,
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'phone'
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();


-- ---------- 3. ROW LEVEL SECURITY ----------

alter table public.profiles      enable row level security;
alter table public.commutes      enable row level security;
alter table public.ride_requests enable row level security;

-- PROFILES
create policy "Logged-in users can view profiles"
  on public.profiles for select to authenticated
  using (true);

create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- COMMUTES
create policy "Logged-in users can view commutes"
  on public.commutes for select to authenticated
  using (true);

create policy "Drivers can create their own commutes"
  on public.commutes for insert to authenticated
  with check ((select auth.uid()) = driver_id);

create policy "Drivers can update their own commutes"
  on public.commutes for update to authenticated
  using ((select auth.uid()) = driver_id)
  with check ((select auth.uid()) = driver_id);

create policy "Drivers can delete their own commutes"
  on public.commutes for delete to authenticated
  using ((select auth.uid()) = driver_id);

-- RIDE REQUESTS
create policy "Passengers and drivers can view related requests"
  on public.ride_requests for select to authenticated
  using (
    (select auth.uid()) = passenger_id
    or exists (
      select 1 from public.commutes c
      where c.id = commute_id and c.driver_id = (select auth.uid())
    )
  );

create policy "Passengers can create their own requests"
  on public.ride_requests for insert to authenticated
  with check ((select auth.uid()) = passenger_id);

create policy "Passengers and drivers can update related requests"
  on public.ride_requests for update to authenticated
  using (
    (select auth.uid()) = passenger_id
    or exists (
      select 1 from public.commutes c
      where c.id = commute_id and c.driver_id = (select auth.uid())
    )
  );

create policy "Passengers can delete their own requests"
  on public.ride_requests for delete to authenticated
  using ((select auth.uid()) = passenger_id);


-- ---------- 4. REALTIME (driver sees new requests instantly) ----------

alter publication supabase_realtime add table public.ride_requests;
