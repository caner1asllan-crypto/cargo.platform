-- Server-enforced role and tenant boundaries.
-- Client-side route checks are presentation only; these policies are the
-- authorization source of truth.

begin;

create or replace function public.current_app_role()
returns public.app_role
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    nullif(auth.jwt() -> 'app_metadata' ->> 'role', ''),
    'customer'
  )::public.app_role;
$$;

create or replace function public.is_cargo_role(
  allowed public.app_role[] default array[
    'cargoAdmin'::public.app_role,
    'cargoSupport'::public.app_role,
    'cargoFinance'::public.app_role
  ]
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and public.current_app_role() = any(allowed);
$$;

create or replace function public.is_business_member(
  target_business_id uuid,
  allowed public.app_role[] default array[
    'businessOwner'::public.app_role,
    'businessManager'::public.app_role,
    'businessStaff'::public.app_role
  ]
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.business_members member
    where member.business_id = target_business_id
      and member.user_id = auth.uid()
      and member.role = any(allowed)
  );
$$;

create or replace function public.can_access_booking(target_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.bookings booking
    where booking.id = target_booking_id
      and (
        booking.user_id = auth.uid()
        or public.is_business_member(booking.business_id)
        or public.is_cargo_role()
      )
  );
$$;

revoke all on function public.current_app_role() from public;
revoke all on function public.is_cargo_role(public.app_role[]) from public;
revoke all on function public.is_business_member(uuid, public.app_role[]) from public;
revoke all on function public.can_access_booking(uuid) from public;
grant execute on function public.current_app_role() to authenticated;
grant execute on function public.is_cargo_role(public.app_role[]) to authenticated;
grant execute on function public.is_business_member(uuid, public.app_role[]) to authenticated;
grant execute on function public.can_access_booking(uuid) to authenticated;

alter table public.user_profiles enable row level security;
alter table public.user_sessions enable row level security;
alter table public.driver_verifications enable row level security;
alter table public.businesses enable row level security;
alter table public.business_documents enable row level security;
alter table public.business_members enable row level security;
alter table public.vehicles enable row level security;
alter table public.vehicle_images enable row level security;
alter table public.vehicle_locations enable row level security;
alter table public.vehicle_pricing enable row level security;
alter table public.platform_configuration enable row level security;
alter table public.bookings enable row level security;
alter table public.rentals enable row level security;
alter table public.vehicle_inspections enable row level security;
alter table public.inspection_images enable row level security;
alter table public.damage_reports enable row level security;
alter table public.payment_methods enable row level security;
alter table public.payments enable row level security;
alter table public.payment_events enable row level security;
alter table public.invoices enable row level security;
alter table public.favorites enable row level security;
alter table public.support_tickets enable row level security;
alter table public.notifications enable row level security;
alter table public.audit_logs enable row level security;
alter table public.api_idempotency_keys enable row level security;

create policy user_profiles_read
on public.user_profiles for select to authenticated
using (
  user_id = auth.uid()
  or public.is_cargo_role(array[
    'cargoAdmin'::public.app_role,
    'cargoSupport'::public.app_role
  ])
);
create policy user_profiles_update_self
on public.user_profiles for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy user_sessions_read_self
on public.user_sessions for select to authenticated
using (user_id = auth.uid());
create policy user_sessions_revoke_self
on public.user_sessions for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy driver_verifications_read
on public.driver_verifications for select to authenticated
using (
  user_id = auth.uid()
  or public.is_cargo_role(array[
    'cargoAdmin'::public.app_role,
    'cargoSupport'::public.app_role
  ])
);

create policy businesses_read
on public.businesses for select to authenticated
using (
  public.is_business_member(id)
  or public.is_cargo_role()
);
create policy businesses_admin_update
on public.businesses for update to authenticated
using (public.is_cargo_role(array['cargoAdmin'::public.app_role]))
with check (public.is_cargo_role(array['cargoAdmin'::public.app_role]));

create policy business_documents_read
on public.business_documents for select to authenticated
using (
  public.is_business_member(
    business_id,
    array['businessOwner'::public.app_role]
  )
  or public.is_cargo_role(array['cargoAdmin'::public.app_role])
);

create policy business_members_read
on public.business_members for select to authenticated
using (
  public.is_business_member(business_id)
  or public.is_cargo_role()
);

create policy vehicles_read
on public.vehicles for select to authenticated
using (
  (
    published_at is not null
    and deleted_at is null
    and status <> 'disabled'
  )
  or public.is_business_member(business_id)
  or public.is_cargo_role()
);
create policy vehicles_business_insert
on public.vehicles for insert to authenticated
with check (
  public.is_business_member(
    business_id,
    array[
      'businessOwner'::public.app_role,
      'businessManager'::public.app_role
    ]
  )
  and exists (
    select 1 from public.businesses business
    where business.id = business_id and business.status = 'approved'
  )
);
create policy vehicles_business_update
on public.vehicles for update to authenticated
using (
  public.is_business_member(
    business_id,
    array[
      'businessOwner'::public.app_role,
      'businessManager'::public.app_role
    ]
  )
  or public.is_cargo_role(array['cargoAdmin'::public.app_role])
)
with check (
  public.is_business_member(
    business_id,
    array[
      'businessOwner'::public.app_role,
      'businessManager'::public.app_role
    ]
  )
  or public.is_cargo_role(array['cargoAdmin'::public.app_role])
);

create policy vehicle_images_read
on public.vehicle_images for select to authenticated
using (
  exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and (
        (
          vehicle.published_at is not null
          and vehicle.deleted_at is null
          and vehicle.status <> 'disabled'
        )
        or public.is_business_member(vehicle.business_id)
        or public.is_cargo_role()
      )
  )
);
create policy vehicle_images_business_write
on public.vehicle_images for all to authenticated
using (
  exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and public.is_business_member(
        vehicle.business_id,
        array[
          'businessOwner'::public.app_role,
          'businessManager'::public.app_role
        ]
      )
  )
)
with check (
  exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and public.is_business_member(
        vehicle.business_id,
        array[
          'businessOwner'::public.app_role,
          'businessManager'::public.app_role
        ]
      )
  )
);

