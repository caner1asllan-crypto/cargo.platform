-- CarGo Rental Engine V2.
--
-- V1 RPC signatures remain valid. V2 adds explicit reservation ranges,
-- pickup windows, configurable pricing/zones, business availability blocks,
-- vehicle defects and server-owned lifecycle operations.

begin;

create type public.reservation_type as enum ('instant', 'scheduled', 'multiDay');
create type public.reservation_state_v2 as enum (
  'reserved', 'pickup', 'active', 'returnPending', 'completed',
  'cancelled', 'expired', 'noShow', 'incident', 'disputed'
);
create type public.vehicle_calendar_status as enum (
  'maintenance', 'businessBlock', 'offline', 'offlineReservation'
);
create type public.vehicle_area as enum (
  'front', 'rear', 'frontRight', 'frontLeft', 'rearRight', 'rearLeft',
  'rightSide', 'leftSide', 'roof', 'wheel', 'interior', 'trunk', 'other'
);
create type public.outbox_status as enum ('pending', 'processing', 'sent', 'failed');

insert into public.platform_configuration (key, value, is_public)
values (
  'rentalEngine',
  '{
    "pickupWindowMinutes": 15,
    "reservationAdvanceDays": 60,
    "maximumRentalDays": 30,
    "minimumKeylessProximityMeters": 150,
    "awaitingPaymentTtlMinutes": 10,
    "scheduledNoShowEnabled": true,
    "cancellationRules": {
      "freeCancellationMinutes": 15,
      "lateCancellationFeeBasisPoints": 1000
    }
  }'::jsonb,
  true
)
on conflict (key) do update set
  value = excluded.value,
  is_public = excluded.is_public,
  updated_at = now();

alter table public.vehicle_pricing
  add column per_minute_amount_minor bigint,
  add column twelve_hour_amount_minor bigint,
  add column weekly_amount_minor bigint,
  add column included_km integer not null default 100,
  add column extra_km_amount_minor bigint not null default 1000,
  add column service_fee_minor bigint not null default 0,
  add column reservation_fee_minor bigint not null default 0,
  add column deposit_amount_minor bigint not null default 0,
  add column discount_basis_points integer not null default 0,
  add column platform_commission_basis_points integer;

update public.vehicle_pricing
set
  per_minute_amount_minor = greatest(1, ceil(hourly_amount_minor / 60.0)),
  twelve_hour_amount_minor = least(daily_amount_minor, six_hour_amount_minor * 2),
  weekly_amount_minor = daily_amount_minor * 6,
  platform_commission_basis_points = coalesce(
    (
      select (configuration.value ->> 'basisPoints')::integer
      from public.platform_configuration configuration
      where configuration.key = 'commission'
    ),
    1500
  );

create or replace function public.fill_vehicle_pricing_v2()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.per_minute_amount_minor := coalesce(
    new.per_minute_amount_minor,
    greatest(1, ceil(new.hourly_amount_minor / 60.0))
  );
  new.twelve_hour_amount_minor := coalesce(
    new.twelve_hour_amount_minor,
    least(new.daily_amount_minor, new.six_hour_amount_minor * 2)
  );
  new.weekly_amount_minor := coalesce(
    new.weekly_amount_minor,
    new.daily_amount_minor * 6
  );
  new.platform_commission_basis_points := coalesce(
    new.platform_commission_basis_points,
    (
      select (configuration.value ->> 'basisPoints')::integer
      from public.platform_configuration configuration
      where configuration.key = 'commission'
    ),
    1500
  );
  return new;
end;
$$;

create trigger vehicle_pricing_v2_defaults
before insert or update on public.vehicle_pricing
for each row execute function public.fill_vehicle_pricing_v2();

alter table public.vehicle_pricing
  alter column per_minute_amount_minor set not null,
  alter column twelve_hour_amount_minor set not null,
  alter column weekly_amount_minor set not null,
  alter column platform_commission_basis_points set not null,
  add constraint vehicle_pricing_v2_amounts_check check (
    per_minute_amount_minor > 0
    and twelve_hour_amount_minor > 0
    and weekly_amount_minor > 0
    and included_km >= 0
    and extra_km_amount_minor >= 0
    and service_fee_minor >= 0
    and reservation_fee_minor >= 0
    and deposit_amount_minor >= 0
    and discount_basis_points between 0 and 10000
    and platform_commission_basis_points between 0 and 10000
  );

alter table public.bookings
  add column reservation_type public.reservation_type not null default 'scheduled',
  add column reservation_state public.reservation_state_v2 not null default 'reserved',
  add column pickup_window_starts_at timestamptz,
  add column pickup_window_expires_at timestamptz,
  add column pickup_started_at timestamptz,
  add column expired_at timestamptz,
  add column no_show_at timestamptz,
  add column included_km integer not null default 0,
  add column reservation_fee_minor bigint not null default 0,
  add column discount_amount_minor bigint not null default 0,
  add column deposit_authorization_minor bigint not null default 0,
  add column quote_snapshot jsonb not null default '{}'::jsonb,
  add constraint bookings_pickup_window_check check (
    pickup_window_starts_at is null
    or (
      pickup_window_expires_at is not null
      and pickup_window_expires_at > pickup_window_starts_at
    )
  ),
  add constraint bookings_v2_amounts_check check (
    included_km >= 0
    and reservation_fee_minor >= 0
    and discount_amount_minor >= 0
    and deposit_authorization_minor >= 0
  );

update public.bookings
set
  reservation_state = case status
    when 'active' then 'active'::public.reservation_state_v2
    when 'completed' then 'completed'::public.reservation_state_v2
    when 'cancelled' then 'cancelled'::public.reservation_state_v2
    else 'reserved'::public.reservation_state_v2
  end,
  pickup_window_starts_at = start_at,
  pickup_window_expires_at = start_at + interval '15 minutes';

alter table public.bookings
  drop constraint if exists bookings_gross_amount_minor_check;
alter table public.bookings
  add constraint bookings_gross_amount_minor_check check (
    gross_amount_minor =
      greatest(package_amount_minor - discount_amount_minor, 0)
      + service_fee_minor
      + reservation_fee_minor
      + tax_amount_minor
  );

