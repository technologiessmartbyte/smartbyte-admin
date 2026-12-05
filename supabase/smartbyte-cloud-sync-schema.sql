-- SMARTBYTE TECHNOLOGIES: secure cloud backup/sync foundation
-- Run this once in Supabase SQL Editor. Existing local browser data is not changed.
create table if not exists public.smartbyte_app_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{"customers":[],"jobs":[],"quotations":[]}'::jsonb,
  updated_at timestamptz not null default now(),
  constraint smartbyte_app_data_shape check (
    jsonb_typeof(data) = 'object'
    and jsonb_typeof(data->'customers') = 'array'
    and jsonb_typeof(data->'jobs') = 'array'
    and jsonb_typeof(data->'quotations') = 'array'
  )
);

alter table public.smartbyte_app_data enable row level security;

drop policy if exists "Owner can read own SmartByte data" on public.smartbyte_app_data;
create policy "Owner can read own SmartByte data"
on public.smartbyte_app_data for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "Owner can insert own SmartByte data" on public.smartbyte_app_data;
create policy "Owner can insert own SmartByte data"
on public.smartbyte_app_data for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "Owner can update own SmartByte data" on public.smartbyte_app_data;
create policy "Owner can update own SmartByte data"
on public.smartbyte_app_data for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

grant select, insert, update on public.smartbyte_app_data to authenticated;