create policy vehicle_locations_read
on public.vehicle_locations for select to authenticated
using (
  exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and (
        (
          vehicle.published_at is not null
          and vehicle.deleted_at is null
          and vehicle.status = 'available'
        )
        or public.is_business_member(vehicle.business_id)
        or public.is_cargo_role()
      )
  )
);

create policy vehicle_pricing_read
on public.vehicle_pricing for select to authenticated
using (
  exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and (
        (
          vehicle.published_at is not null
          and vehicle.deleted_at is null
          and vehicle.status <> 'disabled'
        )
        or public.is_business_member(vehicle.business_id)
        or public.is_cargo_role()
      )
  )
);
create policy vehicle_pricing_business_write
on public.vehicle_pricing for all to authenticated
using (
  exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and public.is_business_member(
        vehicle.business_id,
        array[
          'businessOwner'::public.app_role,
          'businessManager'::public.app_role
        ]
      )
  )
)
with check (
  exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and public.is_business_member(
        vehicle.business_id,
        array[
          'businessOwner'::public.app_role,
          'businessManager'::public.app_role
        ]
      )
  )
);

create policy platform_configuration_public_read
on public.platform_configuration for select to authenticated
using (is_public or public.is_cargo_role());

create policy bookings_read
on public.bookings for select to authenticated
using (
  user_id = auth.uid()
  or public.is_business_member(business_id)
  or public.is_cargo_role()
);

create policy rentals_read
on public.rentals for select to authenticated
using (
  user_id = auth.uid()
  or public.is_business_member(business_id)
  or public.is_cargo_role()
);

create policy inspections_read
on public.vehicle_inspections for select to authenticated
using (public.can_access_booking(
  (select rental.booking_id from public.rentals rental where rental.id = rental_id)
));
create policy inspection_images_read
on public.inspection_images for select to authenticated
using (
  exists (
    select 1
    from public.vehicle_inspections inspection
    join public.rentals rental on rental.id = inspection.rental_id
    where inspection.id = inspection_id
      and public.can_access_booking(rental.booking_id)
  )
);

create policy damage_reports_read
on public.damage_reports for select to authenticated
using (
  reported_by = auth.uid()
  or exists (
    select 1 from public.vehicles vehicle
    where vehicle.id = vehicle_id
      and public.is_business_member(vehicle.business_id)
  )
  or public.is_cargo_role()
);

create policy payment_methods_self
on public.payment_methods for select to authenticated
using (user_id = auth.uid());

create policy payments_read
on public.payments for select to authenticated
using (
  user_id = auth.uid()
  or exists (
    select 1 from public.bookings booking
    where booking.id = booking_id
      and public.is_business_member(
        booking.business_id,
        array[
          'businessOwner'::public.app_role,
          'businessManager'::public.app_role
        ]
      )
  )
  or public.is_cargo_role(array[
    'cargoAdmin'::public.app_role,
    'cargoFinance'::public.app_role
  ])
);

create policy invoices_read
on public.invoices for select to authenticated
using (
  user_id = auth.uid()
  or public.is_business_member(business_id)
  or public.is_cargo_role(array[
    'cargoAdmin'::public.app_role,
    'cargoFinance'::public.app_role
  ])
);

create policy favorites_self
on public.favorites for all to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy support_tickets_read
on public.support_tickets for select to authenticated
using (
  user_id = auth.uid()
  or (
    business_id is not null
    and public.is_business_member(business_id)
  )
  or public.is_cargo_role(array[
    'cargoAdmin'::public.app_role,
    'cargoSupport'::public.app_role
  ])
);
create policy support_tickets_customer_insert
on public.support_tickets for insert to authenticated
with check (user_id = auth.uid());

create policy notifications_self_read
on public.notifications for select to authenticated
using (user_id = auth.uid());
create policy notifications_self_update
on public.notifications for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy audit_logs_cargo_read
on public.audit_logs for select to authenticated
using (public.is_cargo_role());

grant usage on schema public to authenticated;
grant select on all tables in schema public to authenticated;
grant update on public.user_profiles, public.user_sessions, public.notifications
  to authenticated;
grant insert, update, delete on public.favorites to authenticated;
grant insert on public.support_tickets to authenticated;
grant insert, update on public.vehicles, public.vehicle_images, public.vehicle_pricing
  to authenticated;
revoke insert, update, delete on public.audit_logs from authenticated;
revoke all on public.payment_events, public.api_idempotency_keys from authenticated;

commit;
