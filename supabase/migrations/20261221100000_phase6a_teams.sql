-- 1) Emergency statuses: keep 'new', add 'unassigned'
do $$
declare c record;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.emergencies'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%status%'
  loop
    execute format('alter table public.emergencies drop constraint %I', c.conname);
  end loop;
end $$;

alter table public.emergencies
  add constraint emergencies_status_check
  check (status in ('new', 'unassigned', 'assigned', 'accepted',
                    'on_the_way', 'arrived', 'resolved', 'cancelled'));

-- 2) Which team type handles which emergency type (one place to change it)
create or replace function public.team_handles(p_team_type text, p_emergency_type text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case p_team_type
    when 'fire'    then p_emergency_type = 'fire'
    when 'medical' then p_emergency_type in ('medical', 'accident')
    when 'rescue'  then p_emergency_type in ('accident', 'flood')
    else false
  end;
$$;

-- 3) teams
create table if not exists public.teams (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  type text not null check (type in ('fire', 'medical', 'rescue')),
  base_location extensions.geography(Point, 4326) not null,
  base_lat double precision generated always as
    (extensions.st_y(base_location::extensions.geometry)) stored,
  base_lng double precision generated always as
    (extensions.st_x(base_location::extensions.geometry)) stored,
  created_at timestamptz not null default now()
);
create index if not exists teams_base_location_idx
  on public.teams using gist (base_location);

-- 4) team_members (one row per responder; a user belongs to one team)
create table if not exists public.team_members (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  team_id uuid not null references public.teams (id) on delete cascade,
  is_leader boolean not null default false,
  duty_status text not null default 'off_duty'
    check (duty_status in ('on_duty', 'off_duty', 'busy')),
  current_location extensions.geography(Point, 4326),
  current_lat double precision generated always as
    (extensions.st_y(current_location::extensions.geometry)) stored,
  current_lng double precision generated always as
    (extensions.st_x(current_location::extensions.geometry)) stored,
  location_updated_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists team_members_team_idx on public.team_members (team_id);
create unique index if not exists team_members_one_leader_idx
  on public.team_members (team_id) where is_leader;
create index if not exists team_members_location_idx
  on public.team_members using gist (current_location);

-- 5) assignments (offers to teams)
create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  emergency_id uuid not null references public.emergencies (id) on delete cascade,
  team_id uuid not null references public.teams (id) on delete cascade,
  status text not null default 'offered'
    check (status in ('offered', 'accepted', 'rejected', 'expired', 'cancelled', 'completed')),
  assigned_by text not null default 'auto' check (assigned_by in ('auto', 'dispatcher')),
  offered_at timestamptz not null default now(),
  expires_at timestamptz,          -- null for manual (mandatory) assignments
  responded_at timestamptz,
  reject_reason text,
  members_needed int
);
create index if not exists assignments_emergency_idx on public.assignments (emergency_id);
create index if not exists assignments_team_idx on public.assignments (team_id);
create index if not exists assignments_expiry_idx
  on public.assignments (expires_at) where status = 'offered';
-- only one active assignment per emergency (relax this later for "request backup")
create unique index if not exists assignments_one_active_idx
  on public.assignments (emergency_id) where status in ('offered', 'accepted');

-- 6) assignment_members (which members the leader sent)
create table if not exists public.assignment_members (
  assignment_id uuid not null references public.assignments (id) on delete cascade,
  member_id uuid not null references public.team_members (user_id) on delete cascade,
  status text not null default 'assigned'
    check (status in ('assigned', 'acknowledged', 'declined')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  primary key (assignment_id, member_id)
);

-- 7) status_history + trigger that fills it automatically (FR-47)
create table if not exists public.status_history (
  id bigint generated always as identity primary key,
  emergency_id uuid not null references public.emergencies (id) on delete cascade,
  status text not null,
  changed_by uuid,                 -- null = system
  changed_at timestamptz not null default now(),
  note text
);
create index if not exists status_history_emergency_idx
  on public.status_history (emergency_id, changed_at);

create or replace function public.log_emergency_status()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' or new.status is distinct from old.status then
    insert into public.status_history (emergency_id, status, changed_by)
    values (new.id, new.status, (select auth.uid()));
  end if;
  return new;
end;
$$;
revoke execute on function public.log_emergency_status() from public, anon, authenticated;

drop trigger if exists emergencies_log_status on public.emergencies;
create trigger emergencies_log_status
  after insert or update of status on public.emergencies
  for each row execute function public.log_emergency_status();

