create table if not exists public.app_settings (
  key         text primary key,
  value       text not null,
  description text,
  updated_at  timestamptz not null default now()
);

alter table public.app_settings enable row level security;

drop policy if exists app_settings_select on public.app_settings;
create policy app_settings_select on public.app_settings
  for select to authenticated using (public.is_dispatcher());

grant select on public.app_settings to authenticated;

insert into public.app_settings (key, value, description) values
  ('offer_timeout_seconds', '60',
   'How long a team leader has to answer an offer'),
  ('retry_cooldown_seconds', '120',
   'A team that rejected or ignored an emergency is not asked again for this long'),
  ('max_search_radius_km', '30',
   'Teams farther away than this from the emergency are never offered'),
  ('retry_window_minutes', '120',
   'Emergencies older than this are no longer retried automatically')
on conflict (key) do nothing;

create or replace function public.setting_int(p_key text, p_default integer)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select value::integer from public.app_settings where key = p_key), p_default);
$$;

create or replace function public.find_nearest_team(
  p_emergency_id uuid,
  p_exclude uuid[] default '{}'
) returns table (team_id uuid, distance_m double precision)
language sql
stable
security definer
set search_path = ''
as $$
  with e as (
    select location, type from public.emergencies where id = p_emergency_id
  ),
  cand as (
    select t.id as team_id,
           coalesce(
             case when l.location_updated_at > now() - interval '10 minutes'
                  then l.current_location end,
             t.base_location
           ) as pos
      from public.teams t
      join public.team_members l
        on l.team_id = t.id and l.is_leader and l.duty_status = 'on_duty'
      cross join e
     where public.team_handles(t.type, e.type)
       and not (t.id = any(coalesce(p_exclude, '{}'::uuid[])))
       and exists (
         select 1 from public.team_members m
          where m.team_id = t.id and not m.is_leader and m.duty_status = 'on_duty'
       )
       and not exists (
         select 1 from public.assignments a
          where a.team_id = t.id and a.status in ('offered', 'accepted')
       )
  )
  select c.team_id,
         extensions.st_distance(c.pos, e.location) as distance_m
    from cand c
    cross join e
   where extensions.st_dwithin(
           c.pos, e.location,
           public.setting_int('max_search_radius_km', 30) * 1000.0)
   order by distance_m, c.team_id;
$$;

