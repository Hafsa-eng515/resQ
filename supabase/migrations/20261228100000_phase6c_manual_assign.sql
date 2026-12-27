alter table public.assignments add column if not exists note text;

-- Every team with what the dispatcher needs to choose. Distance is computed here (PostGIS).
create or replace function public.dispatcher_team_candidates(p_emergency_id uuid)
returns table (
  team_id uuid, name text, type text, station text, distance_m double precision,
  matches_type boolean, has_leader boolean, leader_on_duty boolean,
  free_members integer, on_job boolean, is_current boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;

  return query
  select t.id, t.name::text, t.type::text, t.station::text,
         extensions.st_distance(
           coalesce(case when l.location_updated_at > now() - interval '10 minutes'
                         then l.current_location end, t.base_location),
           e.location),
         public.team_handles(t.type, e.type),
         l.user_id is not null,
         coalesce(l.duty_status = 'on_duty', false),
         (select count(*)::integer from public.team_members m
           where m.team_id = t.id and not m.is_leader and m.duty_status = 'on_duty'),
         exists (select 1 from public.assignments a
                  where a.team_id = t.id and a.emergency_id <> e.id
                    and a.status in ('offered', 'accepted')),
         exists (select 1 from public.assignments a
                  where a.team_id = t.id and a.emergency_id = e.id
                    and a.status in ('offered', 'accepted'))
    from public.emergencies e
    cross join public.teams t
    left join public.team_members l on l.team_id = t.id and l.is_leader
   where e.id = p_emergency_id
   order by 5, 2;
end;
$$;

create or replace function public.dispatcher_assign_team(
  p_emergency_id uuid,
  p_team_id uuid,
  p_note text default null
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
  v_note   text := nullif(trim(coalesce(p_note, '')), '');
  v_old    uuid;
  v_id     uuid;
begin
  if not public.is_dispatcher() then raise exception 'NOT_ALLOWED'; end if;

  -- Lock order matches leader_respond_offer: assignment first, then emergency.
  perform 1 from public.assignments
    where emergency_id = p_emergency_id and status in ('offered', 'accepted') for update;

  select status into v_status from public.emergencies where id = p_emergency_id for update;
  if not found then raise exception 'EMERGENCY_NOT_FOUND'; end if;
  if v_status in ('resolved', 'cancelled') then raise exception 'EMERGENCY_CLOSED'; end if;

  if not exists (select 1 from public.teams where id = p_team_id) then
    raise exception 'TEAM_NOT_FOUND';
  end if;
  if not exists (select 1 from public.team_members where team_id = p_team_id and is_leader) then
    raise exception 'NO_LEADER';
  end if;

  select team_id into v_old from public.assignments
   where emergency_id = p_emergency_id and status in ('offered', 'accepted');

  if v_old = p_team_id then raise exception 'SAME_TEAM'; end if;
  if v_old is not null and char_length(coalesce(v_note, '')) < 3 then
    raise exception 'REASON_REQUIRED';
  end if;

  update public.assignments
     set status = 'cancelled', responded_at = now()
   where emergency_id = p_emergency_id and status in ('offered', 'accepted');

  insert into public.assignments
    (emergency_id, team_id, status, assigned_by, offered_at, expires_at, note)
  values (p_emergency_id, p_team_id, 'offered', 'dispatcher', now(), null, v_note)
  returning id into v_id;

  if v_status <> 'assigned' then
    update public.emergencies set status = 'assigned' where id = p_emergency_id;
  end if;

  return v_id;
end;
$$;

revoke all on function public.dispatcher_team_candidates(uuid) from public, anon;
revoke all on function public.dispatcher_assign_team(uuid, uuid, text) from public, anon;
grant execute on function public.dispatcher_team_candidates(uuid) to authenticated;
grant execute on function public.dispatcher_assign_team(uuid, uuid, text) to authenticated;

notify pgrst, 'reload schema';