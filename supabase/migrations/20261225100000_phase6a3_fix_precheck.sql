create or replace function public.service_precheck_responder(
  p_caller uuid,
  p_team_id uuid,
  p_is_leader boolean
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.profiles where id = p_caller and role = 'dispatcher'
  ) then
    raise exception 'NOT_ALLOWED';
  end if;

  if not exists (select 1 from public.teams where id = p_team_id) then
    raise exception 'TEAM_NOT_FOUND';
  end if;

  if p_is_leader and exists (
    select 1 from public.team_members where team_id = p_team_id and is_leader
  ) then
    raise exception 'TEAM_HAS_LEADER';
  end if;
end;
$$;

revoke all on function public.service_precheck_responder(uuid, uuid, boolean)
  from public, anon, authenticated;
grant execute on function public.service_precheck_responder(uuid, uuid, boolean)
  to service_role;