-- ---------------------------------------------------------------------------
-- 3. Offer the emergency to the next nearest team (or mark it unassigned)
-- Returns the new assignment id, or null if nothing was offered.
-- ---------------------------------------------------------------------------
create or replace function public.assign_emergency(p_emergency_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_e           public.emergencies%rowtype;
  v_round_start timestamptz;
  v_exclude     uuid[];
  v_team        uuid;
  v_id          uuid;
  v_timeout     integer := public.setting_int('offer_timeout_seconds', 60);
  v_cooldown    integer := public.setting_int('retry_cooldown_seconds', 120);
begin
  -- Lock the emergency: only one assignment decision at a time.
  select * into v_e from public.emergencies where id = p_emergency_id for update;
  if not found then return null; end if;

  -- Only emergencies that still need a team.
  if v_e.status not in ('new', 'unassigned', 'assigned') then return null; end if;

  -- An offer is already waiting (or already accepted): nothing to do.
  if exists (
    select 1 from public.assignments
     where emergency_id = p_emergency_id and status in ('offered', 'accepted')
  ) then
    return null;
  end if;

  -- A "round" starts when the emergency is created, or the last time it became unassigned.
  v_round_start := coalesce(
    (select max(h.changed_at) from public.status_history h
      where h.emergency_id = p_emergency_id and h.status = 'unassigned'),
    v_e.created_at
  );

  -- Do not ask a team again if it rejected or ignored this emergency in the current
  -- round, or answered (or ignored) it less than "cooldown" seconds ago.
  select coalesce(array_agg(distinct a.team_id), '{}'::uuid[])
    into v_exclude
    from public.assignments a
   where a.emergency_id = p_emergency_id
     and a.status in ('rejected', 'expired')
     and (
       a.offered_at >= v_round_start
       or coalesce(a.responded_at, a.expires_at) > now() - make_interval(secs => v_cooldown)
     );

  select f.team_id into v_team
    from public.find_nearest_team(p_emergency_id, v_exclude) f
   limit 1;

  if v_team is null then
    if v_e.status <> 'unassigned' then
      update public.emergencies set status = 'unassigned' where id = p_emergency_id;
    end if;
    return null;
  end if;

  insert into public.assignments (emergency_id, team_id, status, assigned_by, offered_at, expires_at)
  values (p_emergency_id, v_team, 'offered', 'auto', now(), now() + make_interval(secs => v_timeout))
  returning id into v_id;

  if v_e.status <> 'assigned' then
    update public.emergencies set status = 'assigned' where id = p_emergency_id;
  end if;

  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Leader accepts or rejects an offer
-- ---------------------------------------------------------------------------
create or replace function public.leader_respond_offer(
  p_assignment_id uuid,
  p_accept boolean,
  p_reason text default null
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid     uuid := auth.uid();
  v_a       public.assignments%rowtype;
  v_estatus text;
begin
  if v_uid is null then raise exception 'NOT_ALLOWED'; end if;

  select * into v_a from public.assignments where id = p_assignment_id for update;
  if not found then raise exception 'OFFER_NOT_FOUND'; end if;

  -- Only the leader of the offered team may answer.
  if not exists (
    select 1 from public.team_members
     where user_id = v_uid and team_id = v_a.team_id and is_leader
  ) then
    raise exception 'NOT_ALLOWED';
  end if;

  if v_a.status <> 'offered' then raise exception 'OFFER_CLOSED'; end if;
  if v_a.expires_at is not null and v_a.expires_at <= now() then
    raise exception 'OFFER_EXPIRED';
  end if;

  select status into v_estatus from public.emergencies where id = v_a.emergency_id for update;
  if v_estatus is distinct from 'assigned' then raise exception 'EMERGENCY_CLOSED'; end if;

  if p_accept then
    update public.assignments
       set status = 'accepted', responded_at = now()
     where id = p_assignment_id;
    update public.emergencies set status = 'accepted' where id = v_a.emergency_id;
  else
    -- A manual assignment from the dispatcher can only be acknowledged.
    if v_a.assigned_by = 'dispatcher' then raise exception 'CANNOT_REJECT_MANUAL'; end if;
    if char_length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'REASON_REQUIRED'; end if;

    update public.assignments
       set status = 'rejected', responded_at = now(), reject_reason = trim(p_reason)
     where id = p_assignment_id;

    -- Escalate: offer the emergency to the next nearest team right away.
    perform public.assign_emergency(v_a.emergency_id);
  end if;
end;
$$;

create or replace function public.expire_offers()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  r         record;
  v_count   integer := 0;
  v_window  integer := public.setting_int('retry_window_minutes', 120);
begin
  -- 1) Offers whose time ran out.
  for r in
    select a.id, a.emergency_id
      from public.assignments a
     where a.status = 'offered'
       and a.expires_at is not null
       and a.expires_at <= now()
     order by a.expires_at
       for update skip locked
  loop
    update public.assignments set status = 'expired' where id = r.id and status = 'offered';
    perform public.assign_emergency(r.emergency_id);
    v_count := v_count + 1;
  end loop;

  -- 2) Emergencies that are waiting for a team (retry), or were missed by the trigger.
  for r in
    select e.id
      from public.emergencies e
     where e.created_at > now() - make_interval(mins => v_window)
       and (
         e.status = 'unassigned'
         or (e.status = 'new' and e.created_at < now() - interval '20 seconds')
         or (e.status = 'assigned' and not exists (
               select 1 from public.assignments a
                where a.emergency_id = e.id and a.status in ('offered', 'accepted')))
       )
     order by e.created_at
       for update of e skip locked
  loop
    perform public.assign_emergency(r.id);
  end loop;

  return v_count;
end;
$$;

-- 6. Triggers
create or replace function public.emergencies_start_assignment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  begin
    perform public.assign_emergency(new.id);
  exception when others then
    raise warning 'assign_emergency failed for %: %', new.id, sqlerrm;
  end;
  return null;
end;
$$;

drop trigger if exists emergencies_start_assignment on public.emergencies;
create trigger emergencies_start_assignment
  after insert on public.emergencies
  for each row execute function public.emergencies_start_assignment();

-- When the citizen cancels, any waiting offer or accepted job is cancelled too.
create or replace function public.emergencies_close_assignments()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.assignments
     set status = 'cancelled', responded_at = coalesce(responded_at, now())
   where emergency_id = new.id and status in ('offered', 'accepted');
  return null;
end;
$$;

drop trigger if exists emergencies_close_assignments on public.emergencies;
create trigger emergencies_close_assignments
  after update of status on public.emergencies
  for each row
  when (new.status = 'cancelled' and old.status is distinct from 'cancelled')
  execute function public.emergencies_close_assignments();

-- Internal functions: nobody on the client side may call them.
revoke all on function public.setting_int(text, integer) from public, anon, authenticated;
revoke all on function public.find_nearest_team(uuid, uuid[]) from public, anon, authenticated;
revoke all on function public.assign_emergency(uuid) from public, anon, authenticated;
revoke all on function public.expire_offers() from public, anon, authenticated;
revoke all on function public.emergencies_start_assignment() from public, anon, authenticated;
revoke all on function public.emergencies_close_assignments() from public, anon, authenticated;
grant execute on function public.assign_emergency(uuid) to service_role;
grant execute on function public.expire_offers() to service_role;

-- Leaders call this one from the responder app (it checks that the caller leads the team).
revoke all on function public.leader_respond_offer(uuid, boolean, text) from public, anon;
grant execute on function public.leader_respond_offer(uuid, boolean, text) to authenticated;