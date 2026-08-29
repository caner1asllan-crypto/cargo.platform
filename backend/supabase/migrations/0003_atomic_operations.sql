-- Atomic marketplace operations and controlled state transitions.

begin;

insert into public.platform_configuration(key, value, is_public)
values (
  'pricingFees',
  '{"serviceFeeBasisPoints": 500, "taxBasisPoints": 2000}'::jsonb,
  false
)
on conflict (key) do nothing;

create unique index rentals_one_live_vehicle_idx
  on public.rentals(vehicle_id)
  where status in (
    'created',
    'paymentPending',
    'confirmed',
    'vehicleReady',
    'active',
    'returnPending'
  );

create or replace function public.create_booking_atomic(
  p_vehicle_id uuid,
  p_package text,
  p_start_at timestamptz,
  p_idempotency_key text
)
returns public.bookings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_existing public.bookings;
  v_vehicle public.vehicles;
  v_pricing public.vehicle_pricing;
  v_duration interval;
  v_package_amount bigint;
  v_service_bp integer;
  v_tax_bp integer;
  v_commission_bp integer;
  v_service_fee bigint;
  v_tax bigint;
  v_gross bigint;
  v_commission bigint;
  v_booking public.bookings;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'unauthenticated';
  end if;
  if char_length(trim(p_idempotency_key)) < 16
    or char_length(trim(p_idempotency_key)) > 128 then
    raise exception using errcode = '22023', message = 'invalid_idempotency_key';
  end if;
  if p_start_at < now() - interval '5 minutes' then
    raise exception using errcode = '22023', message = 'invalid_start_time';
  end if;

  select booking.* into v_existing
  from public.bookings booking
  where booking.user_id = v_user_id
    and booking.idempotency_key = trim(p_idempotency_key);
  if found then
    return v_existing;
  end if;

  if not exists (
    select 1
    from public.user_profiles profile
    where profile.user_id = v_user_id
      and profile.driver_status = 'verified'
  ) then
    raise exception using errcode = '42501', message = 'driver_verification_required';
  end if;

  v_duration := case p_package
    when 'oneHour' then interval '1 hour'
    when 'threeHours' then interval '3 hours'
    when 'sixHours' then interval '6 hours'
    when 'twentyFourHours' then interval '24 hours'
    else null
  end;
  if v_duration is null then
    raise exception using errcode = '22023', message = 'invalid_pricing_package';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(p_vehicle_id::text, 0));

  select vehicle.* into v_vehicle
  from public.vehicles vehicle
  join public.businesses business on business.id = vehicle.business_id
  where vehicle.id = p_vehicle_id
    and vehicle.deleted_at is null
    and vehicle.published_at is not null
    and vehicle.status = 'available'
    and business.status = 'approved'
  for update of vehicle;
  if not found then
    raise exception using errcode = 'P0001', message = 'vehicle_unavailable';
  end if;

  select pricing.* into v_pricing
  from public.vehicle_pricing pricing
  where pricing.vehicle_id = p_vehicle_id
    and pricing.active_from <= p_start_at
    and (pricing.active_until is null or pricing.active_until > p_start_at)
  order by pricing.active_from desc
  limit 1;
  if not found then
    raise exception using errcode = 'P0001', message = 'pricing_unavailable';
  end if;

  v_package_amount := case p_package
    when 'oneHour' then v_pricing.hourly_amount_minor
    when 'threeHours' then v_pricing.three_hour_amount_minor
    when 'sixHours' then v_pricing.six_hour_amount_minor
    when 'twentyFourHours' then v_pricing.daily_amount_minor
  end;

  select
    coalesce((value ->> 'serviceFeeBasisPoints')::integer, 0),
    coalesce((value ->> 'taxBasisPoints')::integer, 0)
  into v_service_bp, v_tax_bp
  from public.platform_configuration
  where key = 'pricingFees';

  select coalesce((value ->> 'basisPoints')::integer, 0)
  into v_commission_bp
  from public.platform_configuration
  where key = 'commission';

  v_service_fee := ceil(v_package_amount * v_service_bp / 10000.0);
  v_tax := ceil((v_package_amount + v_service_fee) * v_tax_bp / 10000.0);
  v_gross := v_package_amount + v_service_fee + v_tax;
  v_commission := ceil(v_package_amount * v_commission_bp / 10000.0);

  insert into public.bookings (
    user_id,
    business_id,
    vehicle_id,
    pricing_id,
    status,
    start_at,
    end_at,
    currency_code,
    package_amount_minor,
    service_fee_minor,
    tax_amount_minor,
    gross_amount_minor,
    platform_commission_minor,
    payment_fee_minor,
    business_net_amount_minor,
    idempotency_key
  ) values (
    v_user_id,
    v_vehicle.business_id,
    v_vehicle.id,
    v_pricing.id,
    'awaitingPayment',
    p_start_at,
    p_start_at + v_duration,
    v_pricing.currency_code,
    v_package_amount,
    v_service_fee,
    v_tax,
    v_gross,
    v_commission,
    0,
    greatest(v_package_amount - v_commission, 0),
    trim(p_idempotency_key)
  )
  returning * into v_booking;

  return v_booking;
