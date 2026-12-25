-- Phase 6A-3: dispatcher-only functions to manage teams and rosters.
--
-- Why functions (RPC) and not direct table writes?
-- Clients have NO write grants on teams / team_members, so a member can never
-- move himself to another team or make himself a leader. These functions are
-- SECURITY DEFINER (they run with owner rights) but every one of them checks
-- public.is_dispatcher() first. Errors are short codes the app turns into text.

-- ---------------------------------------------------------------------------
-- Create a team
-- ---------------------------------------------------------------------------
create or replace function public.dispatcher_create_team(
  p_name text,
  p_type text,
  p_station text,
  p_shift_start time,
  p_shift_end time,
  p_base_lat double precision,
  p_base_lng double precision
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;
  if coalesce(trim(p_name), '') = '' then raise exception 'NAME_REQUIRED'; end if;
  if p_type is null or p_type not in ('fire', 'medical', 'rescue', 'police') then
    raise exception 'BAD_TYPE';
  end if;
  if p_base_lat is null or p_base_lng is null
     or p_base_lat < -90 or p_base_lat > 90
     or p_base_lng < -180 or p_base_lng > 180 then
    raise exception 'BAD_LOCATION';
  end if;
  if exists (select 1 from public.teams where lower(name) = lower(trim(p_name))) then
    raise exception 'NAME_TAKEN';
  end if;

  insert into public.teams (name, type, station, shift_start, shift_end, base_location)
  values (
    trim(p_name),
    p_type,
    nullif(trim(coalesce(p_station, '')), ''),
    p_shift_start,
    p_shift_end,
    extensions.st_setsrid(extensions.st_makepoint(p_base_lng, p_base_lat), 4326)::extensions.geography
  )
  returning id into v_id;

  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Edit a team
-- ---------------------------------------------------------------------------
create or replace function public.dispatcher_update_team(
  p_team_id uuid,
  p_name text,
  p_type text,
  p_station text,
  p_shift_start time,
  p_shift_end time,
  p_base_lat double precision,
  p_base_lng double precision
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old_type text;
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;

  select type into v_old_type from public.teams where id = p_team_id;
  if not found then raise exception 'TEAM_NOT_FOUND'; end if;

  if coalesce(trim(p_name), '') = '' then raise exception 'NAME_REQUIRED'; end if;
  if p_type is null or p_type not in ('fire', 'medical', 'rescue', 'police') then
    raise exception 'BAD_TYPE';
  end if;
  if p_base_lat is null or p_base_lng is null
     or p_base_lat < -90 or p_base_lat > 90
     or p_base_lng < -180 or p_base_lng > 180 then
    raise exception 'BAD_LOCATION';
  end if;
  if exists (
    select 1 from public.teams
    where lower(name) = lower(trim(p_name)) and id <> p_team_id
  ) then
    raise exception 'NAME_TAKEN';
  end if;

  -- Changing the type while the team is working an emergency would be confusing.
  if p_type <> v_old_type and exists (
    select 1 from public.assignments
    where team_id = p_team_id and status in ('offered', 'accepted')
  ) then
    raise exception 'TEAM_HAS_ACTIVE_ASSIGNMENT';
  end if;

  update public.teams set
    name = trim(p_name),
    type = p_type,
    station = nullif(trim(coalesce(p_station, '')), ''),
    shift_start = p_shift_start,
    shift_end = p_shift_end,
    base_location = extensions.st_setsrid(extensions.st_makepoint(p_base_lng, p_base_lat), 4326)::extensions.geography
  where id = p_team_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Edit a member (name and designation)
-- ---------------------------------------------------------------------------
create or replace function public.dispatcher_update_member(
  p_user_id uuid,
  p_full_name text,
  p_designation text
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;
  if not exists (select 1 from public.team_members where user_id = p_user_id) then
    raise exception 'MEMBER_NOT_FOUND';
  end if;
  if char_length(trim(coalesce(p_full_name, ''))) < 2 then raise exception 'NAME_REQUIRED'; end if;

  update public.profiles set full_name = trim(p_full_name) where id = p_user_id;
  update public.team_members
     set designation = nullif(trim(coalesce(p_designation, '')), '')
   where user_id = p_user_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Make someone the leader of their team (old leader becomes a member)
-- ---------------------------------------------------------------------------
create or replace function public.dispatcher_set_leader(
  p_team_id uuid,
  p_user_id uuid
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_is_leader boolean;
  v_duty text;
  v_old_leader uuid;
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;

  select is_leader, duty_status into v_is_leader, v_duty
    from public.team_members
   where user_id = p_user_id and team_id = p_team_id;
  if not found then raise exception 'MEMBER_NOT_IN_TEAM'; end if;

  if v_is_leader then return; end if; -- already the leader

  if v_duty = 'busy' or exists (
    select 1 from public.assignments
    where team_id = p_team_id and status in ('offered', 'accepted')
  ) then
    raise exception 'TEAM_HAS_ACTIVE_ASSIGNMENT';
  end if;

  select user_id into v_old_leader
    from public.team_members
   where team_id = p_team_id and is_leader;

  -- Two separate statements: only one leader per team is allowed at any moment.
  if v_old_leader is not null then
    update public.team_members set is_leader = false where user_id = v_old_leader;
    update public.profiles set role = 'member' where id = v_old_leader;
  end if;

  update public.team_members set is_leader = true where user_id = p_user_id;
  update public.profiles set role = 'leader' where id = p_user_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Move a (non-leader) member to another team
-- ---------------------------------------------------------------------------
create or replace function public.dispatcher_move_member(
  p_user_id uuid,
  p_to_team_id uuid
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_is_leader boolean;
  v_duty text;
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;

  select is_leader, duty_status into v_is_leader, v_duty
    from public.team_members where user_id = p_user_id;
  if not found then raise exception 'MEMBER_NOT_FOUND'; end if;

  if not exists (select 1 from public.teams where id = p_to_team_id) then
    raise exception 'TEAM_NOT_FOUND';
  end if;
  if v_is_leader then raise exception 'LEADER_CANNOT_MOVE'; end if;
  if v_duty = 'busy' or exists (
    select 1
      from public.assignment_members am
      join public.assignments a on a.id = am.assignment_id
     where am.member_id = p_user_id
       and am.status <> 'declined'
       and a.status in ('offered', 'accepted')
  ) then
    raise exception 'MEMBER_IN_ASSIGNMENT';
  end if;

  update public.team_members set team_id = p_to_team_id where user_id = p_user_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Put a member on duty or off duty (never touches the system-owned "busy")
-- ---------------------------------------------------------------------------
create or replace function public.dispatcher_set_member_duty(
  p_user_id uuid,
  p_on_duty boolean
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_duty text;
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;

  select duty_status into v_duty from public.team_members where user_id = p_user_id;
  if not found then raise exception 'MEMBER_NOT_FOUND'; end if;
  if v_duty = 'busy' then raise exception 'MEMBER_IN_ASSIGNMENT'; end if;

  update public.team_members
     set duty_status = case when p_on_duty then 'on_duty' else 'off_duty' end
   where user_id = p_user_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Used ONLY by the create-responder Edge Function (service role).
-- Attaches a freshly created auth user to a team and sets the profile.
-- ---------------------------------------------------------------------------
create or replace function public.service_attach_responder(
  p_user_id uuid,
  p_team_id uuid,
  p_is_leader boolean,
  p_designation text,
  p_full_name text
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.teams where id = p_team_id) then
    raise exception 'TEAM_NOT_FOUND';
  end if;
  if not exists (select 1 from public.profiles where id = p_user_id) then
    raise exception 'USER_NOT_FOUND';
  end if;
  if exists (select 1 from public.team_members where user_id = p_user_id) then
    raise exception 'ALREADY_MEMBER';
  end if;
  if p_is_leader and exists (
    select 1 from public.team_members where team_id = p_team_id and is_leader
  ) then
    raise exception 'TEAM_HAS_LEADER';
  end if;

  update public.profiles
     set role = case when p_is_leader then 'leader' else 'member' end,
         full_name = trim(p_full_name)
   where id = p_user_id;

  -- New responders start off duty; they (or the dispatcher) switch them on.
  insert into public.team_members (user_id, team_id, is_leader, designation, duty_status)
  values (
    p_user_id,
    p_team_id,
    p_is_leader,
    nullif(trim(coalesce(p_designation, '')), ''),
    'off_duty'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Permissions
-- ---------------------------------------------------------------------------
-- dispatcher_* : signed-in users may call them (each one checks is_dispatcher()).
do $$
declare
  r record;
begin
  for r in
    select p.oid::regprocedure as sig
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public' and left(p.proname, 11) = 'dispatcher_'
  loop
    execute format('revoke all on function %s from public, anon', r.sig);
    execute format('grant execute on function %s to authenticated', r.sig);
  end loop;
end;
$$;

-- service_attach_responder : service role only (nobody on the client side).
revoke all on function public.service_attach_responder(uuid, uuid, boolean, text, text)
  from public, anon, authenticated;
grant execute on function public.service_attach_responder(uuid, uuid, boolean, text, text)
  to service_role;