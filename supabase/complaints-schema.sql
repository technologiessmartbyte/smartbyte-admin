-- SMARTBYTE TECHNOLOGIES: Customer Complaints module
-- Run this in Supabase SQL Editor. Complaints are separate from activation tables.

create extension if not exists pgcrypto;

create table if not exists public.customer_complaints (
  id uuid primary key default gen_random_uuid(),
  complaint_no text not null unique,
  customer_name text not null check (char_length(customer_name) between 2 and 70),
  mobile text not null check (mobile ~ '^[6-9][0-9]{9}$'),
  device_type text not null,
  service_required text,
  problem text not null check (char_length(problem) between 5 and 1000),
  address text,
  preferred_visit text,
  status text not null default 'Pending'
    check (status in ('Pending','In Progress','Resolved','Rejected')),
  admin_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists customer_complaints_created_at_idx
  on public.customer_complaints (created_at desc);
create index if not exists customer_complaints_status_idx
  on public.customer_complaints (status);

create table if not exists public.complaint_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.is_complaint_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.complaint_admins
    where user_id = auth.uid()
  );
$$;

revoke all on function public.is_complaint_admin() from public;
grant execute on function public.is_complaint_admin() to authenticated;

create or replace function public.set_complaint_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists customer_complaints_updated_at on public.customer_complaints;
create trigger customer_complaints_updated_at
before update on public.customer_complaints
for each row execute function public.set_complaint_updated_at();

alter table public.customer_complaints enable row level security;
alter table public.complaint_admins enable row level security;

drop policy if exists "Public can submit complaints" on public.customer_complaints;
create policy "Public can submit complaints"
on public.customer_complaints for insert
to anon, authenticated
with check (
  status = 'Pending'
  and admin_notes is null
  and char_length(customer_name) between 2 and 70
  and mobile ~ '^[6-9][0-9]{9}$'
);

drop policy if exists "Admins can read complaints" on public.customer_complaints;
create policy "Admins can read complaints"
on public.customer_complaints for select
to authenticated
using (public.is_complaint_admin());

drop policy if exists "Admins can update complaints" on public.customer_complaints;
create policy "Admins can update complaints"
on public.customer_complaints for update
to authenticated
using (public.is_complaint_admin())
with check (public.is_complaint_admin());

drop policy if exists "Admins can read admin list" on public.complaint_admins;
create policy "Admins can read admin list"
on public.complaint_admins for select
to authenticated
using (user_id = auth.uid());

grant insert on public.customer_complaints to anon, authenticated;
grant select, update on public.customer_complaints to authenticated;
grant select on public.complaint_admins to authenticated;

-- After creating the owner login in Supabase Authentication > Users,
-- add that user's UUID here (replace the UUID):
-- insert into public.complaint_admins (user_id)
-- values ('PASTE-AUTH-USER-UUID-HERE');
