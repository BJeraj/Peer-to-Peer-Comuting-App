-- Plan 1: a passenger must not be able to request a seat on their own commute.
-- The UI also hides this case, but RLS is the real guarantee.
-- Safe to re-run: the policy is dropped and recreated.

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
