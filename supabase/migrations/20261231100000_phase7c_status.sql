create or replace function public.responder_update_status(p_assignment_id uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_emergency uuid;
  v_status    text;
begin
  select emergency_id into v_emergency from public.assignments
   where id = p_assignment_id and status = 'accepted' for update;
  if not found then raise exception 'ASSIGNMENT_CLOSED'; end if;

  if not public.is_leader_of_assignment(p_assignment_id)
     and not exists (select 1 from public.assignment_members m
                      where m.assignment_id = p_assignment_id
                        and m.member_id = (select auth.uid())
                        and m.status = 'acknowledged') then
    raise exception 'NOT_ALLOWED';
  end if;

  select status into v_status from public.emergencies where id = v_emergency for update;

  if not coalesce(
       (v_status = 'accepted'   and p_status = 'on_the_way') or
       (v_status = 'on_the_way' and p_status = 'arrived') or
       (v_status = 'arrived'    and p_status = 'resolved'), false) then
    raise exception 'INVALID_TRANSITION';
  end if;

  update public.emergencies set status = p_status where id = v_emergency;
end;
$$;

-- Resolving (from the app or the dashboard) completes the assignment.
-- The 7B trigger then frees its members.
create or replace function public.complete_assignments_on_resolve()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.assignments set status = 'completed'
   where emergency_id = new.id and status = 'accepted';
  update public.assignments set status = 'cancelled'
   where emergency_id = new.id and status = 'offered';
  return new;
end;
$$;

drop trigger if exists emergencies_complete_assignments on public.emergencies;
create trigger emergencies_complete_assignments
  after update of status on public.emergencies
  for each row
  when (new.status = 'resolved' and old.status is distinct from 'resolved')
  execute function public.complete_assignments_on_resolve();

-- Repair rows that were resolved before this script.
update public.assignments a set status = 'completed'
  from public.emergencies e
 where e.id = a.emergency_id and e.status = 'resolved' and a.status = 'accepted';

revoke all on function public.responder_update_status(uuid, text) from public, anon;
grant execute on function public.responder_update_status(uuid, text) to authenticated;

notify pgrst, 'reload schema';