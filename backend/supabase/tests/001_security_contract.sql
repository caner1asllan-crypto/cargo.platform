-- Run after migrations with:
-- psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f backend/supabase/tests/001_security_contract.sql

begin;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'bookings_no_vehicle_overlap'
  ) then
    raise exception 'Missing duplicate-booking exclusion constraint';
  end if;

  if not exists (
    select 1 from pg_indexes
    where schemaname = 'public'
      and indexname = 'payments_one_success_per_booking_idx'
  ) then
    raise exception 'Missing repeated-payment uniqueness index';
  end if;

  if not exists (
    select 1 from pg_trigger
    where tgname = 'audit_logs_immutable'
      and not tgisinternal
  ) then
    raise exception 'Audit log immutability trigger is missing';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'bookings'
      and policyname = 'bookings_read'
  ) then
    raise exception 'Booking tenant policy is missing';
  end if;

  if exists (
    select 1 from information_schema.role_table_grants
    where table_schema = 'public'
      and table_name = 'audit_logs'
      and grantee in ('anon', 'authenticated')
      and privilege_type in ('INSERT', 'UPDATE', 'DELETE', 'TRUNCATE')
  ) then
    raise exception 'Audit mutation privilege leaked';
  end if;

  if not exists (
    select 1 from pg_proc
    where proname = 'create_booking_atomic'
      and prosecdef
  ) then
    raise exception 'Atomic booking function is not SECURITY DEFINER';
  end if;

  if not exists (
    select 1 from pg_proc
    where proname = 'transition_rental'
      and prosecdef
  ) then
    raise exception 'Rental transition function is missing';
  end if;
end;
$$;

rollback;
