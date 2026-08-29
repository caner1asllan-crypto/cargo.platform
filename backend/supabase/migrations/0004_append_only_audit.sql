-- Privacy-minimized, append-only audit records.

begin;

create or replace function public.capture_audit_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old jsonb := case when tg_op = 'INSERT' then '{}'::jsonb else to_jsonb(old) end;
  v_new jsonb := case when tg_op = 'DELETE' then '{}'::jsonb else to_jsonb(new) end;
  v_entity_id text := coalesce(v_new ->> 'id', v_old ->> 'id');
  v_business_id uuid;
  v_action text;
  v_metadata jsonb;
begin
  v_business_id := case tg_table_name
    when 'businesses' then coalesce(v_new ->> 'id', v_old ->> 'id')::uuid
    when 'vehicles' then coalesce(v_new ->> 'business_id', v_old ->> 'business_id')::uuid
    when 'vehicle_pricing' then (
      select vehicle.business_id
      from public.vehicles vehicle
      where vehicle.id = coalesce(v_new ->> 'vehicle_id', v_old ->> 'vehicle_id')::uuid
    )
    when 'bookings' then coalesce(v_new ->> 'business_id', v_old ->> 'business_id')::uuid
    when 'rentals' then coalesce(v_new ->> 'business_id', v_old ->> 'business_id')::uuid
    when 'payments' then (
      select booking.business_id
      from public.bookings booking
      where booking.id = coalesce(v_new ->> 'booking_id', v_old ->> 'booking_id')::uuid
    )
    else null
  end;

  v_action := case
    when tg_op = 'INSERT' then tg_table_name || '.created'
    when tg_op = 'DELETE' then tg_table_name || '.deleted'
    when coalesce(v_old ->> 'status', '') is distinct from
         coalesce(v_new ->> 'status', '')
      then tg_table_name || '.status_changed'
    when tg_table_name = 'vehicle_pricing' then 'vehicle_pricing.changed'
    else tg_table_name || '.updated'
  end;

  v_metadata := jsonb_strip_nulls(jsonb_build_object(
    'oldStatus', nullif(v_old ->> 'status', ''),
    'newStatus', nullif(v_new ->> 'status', ''),
    'vehicleId', coalesce(v_new ->> 'vehicle_id', v_old ->> 'vehicle_id'),
    'bookingId', coalesce(v_new ->> 'booking_id', v_old ->> 'booking_id'),
    'verificationType', coalesce(v_new ->> 'type', v_old ->> 'type'),
    'oldHourlyAmountMinor', case
      when tg_table_name = 'vehicle_pricing' then v_old ->> 'hourly_amount_minor'
      else null
    end,
    'newHourlyAmountMinor', case
      when tg_table_name = 'vehicle_pricing' then v_new ->> 'hourly_amount_minor'
      else null
    end
  ));

  insert into public.audit_logs (
    actor_user_id,
    actor_role,
    business_id,
    action,
    entity_type,
    entity_id,
    metadata
  ) values (
    auth.uid(),
    case when auth.uid() is null then null else public.current_app_role() end,
    v_business_id,
    v_action,
    tg_table_name,
    v_entity_id,
    v_metadata
  );

  return case when tg_op = 'DELETE' then old else new end;
end;
$$;

create trigger audit_businesses
after insert or update or delete on public.businesses
for each row execute function public.capture_audit_event();
create trigger audit_vehicles
after insert or update or delete on public.vehicles
for each row execute function public.capture_audit_event();
create trigger audit_vehicle_pricing
after insert or update or delete on public.vehicle_pricing
for each row execute function public.capture_audit_event();
create trigger audit_bookings
after insert or update or delete on public.bookings
for each row execute function public.capture_audit_event();
create trigger audit_rentals
after insert or update or delete on public.rentals
for each row execute function public.capture_audit_event();
create trigger audit_payments
after insert or update or delete on public.payments
for each row execute function public.capture_audit_event();
create trigger audit_driver_verifications
after insert or update or delete on public.driver_verifications
for each row execute function public.capture_audit_event();

create or replace function public.reject_audit_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception using errcode = '42501', message = 'audit_log_is_append_only';
end;
$$;

create trigger audit_logs_immutable
before update or delete on public.audit_logs
for each row execute function public.reject_audit_mutation();

revoke all on function public.capture_audit_event() from public;
revoke all on function public.reject_audit_mutation() from public;
revoke insert, update, delete, truncate on public.audit_logs
  from anon, authenticated, service_role;

commit;