create table public.cities (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9-]+$'),
  name text not null,
  country_code char(2) not null default 'TR',
  timezone text not null default 'Europe/Istanbul',
  center_latitude double precision not null check (center_latitude between -90 and 90),
  center_longitude double precision not null check (center_longitude between -180 and 180),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.cargo_zones (
  id uuid primary key default gen_random_uuid(),
  city_id uuid not null references public.cities(id) on delete restrict,
  name text not null,
  boundary polygon not null,
  geojson jsonb not null check (geojson ->> 'type' in ('Polygon', 'MultiPolygon')),
  center_latitude double precision not null check (center_latitude between -90 and 90),
  center_longitude double precision not null check (center_longitude between -180 and 180),
  pickup_allowed boolean not null default true,
  dropoff_allowed boolean not null default true,
  capacity integer check (capacity is null or capacity > 0),
  active boolean not null default true,
  operating_hours jsonb not null default '{"alwaysOpen":true}'::jsonb,
  extra_fee_minor bigint not null default 0 check (extra_fee_minor >= 0),
  provider_restrictions uuid[] not null default '{}',
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (city_id, name)
);
create index cargo_zones_city_idx on public.cargo_zones(city_id, active);

alter table public.rentals
  add column pickup_zone_id uuid references public.cargo_zones(id) on delete set null,
  add column dropoff_zone_id uuid references public.cargo_zones(id) on delete set null,
  add column last_extended_at timestamptz,
  add column incident_open boolean not null default false;

create table public.vehicle_availability_blocks (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  business_id uuid not null references public.businesses(id) on delete cascade,
  status public.vehicle_calendar_status not null,
  start_at timestamptz not null,
  end_at timestamptz not null,
  reason text,
  source_reference text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_at > start_at)
);
create index vehicle_availability_vehicle_idx
  on public.vehicle_availability_blocks(vehicle_id, start_at, end_at);
alter table public.vehicle_availability_blocks
  add constraint vehicle_availability_no_overlap
  exclude using gist (
    vehicle_id with =,
    tstzrange(start_at, end_at, '[)') with &&
  );

create table public.vehicle_defects (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  business_id uuid not null references public.businesses(id) on delete cascade,
  area public.vehicle_area not null,
  description text not null check (char_length(description) between 3 and 2000),
  observed_at timestamptz not null,
  is_current boolean not null default true,
  resolved_at timestamptz,
  recorded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (is_current or resolved_at is not null)
);
create index vehicle_defects_current_idx
  on public.vehicle_defects(vehicle_id, observed_at desc) where is_current;