exception
  when exclusion_violation then
    raise exception using errcode = 'P0001', message = 'vehicle_unavailable';
  when unique_violation then
    select booking.* into v_existing
    from public.bookings booking
    where booking.user_id = v_user_id
      and booking.idempotency_key = trim(p_idempotency_key);
    if found then return v_existing; end if;
    raise;
end;
$$;

create or replace function public.create_payment_attempt(
  p_booking_id uuid,
  p_payment_method_id uuid,
  p_provider text,
  p_idempotency_key text
)
returns public.payments
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_booking public.bookings;
  v_existing public.payments;
  v_payment public.payments;
begin
  if v_user_id is null then
    raise exception using errcode = '28000', message = 'unauthenticated';
  end if;
  if char_length(trim(p_idempotency_key)) < 16
    or char_length(trim(p_idempotency_key)) > 128 then
    raise exception using errcode = '22023', message = 'invalid_idempotency_key';
  end if;
  if nullif(trim(p_provider), '') is null then
    raise exception using errcode = '22023', message = 'payment_provider_required';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(p_booking_id::text, 1));

  select payment.* into v_existing
  from public.payments payment
  where payment.user_id = v_user_id
    and payment.idempotency_key = trim(p_idempotency_key);
  if found then return v_existing; end if;

  select payment.* into v_existing
  from public.payments payment
  where payment.booking_id = p_booking_id
    and payment.status = 'succeeded';
  if found then return v_existing; end if;

  select booking.* into v_booking
  from public.bookings booking
  where booking.id = p_booking_id
    and booking.user_id = v_user_id
  for update;
  if not found then
    raise exception using errcode = 'P0001', message = 'booking_not_found';
  end if;
  if v_booking.status <> 'awaitingPayment' then
    raise exception using errcode = 'P0001', message = 'invalid_booking_state';
  end if;
  if p_payment_method_id is not null and not exists (
    select 1
    from public.payment_methods method
    where method.id = p_payment_method_id
      and method.user_id = v_user_id
  ) then
    raise exception using errcode = 'P0001', message = 'payment_method_not_found';
  end if;

  insert into public.payments (
    booking_id,
    user_id,
    provider,
    payment_method_id,
    idempotency_key,
    status,
    amount_minor,
    currency_code
  ) values (
    v_booking.id,
    v_user_id,
    trim(p_provider),
    p_payment_method_id,
    trim(p_idempotency_key),
    'pending',
    v_booking.gross_amount_minor,
    v_booking.currency_code
  )
  returning * into v_payment;

  return v_payment;
exception
  when unique_violation then
    select payment.* into v_existing
    from public.payments payment
    where payment.user_id = v_user_id
      and payment.idempotency_key = trim(p_idempotency_key);
    if found then return v_existing; end if;
    raise;
end;
$$;