-- history for rows that already exist
insert into public.status_history (emergency_id, status, changed_at)
select e.id, e.status, e.created_at
from public.emergencies e
where not exists (select 1 from public.status_history h where h.emergency_id = e.id);

-- 8) Responders cannot set or leave 'busy' themselves (the system does that)
create or replace function public.guard_team_member_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if (select auth.jwt() ->> 'role') = 'authenticated'
     and new.duty_status is distinct from old.duty_status
     and (old.duty_status = 'busy' or new.duty_status = 'busy') then
    raise exception 'busy status is controlled by the system';
  end if;
  return new;
end;
$$;

drop trigger if exists team_members_guard on public.team_members;
create trigger team_members_guard
  before update on public.team_members
  for each row execute function public.guard_team_member_update();

-- 9) RLS helper functions (SECURITY DEFINER avoids infinite policy loops)
create or replace function public.my_team_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select team_id from public.team_members where user_id = (select auth.uid());
$$;

create or replace function public.is_team_leader()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select is_leader from public.team_members where user_id = (select auth.uid())),
    false);
$$;

create or replace function public.is_leader_of_assignment(p_assignment_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.assignments a
    join public.team_members t on t.team_id = a.team_id
    where a.id = p_assignment_id
      and t.user_id = (select auth.uid())
      and t.is_leader
  );
$$;

revoke execute on function public.my_team_id() from public, anon;
revoke execute on function public.is_team_leader() from public, anon;
revoke execute on function public.is_leader_of_assignment(uuid) from public, anon;
grant execute on function public.my_team_id() to authenticated;
grant execute on function public.is_team_leader() to authenticated;
grant execute on function public.is_leader_of_assignment(uuid) to authenticated;

-- 10) RLS + grants
alter table public.teams enable row level security;
alter table public.team_members enable row level security;
alter table public.assignments enable row level security;
alter table public.assignment_members enable row level security;
alter table public.status_history enable row level security;

revoke all on public.teams, public.team_members, public.assignments,
  public.assignment_members, public.status_history from anon, authenticated;

grant select on public.teams, public.team_members, public.assignments,
  public.assignment_members, public.status_history to authenticated;
-- responders update only their own duty status and position
grant update (duty_status, current_location, location_updated_at)
  on public.team_members to authenticated;

drop policy if exists "teams_select" on public.teams;
create policy "teams_select" on public.teams for select to authenticated
  using (public.is_dispatcher() or id = public.my_team_id());

drop policy if exists "team_members_select" on public.team_members;
create policy "team_members_select" on public.team_members for select to authenticated
  using (public.is_dispatcher() or team_id = public.my_team_id());

drop policy if exists "team_members_update_own" on public.team_members;
create policy "team_members_update_own" on public.team_members for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "assignments_select" on public.assignments;
create policy "assignments_select" on public.assignments for select to authenticated
  using (
    public.is_dispatcher()
    or (team_id = public.my_team_id() and public.is_team_leader())
    or exists (
      select 1 from public.assignment_members m
      where m.assignment_id = assignments.id
        and m.member_id = (select auth.uid())
    )
  );

drop policy if exists "assignment_members_select" on public.assignment_members;
create policy "assignment_members_select" on public.assignment_members for select to authenticated
  using (
    public.is_dispatcher()
    or member_id = (select auth.uid())
    or public.is_leader_of_assignment(assignment_id)
  );

-- anyone who may see the emergency may see its history
drop policy if exists "status_history_select" on public.status_history;
create policy "status_history_select" on public.status_history for select to authenticated
  using (
    public.is_dispatcher()
    or exists (select 1 from public.emergencies e where e.id = status_history.emergency_id)
  );

-- Responders see only emergencies assigned to them:
-- the team leader (offer or accepted) and members the leader selected.
drop policy if exists "emergencies_select_assigned_responder" on public.emergencies;
create policy "emergencies_select_assigned_responder" on public.emergencies
  for select to authenticated
  using (
    exists (
      select 1 from public.assignments a
      where a.emergency_id = emergencies.id
        and a.status in ('offered', 'accepted', 'completed')
        and (
          (a.team_id = public.my_team_id() and public.is_team_leader())
          or exists (
            select 1 from public.assignment_members m
            where m.assignment_id = a.id
              and m.member_id = (select auth.uid())
              and m.status <> 'declined'
          )
        )
    )
  );

-- 11) Realtime for the new tables
do $$
declare t text;
begin
  foreach t in array array['teams', 'team_members', 'assignments',
                           'assignment_members', 'status_history'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;