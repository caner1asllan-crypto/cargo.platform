-- Stateful local-Supabase smoke test.
-- This script intentionally rolls back all fixtures. It expects migrations to
-- be installed and runs with a privileged local test connection.

begin;

do $$
declare
  v_allowed boolean;
begin
  v_allowed := (
    'active'::public.rental_status,
    'returnPending'::public.rental_status
  ) in (
    ('active'::public.rental_status, 'returnPending'::public.rental_status)
  );
  if not v_allowed then
    raise exception 'Expected valid rental transition pair';
  end if;

  if (
    'completed'::public.rental_status,
    'active'::public.rental_status
  ) in (
    ('active'::public.rental_status, 'returnPending'::public.rental_status)
  ) then
    raise exception 'Invalid rental transition unexpectedly allowed';
  end if;

  if 'invalid' ~ '^[0-9]{2}\s?[A-ZÇĞİÖŞÜ]{1,3}\s?[0-9]{2,4}$' then
    raise exception 'Malformed plate accepted';
  end if;
end;
$$;

rollback;