create or replace function public.apply_payment_event(
  p_provider text,
  p_provider_event_id text,
  p_provider_reference text,
  p_new_status public.payment_status,
  p_payload_digest text,
  p_failure_code text default null
)
returns public.payments
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_payment public.payments;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception using errcode = '42501', message = 'service_role_required';
  end if;
  if nullif(trim(p_provider_event_id), '') is null
    or nullif(trim(p_payload_digest), '') is null then
    raise exception using errcode = '22023', message = 'invalid_provider_event';
  end if;

  insert into public.payment_events (
    provider,
    provider_event_id,
    event_type,
    payload_digest
  ) values (
    trim(p_provider),
    trim(p_provider_event_id),
    p_new_status::text,
    trim(p_payload_digest)
  )
  on conflict (provider, provider_event_id) do nothing;

  if not found then
    select payment.* into v_payment
    from public.payments payment
    join public.payment_events event on event.payment_id = payment.id
    where event.provider = trim(p_provider)
      and event.provider_event_id = trim(p_provider_event_id);
    return v_payment;
  end if;

  select payment.* into v_payment
  from public.payments payment
  where payment.provider = trim(p_provider)
    and payment.provider_reference = trim(p_provider_reference)
  for update;
  if not found then
    raise exception using errcode = 'P0001', message = 'payment_not_found';
  end if;

  if v_payment.status in ('succeeded', 'refunded')
    and p_new_status <> v_payment.status then
    raise exception using errcode = 'P0001', message = 'invalid_payment_transition';
  end if;
  if p_new_status not in ('processing', 'succeeded', 'failed', 'refunded') then
    raise exception using errcode = '22023', message = 'invalid_payment_status';
  end if;

  update public.payments
  set
    status = p_new_status,
    failure_code = case when p_new_status = 'failed' then p_failure_code else null end,
    succeeded_at = case
      when p_new_status = 'succeeded' then coalesce(succeeded_at, now())
      else succeeded_at
    end,
    refunded_at = case
      when p_new_status = 'refunded' then coalesce(refunded_at, now())
      else refunded_at
    end
  where id = v_payment.id
  returning * into v_payment;

  update public.payment_events
  set payment_id = v_payment.id, processed_at = now()
  where provider = trim(p_provider)
    and provider_event_id = trim(p_provider_event_id);

  if p_new_status = 'succeeded' then
    update public.bookings
    set status = 'confirmed'
    where id = v_payment.booking_id
      and status = 'awaitingPayment';
  end if;

  return v_payment;
end;
$$;

create or replace function public.transition_rental(
  p_rental_id uuid,
  p_target public.rental_status
)
returns public.rentals
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rental public.rentals;
  v_is_service boolean := coalesce(auth.role(), '') = 'service_role';
  v_allowed boolean := false;
