-- 1) profiles table (one row per auth user)
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null default 'citizen'
    check (role in ('citizen', 'dispatcher', 'leader', 'member')),
  full_name text,
  phone text,
  fcm_token text,
  created_at timestamptz not null default now()
);

create index if not exists profiles_role_idx on public.profiles (role);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, role, full_name, phone)
  values (
    new.id,
    'citizen',
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    nullif(new.phone, '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Backfill: profiles for users that already exist
insert into public.profiles (id, role)
select id, 'citizen' from auth.users
on conflict (id) do nothing;

-- 3) Role helper functions 
create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select role from public.profiles where id = (select auth.uid());
$$;

create or replace function public.is_dispatcher()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(public.current_user_role() = 'dispatcher', false);
$$;

revoke execute on function public.current_user_role() from public, anon;
revoke execute on function public.is_dispatcher() from public, anon;
grant execute on function public.current_user_role() to authenticated;
grant execute on function public.is_dispatcher() to authenticated;

-- 4) RLS on profiles
alter table public.profiles enable row level security;

revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
-- users may edit only these columns (they can NOT change their own role)
grant update (full_name, phone, fcm_token) on public.profiles to authenticated;

drop policy if exists "profiles_select_own_or_dispatcher" on public.profiles;
create policy "profiles_select_own_or_dispatcher"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()) or public.is_dispatcher());

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- 5) Link every emergency to the logged-in citizen (null for old/anon rows)
alter table public.emergencies
  add column if not exists citizen_id uuid
  references auth.users (id) on delete set null
  default auth.uid();

create index if not exists emergencies_citizen_id_idx
  on public.emergencies (citizen_id);