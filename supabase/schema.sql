-- BOZOR TJ: Supabase database schema
-- Run this file in Supabase Dashboard -> SQL Editor -> New query.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 2 and 100),
  price numeric(12,2) not null default 0 check (price >= 0),
  category text not null,
  city text not null,
  phone text not null,
  description text not null default '' check (char_length(description) <= 2000),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists listings_status_created_idx on public.listings(status, created_at desc);
create index if not exists listings_user_created_idx on public.listings(user_id, created_at desc);
create index if not exists listings_category_idx on public.listings(category);

create or replace function public.is_bozor_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;

create or replace function public.handle_new_bozor_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1)))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_bozor_auth_user_created on auth.users;
create trigger on_bozor_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_bozor_user();

alter table public.profiles enable row level security;
alter table public.listings enable row level security;

drop policy if exists "Users can read own profile and admins all profiles" on public.profiles;
create policy "Users can read own profile and admins all profiles"
on public.profiles for select to authenticated
using (id = (select auth.uid()) or (select public.is_bozor_admin()));

drop policy if exists "Public can read approved listings" on public.listings;
create policy "Public can read approved listings"
on public.listings for select to anon, authenticated
using (status = 'approved' or user_id = (select auth.uid()) or (select public.is_bozor_admin()));

drop policy if exists "Signed-in users can submit their own listings" on public.listings;
create policy "Signed-in users can submit their own listings"
on public.listings for insert to authenticated
with check (user_id = (select auth.uid()) and status = 'pending');

drop policy if exists "Owners can edit pending listings and admins can edit all" on public.listings;
create policy "Owners can edit pending listings and admins can edit all"
on public.listings for update to authenticated
using ((user_id = (select auth.uid()) and status = 'pending') or (select public.is_bozor_admin()))
with check ((user_id = (select auth.uid()) and status = 'pending') or (select public.is_bozor_admin()));

drop policy if exists "Owners can delete pending listings and admins can delete all" on public.listings;
create policy "Owners can delete pending listings and admins can delete all"
on public.listings for delete to authenticated
using ((user_id = (select auth.uid()) and status = 'pending') or (select public.is_bozor_admin()));

-- IMPORTANT: after the owner creates their account, run this in SQL Editor
-- with the exact UUID copied from Authentication -> Users:
-- update public.profiles set role = 'admin' where id = 'PASTE_OWNER_AUTH_USER_UUID_HERE';
-- Never expose the service_role key in website code.