create table public.vehicle_defect_images (
  id uuid primary key default gen_random_uuid(),
  defect_id uuid not null references public.vehicle_defects(id) on delete cascade,
  object_path text not null,
  mime_type text not null check (mime_type in ('image/jpeg', 'image/png', 'image/webp')),
  size_bytes bigint not null check (size_bytes between 1 and 10485760),
  checksum_sha256 text not null,
  captured_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.damage_reports
  add column area public.vehicle_area not null default 'other',
  add column inspection_kind public.inspection_kind,
  add column occurred_at timestamptz not null default now(),
  add column reservation_id uuid references public.bookings(id) on delete restrict;

create table public.damage_report_images (
  id uuid primary key default gen_random_uuid(),
  damage_report_id uuid not null references public.damage_reports(id) on delete cascade,
  object_path text not null,
  mime_type text not null check (mime_type in ('image/jpeg', 'image/png', 'image/webp')),
  size_bytes bigint not null check (size_bytes between 1 and 10485760),
  checksum_sha256 text not null,
  captured_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.rental_extensions (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid not null references public.rentals(id) on delete restrict,
  requested_by uuid not null references auth.users(id) on delete restrict,
  previous_end_at timestamptz not null,
  requested_end_at timestamptz not null,
  additional_amount_minor bigint not null check (additional_amount_minor >= 0),
  status text not null check (status in ('approved', 'rejected')),
  rejection_code text,
  created_at timestamptz not null default now(),
  check (requested_end_at > previous_end_at)
);
create index rental_extensions_rental_idx
  on public.rental_extensions(rental_id, created_at desc);

create table public.reservation_events (
  id bigint generated always as identity primary key,
  booking_id uuid not null references public.bookings(id) on delete restrict,
  actor_user_id uuid references auth.users(id) on delete set null,
  previous_state public.reservation_state_v2,
  next_state public.reservation_state_v2 not null,
  reason_code text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index reservation_events_booking_idx
  on public.reservation_events(booking_id, created_at);

create table public.notification_outbox (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  booking_id uuid references public.bookings(id) on delete cascade,
  category text not null,
  scheduled_for timestamptz not null,
  payload jsonb not null,
  status public.outbox_status not null default 'pending',
  attempt_count integer not null default 0 check (attempt_count >= 0),
  provider_reference text,
  last_error_code text,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  unique (booking_id, category, scheduled_for)
);
create index notification_outbox_dispatch_idx
  on public.notification_outbox(status, scheduled_for)
  where status in ('pending', 'failed');

create table public.pricing_rules (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  city_id uuid references public.cities(id) on delete cascade,
  business_id uuid references public.businesses(id) on delete cascade,
  priority integer not null default 100,
  conditions jsonb not null default '{}'::jsonb,
  adjustments jsonb not null default '{}'::jsonb,
  active_from timestamptz not null default now(),
  active_until timestamptz,
  active boolean not null default true,
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (active_until is null or active_until > active_from)
);
create index pricing_rules_match_idx
  on public.pricing_rules(active, city_id, business_id, priority, active_from);

insert into public.cities (
  id, slug, name, center_latitude, center_longitude
) values (
  '00000000-0000-4000-8000-000000000065', 'van', 'Van', 38.4942, 43.3800
)
on conflict (slug) do update set
  name = excluded.name,
  center_latitude = excluded.center_latitude,
  center_longitude = excluded.center_longitude,
  active = true,
  updated_at = now();

insert into public.cargo_zones (
  id, city_id, name, boundary, geojson, center_latitude, center_longitude
) values
  (
    '10000000-0000-4000-8000-000000000001',
    '00000000-0000-4000-8000-000000000065',
    'Van Ferit Melen Havalimanı',
    polygon '((43.318,38.455),(43.348,38.455),(43.348,38.478),(43.318,38.478))',
    '{"type":"Polygon","coordinates":[[[43.318,38.455],[43.348,38.455],[43.348,38.478],[43.318,38.478],[43.318,38.455]]]}'::jsonb,
    38.4665, 43.3330
  ),
  (
    '10000000-0000-4000-8000-000000000002',
    '00000000-0000-4000-8000-000000000065',
    'İpekyolu',
    polygon '((43.360,38.470),(43.405,38.470),(43.405,38.515),(43.360,38.515))',
    '{"type":"Polygon","coordinates":[[[43.360,38.470],[43.405,38.470],[43.405,38.515],[43.360,38.515],[43.360,38.470]]]}'::jsonb,
    38.4925, 43.3825
  ),
  (
    '10000000-0000-4000-8000-000000000003',
    '00000000-0000-4000-8000-000000000065',
    'Beşyol',
    polygon '((43.365,38.493),(43.382,38.493),(43.382,38.507),(43.365,38.507))',
    '{"type":"Polygon","coordinates":[[[43.365,38.493],[43.382,38.493],[43.382,38.507],[43.365,38.507],[43.365,38.493]]]}'::jsonb,
    38.5000, 43.3735
  ),
  (
    '10000000-0000-4000-8000-000000000004',
    '00000000-0000-4000-8000-000000000065',
    'Maraş Caddesi',
    polygon '((43.378,38.478),(43.397,38.478),(43.397,38.500),(43.378,38.500))',
    '{"type":"Polygon","coordinates":[[[43.378,38.478],[43.397,38.478],[43.397,38.500],[43.378,38.500],[43.378,38.478]]]}'::jsonb,
    38.4890, 43.3875
  ),
  (
    '10000000-0000-4000-8000-000000000005',
    '00000000-0000-4000-8000-000000000065',
    'Van AVM',
    polygon '((43.356,38.484),(43.371,38.484),(43.371,38.499),(43.356,38.499))',
    '{"type":"Polygon","coordinates":[[[43.356,38.484],[43.371,38.484],[43.371,38.499],[43.356,38.499],[43.356,38.484]]]}'::jsonb,
    38.4915, 43.3635
  ),
  (
    '10000000-0000-4000-8000-000000000006',
    '00000000-0000-4000-8000-000000000065',
    'YYÜ / Tuşba',
    polygon '((43.270,38.555),(43.325,38.555),(43.325,38.595),(43.270,38.595))',
    '{"type":"Polygon","coordinates":[[[43.270,38.555],[43.325,38.555],[43.325,38.595],[43.270,38.595],[43.270,38.555]]]}'::jsonb,
    38.5750, 43.2975
  ),
  (
    '10000000-0000-4000-8000-000000000007',
    '00000000-0000-4000-8000-000000000065',
    'İskele',
    polygon '((43.315,38.497),(43.345,38.497),(43.345,38.525),(43.315,38.525))',
    '{"type":"Polygon","coordinates":[[[43.315,38.497],[43.345,38.497],[43.345,38.525],[43.315,38.525],[43.315,38.497]]]}'::jsonb,
    38.5110, 43.3300
  ),
  (
    '10000000-0000-4000-8000-000000000008',
    '00000000-0000-4000-8000-000000000065',
    'Edremit',
    polygon '((43.245,38.405),(43.305,38.405),(43.305,38.450),(43.245,38.450))',
    '{"type":"Polygon","coordinates":[[[43.245,38.405],[43.305,38.405],[43.305,38.450],[43.245,38.450],[43.245,38.405]]]}'::jsonb,
    38.4275, 43.2750
  ),
  (
    '10000000-0000-4000-8000-000000000009',
    '00000000-0000-4000-8000-000000000065',
    'Edremit Sahil',
    polygon '((43.220,38.390),(43.275,38.390),(43.275,38.425),(43.220,38.425))',
    '{"type":"Polygon","coordinates":[[[43.220,38.390],[43.275,38.390],[43.275,38.425],[43.220,38.425],[43.220,38.390]]]}'::jsonb,
    38.4075, 43.2475
  )
on conflict (city_id, name) do update set
  boundary = excluded.boundary,
  geojson = excluded.geojson,
  center_latitude = excluded.center_latitude,
  center_longitude = excluded.center_longitude,
  active = true,
  updated_at = now();

create or replace function public.haversine_meters(
  p_latitude_a double precision,
  p_longitude_a double precision,
  p_latitude_b double precision,
  p_longitude_b double precision
)
returns double precision
language sql
immutable
parallel safe
set search_path = ''
as $$
  select 6371000.0 * 2.0 * asin(
    least(
      1.0,
      sqrt(
        power(sin(radians(p_latitude_b - p_latitude_a) / 2.0), 2)
        + cos(radians(p_latitude_a))
        * cos(radians(p_latitude_b))
        * power(sin(radians(p_longitude_b - p_longitude_a) / 2.0), 2)
      )
    )
  );
$$;

create or replace function public.create_booking_v2_atomic(
  p_vehicle_id uuid,
  p_reservation_type public.reservation_type,
  p_start_at timestamptz,
  p_end_at timestamptz,
  p_idempotency_key text
)
returns public.bookings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_now timestamptz := clock_timestamp();
  v_start_at timestamptz;
  v_existing public.bookings;
  v_vehicle public.vehicles;
  v_pricing public.vehicle_pricing;
  v_config jsonb;
  v_pickup_minutes integer;
  v_advance_days integer;
  v_maximum_days integer;
  v_duration_minutes bigint;
  v_package bigint;
  v_discount bigint;
  v_tax_bp integer;
  v_tax bigint;
  v_gross bigint;
  v_commission bigint;
  v_pickup_starts_at timestamptz;
  v_booking public.bookings;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'unauthenticated';
  end if;
  if char_length(trim(p_idempotency_key)) not between 16 and 128 then
    raise exception using errcode = '22023', message = 'invalid_idempotency_key';
  end if;
  select booking.* into v_existing
  from public.bookings booking
  where booking.user_id = v_user_id
    and booking.idempotency_key = trim(p_idempotency_key);
  if found then return v_existing; end if;

  if not exists (
    select 1 from public.user_profiles profile
    where profile.user_id = v_user_id and profile.driver_status = 'verified'
  ) then
    raise exception using errcode = '42501', message = 'driver_verification_required';
  end if;

  select configuration.value into v_config
  from public.platform_configuration configuration
  where configuration.key = 'rentalEngine';
  v_pickup_minutes := coalesce((v_config ->> 'pickupWindowMinutes')::integer, 15);
  v_advance_days := coalesce((v_config ->> 'reservationAdvanceDays')::integer, 60);
  v_maximum_days := coalesce((v_config ->> 'maximumRentalDays')::integer, 30);
  v_start_at := case when p_reservation_type = 'instant' then v_now else p_start_at end;

  if v_start_at is null or p_end_at is null or p_end_at <= v_start_at then
    raise exception using errcode = '22023', message = 'invalid_booking_range';
  end if;
  if p_reservation_type <> 'instant' and v_start_at < v_now - interval '1 minute' then
    raise exception using errcode = '22023', message = 'invalid_start_time';
  end if;
  if v_start_at > v_now + make_interval(days => v_advance_days) then
    raise exception using errcode = '22023', message = 'reservation_advance_limit';
  end if;
  if p_end_at > v_start_at + make_interval(days => v_maximum_days) then
    raise exception using errcode = '22023', message = 'maximum_rental_duration';
  end if;
  if p_reservation_type = 'multiDay' and p_end_at - v_start_at < interval '24 hours' then
    raise exception using errcode = '22023', message = 'invalid_multi_day_range';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(p_vehicle_id::text, 0));
  select vehicle.* into v_vehicle
  from public.vehicles vehicle
  join public.businesses business on business.id = vehicle.business_id
  where vehicle.id = p_vehicle_id
    and vehicle.deleted_at is null
    and vehicle.published_at is not null
    and business.status = 'approved'
    and (
      vehicle.status = 'available'
      or (v_start_at > v_now and vehicle.status in ('reserved', 'inUse'))
    )
  for update of vehicle;
  if not found then
    raise exception using errcode = 'P0001', message = 'vehicle_unavailable';
  end if;

  if exists (
    select 1 from public.vehicle_availability_blocks block
    where block.vehicle_id = p_vehicle_id
      and tstzrange(block.start_at, block.end_at, '[)')
        && tstzrange(v_start_at, p_end_at, '[)')
  ) then
    raise exception using errcode = 'P0001', message = 'vehicle_availability_blocked';
  end if;

  select pricing.* into v_pricing
  from public.vehicle_pricing pricing
  where pricing.vehicle_id = p_vehicle_id
    and pricing.active_from <= v_start_at
    and (pricing.active_until is null or pricing.active_until >= p_end_at)
  order by pricing.active_from desc limit 1;
  if not found then
    raise exception using errcode = 'P0001', message = 'pricing_unavailable';
  end if;

  v_duration_minutes := greatest(
    1,
    ceil(extract(epoch from (p_end_at - v_start_at)) / 60.0)::bigint
  );
  v_package := least(
    v_pricing.per_minute_amount_minor * v_duration_minutes,
    v_pricing.hourly_amount_minor * ceil(v_duration_minutes / 60.0)::bigint,
    v_pricing.three_hour_amount_minor * ceil(v_duration_minutes / 180.0)::bigint,
    v_pricing.six_hour_amount_minor * ceil(v_duration_minutes / 360.0)::bigint,
    v_pricing.twelve_hour_amount_minor * ceil(v_duration_minutes / 720.0)::bigint,
    v_pricing.daily_amount_minor * ceil(v_duration_minutes / 1440.0)::bigint,
    v_pricing.weekly_amount_minor * ceil(v_duration_minutes / 10080.0)::bigint
  );
  v_discount := floor(v_package * v_pricing.discount_basis_points / 10000.0);
  select coalesce((value ->> 'taxBasisPoints')::integer, 0)
  into v_tax_bp from public.platform_configuration where key = 'pricingFees';
  v_tax := ceil(
    (
      greatest(v_package - v_discount, 0)
      + v_pricing.service_fee_minor
      + v_pricing.reservation_fee_minor
    ) * coalesce(v_tax_bp, 0) / 10000.0
  );
  v_gross := greatest(v_package - v_discount, 0)
    + v_pricing.service_fee_minor + v_pricing.reservation_fee_minor + v_tax;
  v_commission := ceil(
    greatest(v_package - v_discount, 0)
      * v_pricing.platform_commission_basis_points / 10000.0
  );
  v_pickup_starts_at := case
    when p_reservation_type = 'instant' then v_now else v_start_at
  end;

  insert into public.bookings (
    user_id, business_id, vehicle_id, pricing_id, status,
    reservation_type, reservation_state, start_at, end_at,
    pickup_window_starts_at, pickup_window_expires_at, currency_code,
    package_amount_minor, service_fee_minor, reservation_fee_minor,
    discount_amount_minor, tax_amount_minor, gross_amount_minor,
    deposit_authorization_minor, platform_commission_minor,
    payment_fee_minor, business_net_amount_minor, included_km,
    quote_snapshot, idempotency_key
  ) values (
    v_user_id, v_vehicle.business_id, v_vehicle.id, v_pricing.id,
    'awaitingPayment', p_reservation_type, 'reserved', v_start_at, p_end_at,
    v_pickup_starts_at,
    v_pickup_starts_at + make_interval(mins => v_pickup_minutes),
    v_pricing.currency_code, v_package, v_pricing.service_fee_minor,
    v_pricing.reservation_fee_minor, v_discount, v_tax, v_gross,
    v_pricing.deposit_amount_minor, v_commission, 0,
    greatest(v_package - v_discount - v_commission, 0),
    v_pricing.included_km,
    jsonb_build_object(
      'durationMinutes', v_duration_minutes,
      'includedKm', v_pricing.included_km,
      'extraKmAmountMinor', v_pricing.extra_km_amount_minor,
      'pricingId', v_pricing.id
    ),
    trim(p_idempotency_key)
  ) returning * into v_booking;

  insert into public.reservation_events (
    booking_id, actor_user_id, next_state, reason_code
  ) values (v_booking.id, v_user_id, 'reserved', 'booking_created');

  insert into public.notification_outbox (
    user_id, booking_id, category, scheduled_for, payload
  )
  select
    v_user_id, v_booking.id, reminder.category, reminder.scheduled_for,
    jsonb_build_object('bookingId', v_booking.id, 'vehicleId', v_vehicle.id)
  from (
    values
      ('reservation_24h', v_pickup_starts_at - interval '24 hours'),
      ('reservation_1h', v_pickup_starts_at - interval '1 hour'),
      ('reservation_15m', v_pickup_starts_at - interval '15 minutes'),
      ('pickup_started', v_pickup_starts_at),
      ('pickup_expiring', v_pickup_starts_at + make_interval(mins => greatest(v_pickup_minutes - 3, 1))),
      ('reservation_expired', v_pickup_starts_at + make_interval(mins => v_pickup_minutes))
  ) as reminder(category, scheduled_for)
  where reminder.scheduled_for > v_now
  on conflict do nothing;
  return v_booking;
exception
  when exclusion_violation then
    raise exception using errcode = 'P0001', message = 'vehicle_unavailable';
  when unique_violation then
    select booking.* into v_existing from public.bookings booking
    where booking.user_id = v_user_id
      and booking.idempotency_key = trim(p_idempotency_key);
    if found then return v_existing; end if;
    raise;
end;
$$;

create or replace function public.process_reservation_lifecycle(
  p_booking_id uuid,
  p_effective_at timestamptz default now()
)
returns public.bookings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_config jsonb;
  v_payment_ttl integer;
  v_previous public.reservation_state_v2;
  v_next public.reservation_state_v2;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception using errcode = '42501', message = 'service_role_required';
  end if;
  select booking.* into v_booking from public.bookings booking
  where booking.id = p_booking_id for update;
  if not found then raise exception using message = 'booking_not_found'; end if;
  select value into v_config from public.platform_configuration
  where key = 'rentalEngine';
  v_payment_ttl := coalesce((v_config ->> 'awaitingPaymentTtlMinutes')::integer, 10);
  v_previous := v_booking.reservation_state;
  v_next := v_previous;

  if v_booking.status = 'awaitingPayment'
    and p_effective_at >= v_booking.created_at + make_interval(mins => v_payment_ttl) then
    v_next := 'expired';
  elsif v_previous = 'reserved'
    and p_effective_at >= v_booking.pickup_window_starts_at
    and p_effective_at < v_booking.pickup_window_expires_at then
    v_next := 'pickup';
  elsif v_previous in ('reserved', 'pickup')
    and v_booking.pickup_started_at is null
    and p_effective_at >= v_booking.pickup_window_expires_at then
    v_next := case when v_booking.reservation_type = 'instant'
      then 'expired' else 'noShow' end;
  end if;

  if v_next is distinct from v_previous then
    update public.bookings set
      reservation_state = v_next,
      status = case when v_next in ('expired', 'noShow')
        then 'cancelled'::public.booking_status else status end,
      expired_at = case when v_next = 'expired' then p_effective_at else expired_at end,
      no_show_at = case when v_next = 'noShow' then p_effective_at else no_show_at end
    where id = v_booking.id returning * into v_booking;
    insert into public.reservation_events (
      booking_id, previous_state, next_state, reason_code
    ) values (
      v_booking.id, v_previous, v_next,
      case when v_next = 'pickup' then 'pickup_window_opened'
        when v_next = 'expired' then 'reservation_expired'
        else 'scheduled_no_show' end
    );
    if v_next in ('expired', 'noShow') then
      update public.vehicles set status = 'available'
      where id = v_booking.vehicle_id and status = 'reserved'
        and not exists (
          select 1 from public.rentals rental
          where rental.vehicle_id = v_booking.vehicle_id
            and rental.status in ('vehicleReady', 'active', 'returnPending')
        );
    end if;
  end if;
  return v_booking;
end;
$$;

create or replace function public.begin_pickup_v2(p_booking_id uuid)
returns public.rentals
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_now timestamptz := clock_timestamp();
  v_booking public.bookings;
  v_rental public.rentals;
  v_previous public.reservation_state_v2;
begin
  select booking.* into v_booking from public.bookings booking
  where booking.id = p_booking_id and booking.user_id = v_user_id for update;
  if not found then raise exception using message = 'booking_not_found'; end if;
  if v_booking.status <> 'confirmed'
    or v_booking.reservation_state not in ('reserved', 'pickup') then
    raise exception using message = 'invalid_booking_state';
  end if;
  if v_now < v_booking.pickup_window_starts_at
    or v_now >= v_booking.pickup_window_expires_at then
    raise exception using message = 'pickup_window_inactive';
  end if;
  if not exists (
    select 1 from public.payments payment
    where payment.booking_id = v_booking.id and payment.status = 'succeeded'
  ) then raise exception using message = 'payment_required'; end if;
  if not exists (
    select 1 from public.user_profiles profile
    where profile.user_id = v_user_id and profile.driver_status = 'verified'
  ) then raise exception using errcode = '42501', message = 'driver_verification_required'; end if;

  v_previous := v_booking.reservation_state;
  update public.bookings set
    reservation_state = 'pickup',
    pickup_started_at = coalesce(pickup_started_at, v_now)
  where id = v_booking.id;
  insert into public.reservation_events (
    booking_id, actor_user_id, previous_state, next_state, reason_code
  ) values (
    v_booking.id, v_user_id, v_previous, 'pickup', 'pickup_started_by_customer'
  );
  update public.vehicles set status = 'reserved'
  where id = v_booking.vehicle_id and status = 'available';

  insert into public.rentals (
    booking_id, user_id, business_id, vehicle_id, status, scheduled_end_at
  ) values (
    v_booking.id, v_booking.user_id, v_booking.business_id,
    v_booking.vehicle_id, 'vehicleReady', v_booking.end_at
  )
  on conflict (booking_id) do update set status = case
    when public.rentals.status in ('created', 'paymentPending', 'confirmed')
      then 'vehicleReady'::public.rental_status
    else public.rentals.status end
  returning * into v_rental;
  return v_rental;
end;
$$;

create or replace function public.start_rental_v2(p_rental_id uuid)
returns public.rentals
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_rental public.rentals;
begin
  select rental.* into v_rental
  from public.rentals rental
  join public.bookings booking on booking.id = rental.booking_id
  where rental.id = p_rental_id
    and rental.user_id = v_user_id
    and rental.status = 'vehicleReady'
    and booking.reservation_state = 'pickup'
    and booking.pickup_started_at is not null
  for update of rental;
  if not found then raise exception using message = 'invalid_rental_state'; end if;
  update public.rentals set
    status = 'active', started_at = coalesce(started_at, clock_timestamp())
  where id = v_rental.id returning * into v_rental;
  update public.bookings set status = 'active', reservation_state = 'active'
  where id = v_rental.booking_id;
  update public.vehicles set status = 'inUse' where id = v_rental.vehicle_id;
  insert into public.reservation_events (
    booking_id, actor_user_id, previous_state, next_state, reason_code
  ) values (v_rental.booking_id, v_user_id, 'pickup', 'active', 'rental_started');
  return v_rental;
end;
$$;

create or replace function public.extend_rental_v2(
  p_rental_id uuid,
  p_requested_end_at timestamptz
)
returns public.rentals
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_rental public.rentals;
  v_booking public.bookings;
  v_pricing public.vehicle_pricing;
  v_config jsonb;
  v_maximum_days integer;
  v_extra_minutes bigint;
  v_amount bigint;
  v_commission bigint;
begin
  select rental.* into v_rental from public.rentals rental
  where rental.id = p_rental_id and rental.user_id = v_user_id for update;
  if not found then raise exception using message = 'rental_not_found'; end if;
  if v_rental.status <> 'active' or p_requested_end_at <= v_rental.scheduled_end_at then
    raise exception using message = 'invalid_extension';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(v_rental.vehicle_id::text, 0));
  select booking.* into v_booking from public.bookings booking
  where booking.id = v_rental.booking_id for update;
  select value into v_config from public.platform_configuration
  where key = 'rentalEngine';
  v_maximum_days := coalesce((v_config ->> 'maximumRentalDays')::integer, 30);
  if p_requested_end_at > v_booking.start_at + make_interval(days => v_maximum_days) then
    raise exception using message = 'maximum_rental_duration';
  end if;
  if exists (
    select 1 from public.bookings next_booking
    where next_booking.vehicle_id = v_rental.vehicle_id
      and next_booking.id <> v_booking.id
      and next_booking.status in ('awaitingPayment', 'confirmed', 'active')
      and tstzrange(next_booking.start_at, next_booking.end_at, '[)')
        && tstzrange(v_rental.scheduled_end_at, p_requested_end_at, '[)')
  ) or exists (
    select 1 from public.vehicle_availability_blocks block
    where block.vehicle_id = v_rental.vehicle_id
      and tstzrange(block.start_at, block.end_at, '[)')
        && tstzrange(v_rental.scheduled_end_at, p_requested_end_at, '[)')
  ) then raise exception using message = 'extension_blocked_by_next_booking'; end if;
  select pricing.* into v_pricing from public.vehicle_pricing pricing
  where pricing.id = v_booking.pricing_id;
  v_extra_minutes := ceil(
    extract(epoch from (p_requested_end_at - v_rental.scheduled_end_at)) / 60.0
  )::bigint;
  v_amount := least(
    v_pricing.per_minute_amount_minor * v_extra_minutes,
    v_pricing.hourly_amount_minor * ceil(v_extra_minutes / 60.0)::bigint,
    v_pricing.three_hour_amount_minor * ceil(v_extra_minutes / 180.0)::bigint,
    v_pricing.six_hour_amount_minor * ceil(v_extra_minutes / 360.0)::bigint
  );
  v_commission := ceil(
    v_amount * v_pricing.platform_commission_basis_points / 10000.0
  );
  insert into public.rental_extensions (
    rental_id, requested_by, previous_end_at, requested_end_at,
    additional_amount_minor, status
  ) values (
    v_rental.id, v_user_id, v_rental.scheduled_end_at,
    p_requested_end_at, v_amount, 'approved'
  );
  update public.bookings set
    end_at = p_requested_end_at,
    package_amount_minor = package_amount_minor + v_amount,
    gross_amount_minor = gross_amount_minor + v_amount,
    platform_commission_minor = platform_commission_minor + v_commission,
    business_net_amount_minor = business_net_amount_minor + v_amount - v_commission
  where id = v_booking.id;
  update public.rentals set
    scheduled_end_at = p_requested_end_at,
    total_amount_minor = total_amount_minor + v_amount,
    last_extended_at = clock_timestamp()
  where id = v_rental.id returning * into v_rental;
  return v_rental;
exception when exclusion_violation then
  raise exception using message = 'extension_blocked_by_next_booking';
end;
$$;

create or replace function public.check_dropoff_zone(
  p_business_id uuid,
  p_latitude double precision,
  p_longitude double precision
)
returns table (
  allowed boolean,
  zone_id uuid,
  zone_name text,
  distance_meters double precision
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    point(p_longitude, p_latitude) <@ zone.boundary,
    zone.id,
    zone.name,
    case when point(p_longitude, p_latitude) <@ zone.boundary
      then 0::double precision
      else public.haversine_meters(
        p_latitude, p_longitude, zone.center_latitude, zone.center_longitude
      ) end
  from public.cargo_zones zone
  join public.cities city on city.id = zone.city_id
  where zone.active and city.active and zone.dropoff_allowed
    and (
      cardinality(zone.provider_restrictions) = 0
      or p_business_id = any(zone.provider_restrictions)
    )
  order by 1 desc, 4
  limit 1;
$$;

create or replace function public.request_return_v2(
  p_rental_id uuid,
  p_latitude double precision,
  p_longitude double precision
)
returns public.rentals
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_rental public.rentals;
  v_zone record;
begin
  select rental.* into v_rental from public.rentals rental
  where rental.id = p_rental_id and rental.user_id = v_user_id for update;
  if not found then raise exception using message = 'rental_not_found'; end if;
  if v_rental.status <> 'active' then
    raise exception using message = 'invalid_rental_state';
  end if;
  select * into v_zone from public.check_dropoff_zone(
    v_rental.business_id, p_latitude, p_longitude
  );
  if v_zone.zone_id is null or not v_zone.allowed then
    raise exception using
      message = 'dropoff_zone_required',
      detail = coalesce(v_zone.zone_name, 'no_active_zone');
  end if;
  update public.rentals set
    status = 'returnPending',
    dropoff_zone_id = v_zone.zone_id,
    return_location = jsonb_build_object(
      'latitude', p_latitude, 'longitude', p_longitude
    )
  where id = v_rental.id returning * into v_rental;
  update public.bookings set reservation_state = 'returnPending'
  where id = v_rental.booking_id;
  insert into public.reservation_events (
    booking_id, actor_user_id, previous_state, next_state, reason_code
  ) values (
    v_rental.booking_id, v_user_id, 'active', 'returnPending', 'valid_dropoff_zone'
  );
  return v_rental;
end;
$$;

create or replace function public.authorize_vehicle_access_v2(
  p_rental_id uuid,
  p_latitude double precision,
  p_longitude double precision,
  p_command text
)
returns public.rentals
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_rental public.rentals;
  v_booking public.bookings;
  v_vehicle public.vehicles;
  v_location public.vehicle_locations;
  v_config jsonb;
  v_max_distance double precision;
begin
  if p_command not in ('unlock', 'lock') then
    raise exception using message = 'invalid_vehicle_command';
  end if;
  select rental.* into v_rental from public.rentals rental
  where rental.id = p_rental_id and rental.user_id = v_user_id for update;
  if not found then raise exception using message = 'rental_not_found'; end if;
  if v_rental.status not in ('vehicleReady', 'active', 'returnPending') then
    raise exception using message = 'invalid_rental_state';
  end if;
  if not exists (
    select 1 from public.user_profiles profile
    where profile.user_id = v_user_id and profile.driver_status = 'verified'
  ) then raise exception using errcode = '42501', message = 'driver_verification_required'; end if;
  select booking.* into v_booking from public.bookings booking
  where booking.id = v_rental.booking_id;
  if v_booking.reservation_state not in ('pickup', 'active', 'returnPending')
    or not exists (
      select 1 from public.payments payment
      where payment.booking_id = v_booking.id and payment.status = 'succeeded'
    ) then raise exception using message = 'access_authorization_failed'; end if;
  if v_rental.status = 'vehicleReady'
    and (
      v_booking.pickup_started_at is null
      or clock_timestamp() > v_booking.pickup_window_expires_at
    ) then raise exception using message = 'pickup_window_inactive'; end if;
  select vehicle.* into v_vehicle from public.vehicles vehicle
  where vehicle.id = v_rental.vehicle_id;
  if not v_vehicle.keyless_available or v_vehicle.keyless_provider_id is null then
    raise exception using message = 'keyless_not_available';
  end if;
  select location.* into v_location from public.vehicle_locations location
  where location.vehicle_id = v_vehicle.id;
  if not found
    or v_location.recorded_at < clock_timestamp() - interval '5 minutes'
    or coalesce(v_location.speed_kph, 0) > 3 then
    raise exception using message = 'vehicle_not_safely_parked';
  end if;
  select value into v_config from public.platform_configuration
  where key = 'rentalEngine';
  v_max_distance := coalesce(
    (v_config ->> 'minimumKeylessProximityMeters')::double precision, 150
  );
  if public.haversine_meters(
    p_latitude, p_longitude, v_location.latitude, v_location.longitude
  ) > v_max_distance then
    raise exception using message = 'vehicle_proximity_required';
  end if;
  return v_rental;
end;
$$;

create or replace function public.enforce_availability_block()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_business_id uuid;
begin
  perform pg_advisory_xact_lock(hashtextextended(new.vehicle_id::text, 0));
  select vehicle.business_id into v_business_id from public.vehicles vehicle
  where vehicle.id = new.vehicle_id and vehicle.deleted_at is null;
  if not found or new.business_id <> v_business_id then
    raise exception using errcode = '42501', message = 'vehicle_business_mismatch';
  end if;
  if exists (
    select 1 from public.bookings booking
    where booking.vehicle_id = new.vehicle_id
      and booking.status in ('awaitingPayment', 'confirmed', 'active')
      and tstzrange(booking.start_at, booking.end_at, '[)')
        && tstzrange(new.start_at, new.end_at, '[)')
  ) then raise exception using message = 'availability_block_conflicts_booking'; end if;
  return new;
end;
$$;

create or replace function public.enforce_vehicle_defect_tenant()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_business_id uuid;
begin
  select vehicle.business_id into v_business_id
  from public.vehicles vehicle
  where vehicle.id = new.vehicle_id and vehicle.deleted_at is null;
  if not found or new.business_id <> v_business_id then
    raise exception using
      errcode = '42501',
      message = 'vehicle_business_mismatch';
  end if;
  return new;
end;
$$;

create trigger vehicle_availability_enforce
before insert or update on public.vehicle_availability_blocks
for each row execute function public.enforce_availability_block();
create trigger vehicle_defects_tenant
before insert or update on public.vehicle_defects
for each row execute function public.enforce_vehicle_defect_tenant();
create trigger cities_updated_at before update on public.cities
for each row execute function public.set_updated_at();
create trigger cargo_zones_updated_at before update on public.cargo_zones
for each row execute function public.set_updated_at();
create trigger vehicle_availability_updated_at
before update on public.vehicle_availability_blocks
for each row execute function public.set_updated_at();
create trigger vehicle_defects_updated_at before update on public.vehicle_defects
for each row execute function public.set_updated_at();
create trigger pricing_rules_updated_at before update on public.pricing_rules
for each row execute function public.set_updated_at();
create trigger reservation_events_immutable
before update or delete on public.reservation_events
for each row execute function public.reject_audit_mutation();
create trigger audit_vehicle_availability
after insert or update or delete on public.vehicle_availability_blocks
for each row execute function public.capture_audit_event();
create trigger audit_vehicle_defects
after insert or update or delete on public.vehicle_defects
for each row execute function public.capture_audit_event();
create trigger audit_cargo_zones
after insert or update or delete on public.cargo_zones
for each row execute function public.capture_audit_event();
create trigger audit_pricing_rules
after insert or update or delete on public.pricing_rules
for each row execute function public.capture_audit_event();

alter table public.cities enable row level security;
alter table public.cargo_zones enable row level security;
alter table public.vehicle_availability_blocks enable row level security;
alter table public.vehicle_defects enable row level security;
alter table public.vehicle_defect_images enable row level security;
alter table public.damage_report_images enable row level security;
alter table public.rental_extensions enable row level security;
alter table public.reservation_events enable row level security;
alter table public.notification_outbox enable row level security;
alter table public.pricing_rules enable row level security;

create policy cities_read on public.cities for select to authenticated
using (active or public.is_cargo_role());
create policy cities_admin_write on public.cities for all to authenticated
using (public.is_cargo_role(array['cargoAdmin'::public.app_role]))
with check (public.is_cargo_role(array['cargoAdmin'::public.app_role]));
create policy cargo_zones_read on public.cargo_zones for select to authenticated
using (active or public.is_cargo_role());
create policy cargo_zones_admin_write on public.cargo_zones for all to authenticated
using (public.is_cargo_role(array['cargoAdmin'::public.app_role]))
with check (public.is_cargo_role(array['cargoAdmin'::public.app_role]));
create policy availability_read on public.vehicle_availability_blocks
for select to authenticated using (
  exists (
    select 1 from public.vehicles vehicle where vehicle.id = vehicle_id
      and (
        (vehicle.published_at is not null and vehicle.deleted_at is null)
        or public.is_business_member(vehicle.business_id)
        or public.is_cargo_role()
      )
  )
);
create policy availability_business_write on public.vehicle_availability_blocks
for all to authenticated
using (
  public.is_business_member(
    business_id,
    array['businessOwner'::public.app_role, 'businessManager'::public.app_role]
  ) or public.is_cargo_role(array['cargoAdmin'::public.app_role])
)
with check (
  public.is_business_member(
    business_id,
    array['businessOwner'::public.app_role, 'businessManager'::public.app_role]
  ) or public.is_cargo_role(array['cargoAdmin'::public.app_role])
);
create policy vehicle_defects_read on public.vehicle_defects
for select to authenticated using (
  exists (
    select 1 from public.vehicles vehicle where vehicle.id = vehicle_id
      and (
        (vehicle.published_at is not null and vehicle.deleted_at is null)
        or public.is_business_member(vehicle.business_id)
        or public.is_cargo_role()
      )
  )
);
create policy vehicle_defects_business_write on public.vehicle_defects
for all to authenticated
using (
  public.is_business_member(
    business_id,
    array['businessOwner'::public.app_role, 'businessManager'::public.app_role]
  ) or public.is_cargo_role(array['cargoAdmin'::public.app_role])
)
with check (
  public.is_business_member(
    business_id,
    array['businessOwner'::public.app_role, 'businessManager'::public.app_role]
  ) or public.is_cargo_role(array['cargoAdmin'::public.app_role])
);
create policy vehicle_defect_images_read on public.vehicle_defect_images
for select to authenticated using (
  exists (
    select 1 from public.vehicle_defects defect
    where defect.id = defect_id
      and (
        public.is_business_member(defect.business_id)
        or public.is_cargo_role()
        or exists (
          select 1 from public.vehicles vehicle
          where vehicle.id = defect.vehicle_id
            and vehicle.published_at is not null and vehicle.deleted_at is null
        )
      )
  )
);
create policy vehicle_defect_images_write on public.vehicle_defect_images
for all to authenticated
using (
  exists (
    select 1 from public.vehicle_defects defect where defect.id = defect_id
      and (
        public.is_business_member(
          defect.business_id,
          array['businessOwner'::public.app_role, 'businessManager'::public.app_role]
        ) or public.is_cargo_role(array['cargoAdmin'::public.app_role])
      )
  )
)
with check (
  exists (
    select 1 from public.vehicle_defects defect where defect.id = defect_id
      and (
        public.is_business_member(
          defect.business_id,
          array['businessOwner'::public.app_role, 'businessManager'::public.app_role]
        ) or public.is_cargo_role(array['cargoAdmin'::public.app_role])
      )
  )
);
create policy damage_report_images_read on public.damage_report_images
for select to authenticated using (
  exists (
    select 1 from public.damage_reports report where report.id = damage_report_id
      and (
        report.reported_by = auth.uid()
        or public.is_cargo_role()
        or exists (
          select 1 from public.vehicles vehicle where vehicle.id = report.vehicle_id
            and public.is_business_member(vehicle.business_id)
        )
      )
  )
);
create policy rental_extensions_read on public.rental_extensions
for select to authenticated using (
  exists (
    select 1 from public.rentals rental where rental.id = rental_id
      and (
        rental.user_id = auth.uid()
        or public.is_business_member(rental.business_id)
        or public.is_cargo_role()
      )
  )
);
create policy reservation_events_read on public.reservation_events
for select to authenticated using (public.can_access_booking(booking_id));
create policy pricing_rules_read on public.pricing_rules
for select to authenticated using (
  public.is_cargo_role()
  or (business_id is not null and public.is_business_member(business_id))
);
create policy pricing_rules_admin_write on public.pricing_rules
for all to authenticated
using (public.is_cargo_role(array['cargoAdmin'::public.app_role]))
with check (public.is_cargo_role(array['cargoAdmin'::public.app_role]));

grant select on public.cities, public.cargo_zones,
  public.vehicle_availability_blocks, public.vehicle_defects,
  public.vehicle_defect_images, public.damage_report_images,
  public.rental_extensions, public.reservation_events, public.pricing_rules
to authenticated;
grant insert, update, delete on public.vehicle_availability_blocks,
  public.vehicle_defects, public.vehicle_defect_images
to authenticated;
grant insert, update, delete on public.cities, public.cargo_zones,
  public.pricing_rules to authenticated;
revoke all on public.notification_outbox from anon, authenticated;
revoke insert, update, delete, truncate on public.reservation_events
from anon, authenticated, service_role;

revoke all on function public.create_booking_v2_atomic(
  uuid, public.reservation_type, timestamptz, timestamptz, text
) from public;
revoke all on function public.process_reservation_lifecycle(uuid, timestamptz)
from public;
revoke all on function public.begin_pickup_v2(uuid) from public;
revoke all on function public.start_rental_v2(uuid) from public;
revoke all on function public.extend_rental_v2(uuid, timestamptz) from public;
revoke all on function public.check_dropoff_zone(
  uuid, double precision, double precision
) from public;
revoke all on function public.request_return_v2(
  uuid, double precision, double precision
) from public;
revoke all on function public.authorize_vehicle_access_v2(
  uuid, double precision, double precision, text
) from public;
revoke all on function public.fill_vehicle_pricing_v2() from public;
revoke all on function public.enforce_availability_block() from public;
revoke all on function public.enforce_vehicle_defect_tenant() from public;

grant execute on function public.create_booking_v2_atomic(
  uuid, public.reservation_type, timestamptz, timestamptz, text
) to authenticated;
grant execute on function public.process_reservation_lifecycle(uuid, timestamptz)
to service_role;
grant execute on function public.begin_pickup_v2(uuid) to authenticated;
grant execute on function public.start_rental_v2(uuid) to authenticated;
grant execute on function public.extend_rental_v2(uuid, timestamptz)
to authenticated;
grant execute on function public.check_dropoff_zone(
  uuid, double precision, double precision
) to authenticated;
grant execute on function public.request_return_v2(
  uuid, double precision, double precision
) to authenticated;
grant execute on function public.authorize_vehicle_access_v2(
  uuid, double precision, double precision, text
) to authenticated;

commit;
