create or replace function public.guard_team_member_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user = 'authenticated'
     and new.duty_status is distinct from old.duty_status
     and (old.duty_status = 'busy' or new.duty_status = 'busy') then
    raise exception 'busy status is controlled by the system';
  end if;
  return new;
end;
$$;

create or replace function public.leader_team_roster(p_assignment_id uuid)
returns table (member_id uuid, full_name text, duty_status text, response text)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if not public.is_leader_of_assignment(p_assignment_id) then
    raise exception 'NOT_ALLOWED';
  end if;
  return query
  select tm.user_id, coalesce(nullif(trim(p.full_name), ''), 'Team member')::text,
         tm.duty_status::text, am.status::text
    from public.assignments a
    join public.team_members tm on tm.team_id = a.team_id and not tm.is_leader
    left join public.profiles p on p.id = tm.user_id
    left join public.assignment_members am
      on am.assignment_id = a.id and am.member_id = tm.user_id
   where a.id = p_assignment_id
   order by 2;
end;
$$;

create or replace function public.leader_send_members(p_assignment_id uuid, p_member_ids uuid[])
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_team  uuid;
  v_count integer;
begin
  if not public.is_leader_of_assignment(p_assignment_id) then
    raise exception 'NOT_ALLOWED';
  end if;

  select team_id into v_team from public.assignments
   where id = p_assignment_id and status = 'accepted' for update;
  if not found then raise exception 'ASSIGNMENT_CLOSED'; end if;

  -- Lock the chosen rows so two assignments cannot take the same member.
  perform 1 from public.team_members where user_id = any(p_member_ids) for update;

  select count(*) into v_count from public.team_members
   where user_id = any(p_member_ids) and team_id = v_team
     and not is_leader and duty_status = 'on_duty';
  if v_count = 0 or v_count <> cardinality(p_member_ids) then
    raise exception 'MEMBER_NOT_FREE';
  end if;

  insert into public.assignment_members (assignment_id, member_id)
  select p_assignment_id, unnest(p_member_ids)
  on conflict (assignment_id, member_id)
  do update set status = 'assigned', responded_at = null;

  update public.team_members set duty_status = 'busy' where user_id = any(p_member_ids);
  return v_count;
end;
$$;

create or replace function public.member_respond(p_assignment_id uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform 1 from public.assignments
    where id = p_assignment_id and status = 'accepted' for update;
  if not found then raise exception 'ASSIGNMENT_CLOSED'; end if;

  update public.assignment_members
     set status = case when p_accept then 'acknowledged' else 'declined' end,
         responded_at = now()
   where assignment_id = p_assignment_id and member_id = (select auth.uid())
     and status = 'assigned';
  if not found then raise exception 'ALREADY_ANSWERED'; end if;

  if not p_accept then
    update public.team_members set duty_status = 'on_duty'
     where user_id = (select auth.uid()) and duty_status = 'busy';
  end if;
end;
$$;

-- When an assignment ends (cancelled, reassigned, completed), free its members.
create or replace function public.release_assignment_members()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.team_members tm set duty_status = 'on_duty'
   where tm.duty_status = 'busy'
     and tm.user_id in (select m.member_id from public.assignment_members m
                         where m.assignment_id = new.id)
     and not exists (
       select 1 from public.assignment_members m2
         join public.assignments a2 on a2.id = m2.assignment_id
        where m2.member_id = tm.user_id and a2.id <> new.id
          and a2.status = 'accepted' and m2.status <> 'declined');
  return new;
end;
$$;

drop trigger if exists assignments_release_members on public.assignments;
create trigger assignments_release_members
  after update of status on public.assignments
  for each row
  when (new.status not in ('offered', 'accepted'))
  execute function public.release_assignment_members();

revoke all on function public.leader_team_roster(uuid) from public, anon;
revoke all on function public.leader_send_members(uuid, uuid[]) from public, anon;
revoke all on function public.member_respond(uuid, boolean) from public, anon;
grant execute on function public.leader_team_roster(uuid) to authenticated;
grant execute on function public.leader_send_members(uuid, uuid[]) to authenticated;
grant execute on function public.member_respond(uuid, boolean) to authenticated;

do $$
begin
  if not exists (select 1 from pg_publication_tables
                  where pubname = 'supabase_realtime' and schemaname = 'public'
                    and tablename = 'assignment_members') then
    alter publication supabase_realtime add table public.assignment_members;
  end if;
end;
$$;

notify pgrst, 'reload schema';