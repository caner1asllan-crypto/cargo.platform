-- CarGo Production V1 core schema.
-- Supabase Auth owns credentials in auth.users. Public user data lives in
-- user_profiles so password hashes and provider identities are never copied.

begin;

create extension if not exists pgcrypto;
create extension if not exists btree_gist;

create type public.app_role as enum (
  'customer',
  'businessOwner',
  'businessManager',
  'businessStaff',
  'cargoAdmin',
  'cargoSupport',
  'cargoFinance'
);
create type public.driver_status as enum (
  'registered',
  'verificationRequired',
  'underReview',
  'verified',
  'restricted'
);
create type public.business_status as enum (
  'pending',
  'approved',
  'suspended',
  'rejected'
);
create type public.vehicle_status as enum (
  'available',
  'reserved',
  'inUse',
  'maintenance',
  'offline',
  'disabled'
);
create type public.verification_type as enum (
  'phone',
  'identity',
  'driverLicense',
  'paymentMethod',
  'address',
  'additionalRiskCheck',
  'employment'
);
create type public.verification_status as enum (
  'pending',
  'underReview',
  'verified',
  'notRequired',
  'rejected'
);
create type public.booking_status as enum (
  'draft',
  'awaitingPayment',
  'confirmed',
  'active',
  'completed',
  'cancelled'
);
create type public.rental_status as enum (
  'created',
  'paymentPending',
  'confirmed',
  'vehicleReady',
  'active',
  'returnPending',
  'completed',
  'cancelled',
  'disputed'
);
create type public.payment_status as enum (
  'pending',
  'processing',
  'succeeded',
  'failed',
  'refunded'
);
create type public.vehicle_image_kind as enum (
  'front',
  'rear',
  'right',
  'left',
  'frontInterior',
  'rearInterior',
  'dashboard',
  'trunk',
  'damage'
);
create type public.inspection_kind as enum ('pickup', 'return');
create type public.ticket_status as enum ('open', 'inProgress', 'resolved', 'closed');

create table public.user_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(full_name) between 2 and 120),
  phone_masked text,
  email_masked text,
  avatar_object_path text,
  driver_status public.driver_status not null default 'registered',
  verification_progress smallint not null default 0
    check (verification_progress between 0 and 100),
  trust_level text not null default 'standard'
    check (trust_level in ('standard', 'trusted', 'premium')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  device_name text,
  refresh_token_family_hash text not null,
  last_seen_at timestamptz not null default now(),
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);
create index user_sessions_user_idx on public.user_sessions(user_id, revoked_at);

create table public.driver_verifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  type public.verification_type not null,
  status public.verification_status not null default 'pending',
  verification_provider text,
  verification_reference text,
  verified_at timestamptz,
  expires_at timestamptz,
  reviewed_by uuid references auth.users(id) on delete set null,
  rejection_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, type)
);
create index driver_verifications_review_idx
  on public.driver_verifications(status, type, created_at);

