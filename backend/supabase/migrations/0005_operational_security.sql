-- Operational hardening: durable rate limits and private object storage.

begin;

create table public.rate_limit_counters (
  key_hash text not null check (key_hash ~ '^[a-f0-9]{64}$'),
  operation text not null,
  window_started_at timestamptz not null,
  request_count integer not null default 1 check (request_count > 0),
  expires_at timestamptz not null,
  primary key (key_hash, operation, window_started_at)
);
create index rate_limit_counters_expiry_idx
  on public.rate_limit_counters(expires_at);

alter table public.rate_limit_counters enable row level security;
revoke all on public.rate_limit_counters from anon, authenticated;

create or replace function public.consume_rate_limit(
  p_key_hash text,
  p_operation text,
  p_max_requests integer,
  p_window_seconds integer
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_window_start timestamptz;
  v_count integer;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception using errcode = '42501', message = 'service_role_required';
  end if;
  if p_key_hash !~ '^[a-f0-9]{64}$'
    or nullif(trim(p_operation), '') is null
    or p_max_requests < 1
    or p_window_seconds not between 1 and 3600 then
    raise exception using errcode = '22023', message = 'invalid_rate_limit_input';
  end if;

  v_window_start := to_timestamp(
    floor(extract(epoch from now()) / p_window_seconds) * p_window_seconds
  );

  insert into public.rate_limit_counters (
    key_hash,
    operation,
    window_started_at,
    request_count,
    expires_at
  ) values (
    p_key_hash,
    trim(p_operation),
    v_window_start,
    1,
    v_window_start + make_interval(secs => p_window_seconds * 2)
  )
  on conflict (key_hash, operation, window_started_at)
  do update set request_count = public.rate_limit_counters.request_count + 1
  returning request_count into v_count;

  return v_count <= p_max_requests;
end;
$$;

revoke all on function public.consume_rate_limit(text, text, integer, integer)
  from public;
grant execute on function public.consume_rate_limit(text, text, integer, integer)
  to service_role;

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
) values
  (
    'vehicle-images',
    'vehicle-images',
    false,
    10485760,
    array['image/jpeg', 'image/png', 'image/webp']
  ),
  (
    'inspection-images',
    'inspection-images',
    false,
    10485760,
    array['image/jpeg', 'image/png', 'image/webp']
  ),
  (
    'business-documents',
    'business-documents',
    false,
    10485760,
    array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']
  )
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- No direct client storage.objects policy is created. Upload and signed-download
-- URLs are issued by an authenticated Edge Function after tenant and MIME
-- validation. The service role is never sent to a client.

commit;