begin
  select rental.* into v_rental
  from public.rentals rental
  where rental.id = p_rental_id
  for update;
  if not found then
    raise exception using errcode = 'P0001', message = 'rental_not_found';
  end if;

  if not v_is_service
    and v_rental.user_id <> auth.uid()
    and not public.is_business_member(v_rental.business_id)
    and not public.is_cargo_role(array[
      'cargoAdmin'::public.app_role,
      'cargoSupport'::public.app_role
    ]) then
    raise exception using errcode = '42501', message = 'forbidden';
  end if;

  v_allowed := case v_rental.status
    when 'created' then p_target in ('paymentPending', 'cancelled')
    when 'paymentPending' then p_target in ('confirmed', 'cancelled')
    when 'confirmed' then p_target in ('vehicleReady', 'cancelled')
    when 'vehicleReady' then p_target in ('active', 'cancelled')
    when 'active' then p_target in ('returnPending', 'disputed')
    when 'returnPending' then p_target in ('completed', 'disputed')
    when 'disputed' then p_target in ('completed', 'cancelled')
    else false
  end;
  if not v_allowed then
    raise exception using errcode = 'P0001', message = 'invalid_rental_transition';
  end if;

  if not v_is_service and v_rental.user_id = auth.uid() then
    if not (
      (v_rental.status = 'vehicleReady' and p_target = 'active')
      or (v_rental.status = 'active' and p_target in ('returnPending', 'disputed'))
    ) then
      raise exception using errcode = '42501', message = 'transition_requires_operator';
    end if;
  end if;

  if p_target = 'completed' and not exists (
    select 1 from public.vehicle_inspections inspection
    where inspection.rental_id = v_rental.id
      and inspection.kind = 'return'
  ) then
    raise exception using errcode = 'P0001', message = 'return_inspection_required';
  end if;

  update public.rentals
  set
    status = p_target,
    started_at = case
      when p_target = 'active' then coalesce(started_at, now())
      else started_at
    end,
    completed_at = case
      when p_target = 'completed' then coalesce(completed_at, now())
      else completed_at
    end
  where id = v_rental.id
  returning * into v_rental;

  if p_target = 'active' then
    update public.bookings set status = 'active'
    where id = v_rental.booking_id and status = 'confirmed';
    update public.vehicles set status = 'inUse' where id = v_rental.vehicle_id;
  elsif p_target in ('completed', 'cancelled') then
    update public.bookings
    set status = case
      when p_target = 'completed' then 'completed'::public.booking_status
      else 'cancelled'::public.booking_status
    end
    where id = v_rental.booking_id;
    update public.vehicles set status = 'available'
    where id = v_rental.vehicle_id and deleted_at is null;
  end if;

  return v_rental;
end;
$$;

create or replace function public.enforce_vehicle_publish_readiness()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_required_count integer;
begin
  if new.published_at is not null
    and new.status not in ('offline', 'disabled') then
    if not exists (
      select 1 from public.businesses business
      where business.id = new.business_id
        and business.status = 'approved'
    ) then
      raise exception using errcode = 'P0001', message = 'business_not_approved';
    end if;

    select count(distinct image.kind) into v_required_count
    from public.vehicle_images image
    where image.vehicle_id = new.id
      and image.is_current
      and image.kind in (
        'front',
        'rear',
        'right',
        'left',
        'frontInterior',
        'rearInterior'
      );
    if v_required_count <> 6 then
      raise exception using errcode = 'P0001', message = 'vehicle_gallery_incomplete';
    end if;
  end if;

  if exists (
    select 1 from public.rentals rental
    where rental.vehicle_id = new.id
      and rental.status in (
        'created',
        'paymentPending',
        'confirmed',
        'vehicleReady',
        'active',
        'returnPending'
      )
  ) and (
    new.deleted_at is distinct from old.deleted_at
    or new.published_at is distinct from old.published_at
    or (
      new.status is distinct from old.status
      and new.status <> 'inUse'
    )
  ) then
    raise exception using errcode = 'P0001', message = 'vehicle_has_active_rental';
  end if;

  if new.status = 'inUse'
    and new.status is distinct from old.status
    and not exists (
      select 1 from public.rentals rental
      where rental.vehicle_id = new.id
        and rental.status = 'active'
    ) then
    raise exception using errcode = 'P0001', message = 'active_rental_required';
  end if;

  return new;
end;
$$;

create trigger vehicles_publish_readiness
before update on public.vehicles
for each row execute function public.enforce_vehicle_publish_readiness();

revoke all on function public.create_booking_atomic(uuid, text, timestamptz, text)
  from public;
revoke all on function public.create_payment_attempt(uuid, uuid, text, text)
  from public;
revoke all on function public.apply_payment_event(
  text, text, text, public.payment_status, text, text
) from public;
revoke all on function public.transition_rental(uuid, public.rental_status)
  from public;
grant execute on function public.create_booking_atomic(uuid, text, timestamptz, text)
  to authenticated;
grant execute on function public.create_payment_attempt(uuid, uuid, text, text)
  to authenticated;
grant execute on function public.transition_rental(uuid, public.rental_status)
  to authenticated;
grant execute on function public.apply_payment_event(
  text, text, text, public.payment_status, text, text
) to service_role;

commit;