create table public.businesses (
  id uuid primary key default gen_random_uuid(),
  legal_name text not null check (char_length(legal_name) between 2 and 180),
  display_name text not null check (char_length(display_name) between 2 and 120),
  authorized_contact_name text not null,
  contact_phone_masked text,
  contact_email_masked text,
  tax_number_ciphertext bytea,
  tax_number_last_four text check (tax_number_last_four ~ '^[0-9]{4}$'),
  tax_office text,
  address_text text,
  iban_provider_reference text,
  status public.business_status not null default 'pending',
  approved_at timestamptz,
  approved_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index businesses_status_idx on public.businesses(status, created_at);

create table public.business_documents (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  document_type text not null,
  object_path text not null,
  mime_type text not null check (
    mime_type in ('application/pdf', 'image/jpeg', 'image/png', 'image/webp')
  ),
  size_bytes bigint not null check (size_bytes between 1 and 10485760),
  checksum_sha256 text not null,
  review_status public.verification_status not null default 'pending',
  created_at timestamptz not null default now()
);
create index business_documents_business_idx
  on public.business_documents(business_id, review_status);

create table public.business_members (
  business_id uuid not null references public.businesses(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.app_role not null check (
    role in ('businessOwner', 'businessManager', 'businessStaff')
  ),
  invited_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (business_id, user_id)
);
create index business_members_user_idx on public.business_members(user_id, business_id);

create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete restrict,
  brand text not null,
  model text not null,
  trim text not null,
  model_year smallint not null check (model_year between 2000 and 2100),
  plate text not null,
  color text not null,
  vin_ciphertext bytea,
  transmission text not null check (transmission in ('automatic', 'manual')),
  fuel_type text not null check (
    fuel_type in ('gasoline', 'diesel', 'hybrid', 'electric')
  ),
  segment text not null check (segment in ('economy', 'comfort', 'suv')),
  mileage integer not null default 0 check (mileage >= 0),
  fuel_level smallint check (fuel_level between 0 and 100),
  status public.vehicle_status not null default 'offline',
  gps_provider_id text,
  keyless_available boolean not null default false,
  keyless_provider_id text,
  published_at timestamptz,
  deleted_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (business_id, plate)
);
create index vehicles_marketplace_idx
  on public.vehicles(status, published_at)
  where deleted_at is null;
create index vehicles_business_idx
  on public.vehicles(business_id, status)
  where deleted_at is null;

create table public.vehicle_images (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  kind public.vehicle_image_kind not null,
  object_path text not null,
  mime_type text not null check (
    mime_type in ('image/jpeg', 'image/png', 'image/webp')
  ),
  size_bytes bigint not null check (size_bytes between 1 and 10485760),
  checksum_sha256 text not null,
  sort_order smallint not null default 0,
  is_current boolean not null default true,
  captured_at timestamptz,
  created_at timestamptz not null default now()
);
create index vehicle_images_gallery_idx
  on public.vehicle_images(vehicle_id, kind, sort_order)
  where is_current;

create table public.vehicle_locations (
  vehicle_id uuid primary key references public.vehicles(id) on delete cascade,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  heading smallint check (heading between 0 and 359),
  speed_kph numeric(6, 2) check (speed_kph >= 0),
  provider_reference text,
  recorded_at timestamptz not null,
  received_at timestamptz not null default now()
);
create index vehicle_locations_recorded_idx on public.vehicle_locations(recorded_at);

create table public.vehicle_pricing (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  currency_code char(3) not null default 'TRY',
  hourly_amount_minor bigint not null check (hourly_amount_minor > 0),
  three_hour_amount_minor bigint not null check (three_hour_amount_minor > 0),
  six_hour_amount_minor bigint not null check (six_hour_amount_minor > 0),
  daily_amount_minor bigint not null check (daily_amount_minor > 0),
  active_from timestamptz not null default now(),
  active_until timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  check (active_until is null or active_until > active_from)
);
create index vehicle_pricing_active_idx
  on public.vehicle_pricing(vehicle_id, active_from desc);

create table public.platform_configuration (
  key text primary key,
  value jsonb not null,
  is_public boolean not null default false,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
insert into public.platform_configuration(key, value, is_public)
values ('commission', '{"basisPoints": 1500}'::jsonb, false);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  business_id uuid not null references public.businesses(id) on delete restrict,
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  pricing_id uuid not null references public.vehicle_pricing(id) on delete restrict,
  status public.booking_status not null default 'awaitingPayment',
  start_at timestamptz not null,
  end_at timestamptz not null,
  currency_code char(3) not null default 'TRY',
  package_amount_minor bigint not null check (package_amount_minor >= 0),
  service_fee_minor bigint not null check (service_fee_minor >= 0),
  tax_amount_minor bigint not null check (tax_amount_minor >= 0),
  gross_amount_minor bigint not null check (gross_amount_minor >= 0),
  platform_commission_minor bigint not null check (platform_commission_minor >= 0),
  payment_fee_minor bigint not null default 0 check (payment_fee_minor >= 0),
  business_net_amount_minor bigint not null check (business_net_amount_minor >= 0),
  idempotency_key text not null,
  cancelled_at timestamptz,
  cancellation_reason_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_at > start_at),
  check (
    gross_amount_minor =
      package_amount_minor + service_fee_minor + tax_amount_minor
  ),
  unique (user_id, idempotency_key)
);
create index bookings_user_idx on public.bookings(user_id, created_at desc);
create index bookings_business_idx on public.bookings(business_id, created_at desc);
create index bookings_vehicle_idx on public.bookings(vehicle_id, start_at, end_at);

alter table public.bookings
  add constraint bookings_no_vehicle_overlap
  exclude using gist (
    vehicle_id with =,
    tstzrange(start_at, end_at, '[)') with &&
  )
  where (status in ('awaitingPayment', 'confirmed', 'active'));

