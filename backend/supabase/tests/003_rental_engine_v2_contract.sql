-- Run after migrations:
-- psql "$DATABASE_URL" -v ON_ERROR_STOP=1 +--   -f backend/supabase/tests/003_rental_engine_v2_contract.sql

begin;

do $$
declare
  v_zone_count integer;
  v_config jsonb;
begin
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'bookings'
      and column_name = 'pickup_window_expires_at'
  ) then
    raise exception 'Pickup window columns are missing';
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'vehicle_availability_no_overlap'
      and contype = 'x'
  ) then
    raise exception 'Availability overlap exclusion constraint is missing';
  end if;

  if not exists (
    select 1 from pg_proc
    where proname = 'create_booking_v2_atomic' and prosecdef
  ) then
    raise exception 'V2 booking RPC is not SECURITY DEFINER';
  end if;

  if not exists (
    select 1 from pg_proc
    where proname = 'authorize_vehicle_access_v2' and prosecdef
  ) then
    raise exception 'Server-side vehicle access authorization is missing';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'vehicle_availability_blocks'
      and policyname = 'availability_business_write'
  ) then
    raise exception 'Business availability tenant policy is missing';
  end if;

  select value into v_config
  from public.platform_configuration
  where key = 'rentalEngine';
  if coalesce((v_config ->> 'pickupWindowMinutes')::integer, 0) <> 15 then
    raise exception 'Pickup window must be config-driven with a 15 minute demo value';
  end if;

  select count(*) into v_zone_count
  from public.cargo_zones zone
  join public.cities city on city.id = zone.city_id
  where city.slug = 'van' and zone.active;
  if v_zone_count < 9 then
    raise exception 'Van demo zones are incomplete';
  end if;

  if not (
    tstzrange(
      '2026-08-31 14:00:00+03'::timestamptz,
      '2026-08-31 17:00:00+03'::timestamptz,
      '[)'
    )
    &&
    tstzrange(
      '2026-08-31 16:00:00+03'::timestamptz,
      '2026-08-31 18:00:00+03'::timestamptz,
      '[)'
    )
  ) then
    raise exception 'Booking conflict interval semantics are invalid';
  end if;

  if (
    tstzrange(
      '2026-08-31 14:00:00+03'::timestamptz,
      '2026-08-31 17:00:00+03'::timestamptz,
      '[)'
    )
    &&
    tstzrange(
      '2026-08-31 17:00:00+03'::timestamptz,
      '2026-08-31 18:00:00+03'::timestamptz,
      '[)'
    )
  ) then
    raise exception 'Adjacent booking intervals must remain allowed';
  end if;
end;
$$;

rollback;