create table public.rentals (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete restrict,
  business_id uuid not null references public.businesses(id) on delete restrict,
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  status public.rental_status not null default 'created',
  pickup_location jsonb,
  return_location jsonb,
  started_at timestamptz,
  scheduled_end_at timestamptz not null,
  completed_at timestamptz,
  start_mileage integer check (start_mileage >= 0),
  end_mileage integer check (end_mileage >= 0),
  total_distance_km numeric(10, 2) check (total_distance_km >= 0),
  total_amount_minor bigint not null default 0 check (total_amount_minor >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index rentals_user_idx on public.rentals(user_id, created_at desc);
create index rentals_business_idx on public.rentals(business_id, created_at desc);
create index rentals_active_vehicle_idx
  on public.rentals(vehicle_id, status)
  where status in ('vehicleReady', 'active', 'returnPending');

create table public.vehicle_inspections (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid not null references public.rentals(id) on delete restrict,
  kind public.inspection_kind not null,
  parked_in_allowed_area boolean,
  belongings_removed boolean,
  key_left_inside boolean,
  windows_closed boolean,
  fuel_level smallint check (fuel_level between 0 and 100),
  notes text,
  submitted_by uuid not null references auth.users(id) on delete restrict,
  submitted_at timestamptz not null default now(),
  unique (rental_id, kind)
);

create table public.inspection_images (
  id uuid primary key default gen_random_uuid(),
  inspection_id uuid not null references public.vehicle_inspections(id) on delete cascade,
  kind public.vehicle_image_kind not null,
  object_path text not null,
  mime_type text not null check (
    mime_type in ('image/jpeg', 'image/png', 'image/webp')
  ),
  size_bytes bigint not null check (size_bytes between 1 and 10485760),
  checksum_sha256 text not null,
  created_at timestamptz not null default now()
);

create table public.damage_reports (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid not null references public.rentals(id) on delete restrict,
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  reported_by uuid not null references auth.users(id) on delete restrict,
  description text not null check (char_length(description) between 3 and 2000),
  status text not null default 'reported'
    check (status in ('reported', 'underReview', 'accepted', 'rejected', 'resolved')),
  resolved_by uuid references auth.users(id) on delete set null,
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);
create index damage_reports_business_idx on public.damage_reports(vehicle_id, status);

create table public.payment_methods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  provider text not null,
  provider_method_reference text not null,
  brand text,
  last_four char(4),
  is_default boolean not null default false,
  expires_month smallint check (expires_month between 1 and 12),
  expires_year smallint,
  created_at timestamptz not null default now(),
  unique (provider, provider_method_reference)
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete restrict,
  provider text not null,
  provider_reference text,
  payment_method_id uuid references public.payment_methods(id) on delete set null,
  idempotency_key text not null,
  status public.payment_status not null default 'pending',
  amount_minor bigint not null check (amount_minor > 0),
  currency_code char(3) not null default 'TRY',
  failure_code text,
  succeeded_at timestamptz,
  refunded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, idempotency_key),
  unique (provider, provider_reference)
);
create unique index payments_one_success_per_booking_idx
  on public.payments(booking_id)
  where status = 'succeeded';
create index payments_booking_idx on public.payments(booking_id, created_at desc);

create table public.payment_events (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid references public.payments(id) on delete set null,
  provider text not null,
  provider_event_id text not null,
  event_type text not null,
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  payload_digest text not null,
  unique (provider, provider_event_id)
);

create table public.invoices (
  id uuid primary key default gen_random_uuid(),
  rental_id uuid not null unique references public.rentals(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete restrict,
  business_id uuid not null references public.businesses(id) on delete restrict,
  invoice_number text not null unique,
  object_path text not null,
  gross_amount_minor bigint not null,
  currency_code char(3) not null default 'TRY',
  issued_at timestamptz not null,
  created_at timestamptz not null default now()
);

create table public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, vehicle_id)
);

create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  business_id uuid references public.businesses(id) on delete set null,
  rental_id uuid references public.rentals(id) on delete set null,
  subject text not null check (char_length(subject) between 3 and 180),
  description text not null check (char_length(description) between 3 and 5000),
  status public.ticket_status not null default 'open',
  assigned_to uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index support_tickets_queue_idx on public.support_tickets(status, created_at);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  category text not null,
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_user_idx on public.notifications(user_id, created_at desc);

create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_user_id uuid references auth.users(id) on delete set null,
  actor_role public.app_role,
  business_id uuid references public.businesses(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text not null,
  correlation_id uuid not null default gen_random_uuid(),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index audit_logs_entity_idx
  on public.audit_logs(entity_type, entity_id, created_at desc);
create index audit_logs_actor_idx
  on public.audit_logs(actor_user_id, created_at desc);
create index audit_logs_business_idx
  on public.audit_logs(business_id, created_at desc);

create table public.api_idempotency_keys (
  user_id uuid not null references auth.users(id) on delete cascade,
  operation text not null,
  idempotency_key text not null,
  response_code integer,
  response_body jsonb,
  locked_until timestamptz,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours'),
  primary key (user_id, operation, idempotency_key)
);
create index api_idempotency_expiry_idx on public.api_idempotency_keys(expires_at);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger user_profiles_updated_at
before update on public.user_profiles
for each row execute function public.set_updated_at();
create trigger driver_verifications_updated_at
before update on public.driver_verifications
for each row execute function public.set_updated_at();
create trigger businesses_updated_at
before update on public.businesses
for each row execute function public.set_updated_at();
create trigger vehicles_updated_at
before update on public.vehicles
for each row execute function public.set_updated_at();
create trigger bookings_updated_at
before update on public.bookings
for each row execute function public.set_updated_at();
create trigger rentals_updated_at
before update on public.rentals
for each row execute function public.set_updated_at();
create trigger payments_updated_at
before update on public.payments
for each row execute function public.set_updated_at();
create trigger support_tickets_updated_at
before update on public.support_tickets
for each row execute function public.set_updated_at();

commit;
